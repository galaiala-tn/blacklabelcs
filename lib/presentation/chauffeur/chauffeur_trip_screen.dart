// chauffeur_trip_screen.dart
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:geolocator/geolocator.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'package:url_launcher/url_launcher.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/i18n/app_strings.dart';
import '../../data/models/models.dart';
import '../../providers/providers.dart';
import '../shared/widgets/bl_components.dart';

/// Problème bloquant le partage de position (affiché dans un bandeau d'action).
enum _ShareIssue { none, serviceOff, denied, deniedForever }

class ChauffeurTripScreen extends ConsumerStatefulWidget {
  final String reservationId;
  const ChauffeurTripScreen({super.key, required this.reservationId});

  @override
  ConsumerState<ChauffeurTripScreen> createState() => _ChauffeurTripScreenState();
}

class _ChauffeurTripScreenState extends ConsumerState<ChauffeurTripScreen>
    with WidgetsBindingObserver {
  // Statuts pendant lesquels la position du chauffeur est partagée avec le client :
  // dès que le chauffeur passe « On the Way », puis jusqu'à la fin de la course.
  // (Pour partager dès l'acceptation, ajouter 'chauffeur_assigned' ici.)
  static const _sharingStatuses = {
    'on_the_way',
    'arrived',
    'in_progress',
  };
  static const _stopStatuses = {'completed', 'cancelled', 'canceled'};

  // Positions plus imprécises que ça sont ignorées (évite les sauts de marqueur).
  static const _maxAccuracyMeters = 150.0;
  // Si le chauffeur est à l'arrêt (filtre de distance), on renvoie quand même
  // sa position à ce rythme : le client qui ouvre l'écran en cours de route la reçoit.
  static const _heartbeat = Duration(seconds: 8);

  io.Socket? _socket;
  StreamSubscription<Position>? _positionSub;
  Timer? _heartbeatTimer;
  Timer? _reconnectTimer;
  int _reconnectAttempts = 0;
  Position? _lastPosition;
  DateTime? _lastEmitAt;
  final _storage = const FlutterSecureStorage();

  bool _updatingStatus = false;
  bool _startingSharing = false;
  bool _isSharing = false;
  bool _blocked = false; // évite de relancer en boucle après un refus / GPS coupé
  _ShareIssue _issue = _ShareIssue.none;
  String _currentStatus = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _teardown();
    super.dispose();
  }

  // Au retour des réglages (GPS / permissions), on retente automatiquement.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _issue != _ShareIssue.none) {
      _retrySharing();
    }
  }

  // --- Démarre / arrête le partage selon le statut de la réservation ---
  void _syncSharing(String status) {
    final s = status.toLowerCase();
    _currentStatus = s;
    if (_sharingStatuses.contains(s)) {
      if (!_blocked) _connectSocketAndStartSharing();
    } else {
      // completed / cancelled, mais aussi tout statut antérieur à « On the Way »
      _stopSharing();
    }
  }

  void _retrySharing() {
    if (!_sharingStatuses.contains(_currentStatus)) return;
    setState(() {
      _blocked = false;
      _issue = _ShareIssue.none;
    });
    _connectSocketAndStartSharing();
  }

  LocationSettings _buildLocationSettings() {
    if (defaultTargetPlatform == TargetPlatform.android) {
      return AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
        intervalDuration: const Duration(seconds: 3),
        // Service de premier plan : le partage continue écran verrouillé
        foregroundNotificationConfig: const ForegroundNotificationConfig(
          notificationTitle: 'Course en cours',
          notificationText: 'Votre position est partagée avec le client',
          enableWakeLock: true,
        ),
      );
    }
    if (defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS) {
      return AppleSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
        activityType: ActivityType.automotiveNavigation,
        pauseLocationUpdatesAutomatically: false,
        showBackgroundLocationIndicator: true,
        allowBackgroundLocationUpdates: true,
      );
    }
    return const LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 10,
    );
  }

  // `stationary` : renvoi périodique à l'arrêt → vitesse forcée à 0
  // (la dernière vitesse connue serait périmée).
  void _emitPosition(Position position, {bool stationary = false}) {
    final socket = _socket;
    // Pas d'envoi tant que le socket n'est pas connecté : évite d'empiler
    // des positions périmées qui seraient rejouées d'un coup à la reconnexion.
    if (socket == null || !socket.connected) return;
    _lastEmitAt = DateTime.now();
    socket.emit('location:update', {
      'reservationId': widget.reservationId,
      'lat': position.latitude,
      'lng': position.longitude,
      'heading': position.heading,
      'speedKmh': stationary ? 0.0 : position.speed * 3.6,
    });
  }

  void _onPosition(Position position) {
    // On ignore les fixes très imprécis (sauf le tout premier)
    if (_lastPosition != null && position.accuracy > _maxAccuracyMeters) return;
    _lastPosition = position;
    _emitPosition(position);
  }

  Future<void> _connectSocketAndStartSharing() async {
    if (_socket != null || _startingSharing) return; // déjà actif
    _startingSharing = true;

    try {
      // 1) GPS activé ?
      if (!await Geolocator.isLocationServiceEnabled()) {
        _failSharing(_ShareIssue.serviceOff);
        return;
      }

      // 2) Permissions
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        _failSharing(_ShareIssue.deniedForever);
        return;
      }
      if (permission == LocationPermission.denied) {
        _failSharing(_ShareIssue.denied);
        return;
      }

      // Le statut a pu changer pendant les demandes de permission (ex. Completed)
      if (!mounted || !_sharingStatuses.contains(_currentStatus)) return;

      // 3) Socket
      final token = await _storage.read(key: AppConstants.kAccessToken);
      final baseUrl = dotenv.env['API_BASE_URL']?.replaceAll('/api/v1', '') ??
          'http://localhost:3000';
      if (!mounted || !_sharingStatuses.contains(_currentStatus)) return;

      final socket = io.io(
        '$baseUrl/tracking',
        io.OptionBuilder()
            .setTransports(['websocket'])
            .setAuth({'token': token})
            .disableAutoConnect()
            .enableReconnection()
            .build(),
      );
      _socket = socket;

      // À chaque (re)connexion : rejoindre la room et envoyer la position actuelle
      socket.onConnect((_) async {
        debugPrint('[TRACKING] chauffeur connecté');
        _reconnectAttempts = 0;
        socket.emit('reservation:join', {'reservationId': widget.reservationId});
        try {
          final current = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
          );
          _lastPosition = current;
          _emitPosition(current);
        } catch (_) {
          // On retombe sur la dernière position connue
          final last = _lastPosition;
          if (last != null) _emitPosition(last, stationary: true);
        }
      });

      // Déconnexion décidée par le SERVEUR (token refusé…) : socket.io ne se
      // reconnecte pas tout seul, on relance nous-mêmes avec un token frais.
      socket.onDisconnect((reason) {
        debugPrint('[TRACKING] chauffeur disconnect: $reason');
        if (reason == 'io server disconnect') _scheduleSocketReconnect();
      });
      socket.onConnectError((e) {
        debugPrint('[TRACKING] chauffeur connect_error: $e');
        _scheduleSocketReconnect();
      });
      socket.onError((e) => debugPrint('[TRACKING] chauffeur error: $e'));

      socket.connect();

      // 4) Flux de positions en continu
      _positionSub = Geolocator.getPositionStream(
        locationSettings: _buildLocationSettings(),
      ).listen(
        _onPosition,
        onError: (Object e) {
          // GPS coupé / permission retirée pendant la course
          _teardown();
          _failSharing(e is LocationServiceDisabledException
              ? _ShareIssue.serviceOff
              : _ShareIssue.denied);
        },
      );

      // 5) Renvoi périodique à l'arrêt (feu rouge, embouteillage…)
      _heartbeatTimer = Timer.periodic(_heartbeat, (_) {
        final p = _lastPosition;
        if (p == null) return;
        final at = _lastEmitAt;
        if (at != null && DateTime.now().difference(at) < _heartbeat) return;
        _emitPosition(p, stationary: true);
      });

      if (mounted) {
        setState(() {
          _isSharing = true;
          _issue = _ShareIssue.none;
        });
      }
    } catch (_) {
      _teardown();
      _failSharing(_ShareIssue.serviceOff);
    } finally {
      _startingSharing = false;
    }
  }

  /// Relance la connexion avec un token frais (backoff : 2 s, 4 s, 8 s… max 30 s).
  void _scheduleSocketReconnect() {
    final socket = _socket;
    if (!mounted || socket == null) return;
    if (!_sharingStatuses.contains(_currentStatus)) return;
    if (_reconnectTimer?.isActive ?? false) return;
    final delay = Duration(
        seconds:
            (2 << (_reconnectAttempts < 4 ? _reconnectAttempts : 4)).clamp(2, 30).toInt());
    _reconnectAttempts++;
    _reconnectTimer = Timer(delay, () async {
      if (!mounted || _socket != socket) return;
      // Le token a pu expirer : un appel REST le rafraîchit (intercepteur), puis on le relit.
      try {
        ref.invalidate(reservationDetailProvider(widget.reservationId));
        await ref.read(reservationDetailProvider(widget.reservationId).future);
      } catch (_) {}
      final token = await _storage.read(key: AppConstants.kAccessToken);
      if (!mounted || _socket != socket) return;
      socket.auth = {'token': token};
      socket.connect();
    });
  }

  /// Coupe tout, sans toucher à l'UI (utilisable depuis dispose()).
  void _teardown() {
    _positionSub?.cancel();
    _positionSub = null;
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _reconnectAttempts = 0;
    _socket?.dispose();
    _socket = null;
    _lastPosition = null;
    _lastEmitAt = null;
  }

  void _stopSharing() {
    _teardown();
    if (!mounted) return;
    if (_isSharing || _issue != _ShareIssue.none || _blocked) {
      setState(() {
        _isSharing = false;
        _issue = _ShareIssue.none;
        _blocked = false;
      });
    }
  }

  void _failSharing(_ShareIssue issue) {
    if (!mounted) return;
    setState(() {
      _isSharing = false;
      _issue = issue;
      _blocked = true; // plus de relance automatique tant que l'utilisateur n'agit pas
    });
  }

  Future<void> _onIssueAction() async {
    switch (_issue) {
      case _ShareIssue.serviceOff:
        await Geolocator.openLocationSettings(); // reprise au retour (resumed)
        break;
      case _ShareIssue.deniedForever:
        await Geolocator.openAppSettings();
        break;
      case _ShareIssue.denied:
      case _ShareIssue.none:
        _retrySharing();
        break;
    }
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _advanceStatus(String nextStatus) async {
    final strings = ref.read(stringsProvider);
    setState(() => _updatingStatus = true);
    try {
      await ref.read(chauffeurRepoProvider).updateStatus(widget.reservationId, nextStatus);
      ref.invalidate(reservationDetailProvider(widget.reservationId));
      ref.invalidate(chauffeurTripsProvider);
      // Un nouvel appui de l'utilisateur = nouvelle tentative explicite
      if (_sharingStatuses.contains(nextStatus.toLowerCase())) _blocked = false;
      _syncSharing(nextStatus);
    } catch (_) {
      _showMessage(strings.t('could_not_update_status'));
    } finally {
      if (mounted) setState(() => _updatingStatus = false);
    }
  }

  Future<void> _openNavigation(double lat, double lng) async {
    final uri = Uri.parse(
        'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=driving');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final reservationAsync = ref.watch(reservationDetailProvider(widget.reservationId));
    final strings = ref.watch(stringsProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: BLAppBar(
        title: strings.t('trips').substring(
            0, strings.t('trips').length - (strings.t('trips').endsWith('s') ? 1 : 0)),
      ),
      body: reservationAsync.when(
        data: (r) {
          // Dès que la réservation passe « On the Way » (ou si on rouvre l'écran en
          // cours de course), on démarre le partage. L'appel est idempotent.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _syncSharing(r.status);
          });
          return _buildContent(r, strings);
        },
        loading: () => const Center(child: CircularProgressIndicator(color: BLColors.gold)),
        error: (e, _) => Center(
            child: Text(strings.t('could_not_load_trip'), style: BLTextStyles.bodyMedium)),
      ),
    );
  }

  Widget _buildContent(Reservation r, AppStrings strings) {
    // Pendant la course, le bouton de navigation guide vers la destination
    final headingToDestination = r.status.toLowerCase() == 'in_progress' &&
        r.destinationLat != null &&
        r.destinationLng != null;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(r.referenceCode, style: BLTextStyles.headingMedium),
            BLStatusBadge(status: r.status),
          ]),
          const SizedBox(height: 12),

          // Indicateur de partage de position en direct / problème GPS
          if (_issue != _ShareIssue.none) ...[
            _SharingIssueBanner(issue: _issue, onAction: _onIssueAction),
            const SizedBox(height: 12),
          ] else if (_isSharing) ...[
            const _LiveSharingBanner(),
            const SizedBox(height: 12),
          ],

          const SizedBox(height: 8),

          BLCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _InfoRow(icon: Icons.circle, color: BLColors.gold, label: r.pickupAddress),
            if (r.destinationAddress != null) ...[
              const SizedBox(height: 10),
              _InfoRow(
                  icon: Icons.location_on,
                  color: BLColors.error,
                  label: r.destinationAddress!),
            ],
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: () => headingToDestination
                  ? _openNavigation(r.destinationLat!, r.destinationLng!)
                  : _openNavigation(r.pickupLat, r.pickupLng),
              icon: const Icon(Icons.navigation_outlined, size: 16),
              label: Text(headingToDestination
                  ? 'Naviguer vers la destination'
                  : strings.t('navigate_to_pickup')),
              style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 44)),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => context.push('/chat/${r.id}'),
              icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
              label: Text(strings.t('chat_with_customer')),
              style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 44)),
            ),
          ])),

          const SizedBox(height: 16),

          BLCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(strings.t('trip_info'), style: BLTextStyles.labelLarge),
            const SizedBox(height: 12),
            Text(
              '${r.scheduledAt.day}/${r.scheduledAt.month}/${r.scheduledAt.year} • '
              '${TimeOfDay.fromDateTime(r.scheduledAt).format(context)}',
              style: BLTextStyles.bodyMedium,
            ),
            if (r.flightNumber != null) ...[
              const SizedBox(height: 6),
              Text('${strings.t('flight_label')}: ${r.flightNumber}',
                  style: BLTextStyles.bodyMedium),
            ],
            if (r.trainNumber != null) ...[
              const SizedBox(height: 6),
              Text('${strings.t('train_label')}: ${r.trainNumber}',
                  style: BLTextStyles.bodyMedium),
            ],
            if (r.notesForChauffeur != null) ...[
              const SizedBox(height: 6),
              Text('${strings.t('notes_label')}: ${r.notesForChauffeur}',
                  style: BLTextStyles.bodyMedium),
            ],
            if (r.meetAndGreet) ...[
              const SizedBox(height: 6),
              Text(strings.t('meet_and_greet_requested'),
                  style: BLTextStyles.bodyMedium.copyWith(color: BLColors.gold)),
            ],
          ])),

          const SizedBox(height: 28),

          _buildActionButton(r, strings),
        ],
      ),
    );
  }

  Widget _buildActionButton(Reservation r, AppStrings strings) {
    final Map<String, (String, String)> next = {
      'chauffeur_assigned': ('on_the_way', strings.t('start_driving_to_pickup')),
      'on_the_way': ('arrived', strings.t('mark_arrived')),
      'arrived': ('in_progress', strings.t('start_trip')),
      'in_progress': ('completed', strings.t('complete_trip')),
    };

    final action = next[r.status];
    if (action == null) {
      return Center(
          child: Text(strings.t('no_action_available'), style: BLTextStyles.bodyMedium));
    }

    return BLButton(
      label: action.$2,
      loading: _updatingStatus,
      onTap: _updatingStatus ? null : () => _advanceStatus(action.$1),
    );
  }
}

// === BANDEAU "POSITION PARTAGÉE EN DIRECT" ===
class _LiveSharingBanner extends StatelessWidget {
  const _LiveSharingBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: BLColors.gold.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: BLColors.gold.withOpacity(0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.my_location_rounded, size: 16, color: BLColors.gold),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Votre position est partagée en direct avec le client',
              style: BLTextStyles.bodyMedium.copyWith(color: BLColors.gold, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

// === BANDEAU "PARTAGE IMPOSSIBLE" (GPS coupé / permission refusée) ===
class _SharingIssueBanner extends StatelessWidget {
  final _ShareIssue issue;
  final VoidCallback onAction;
  const _SharingIssueBanner({required this.issue, required this.onAction});

  @override
  Widget build(BuildContext context) {
    final (message, button) = switch (issue) {
      _ShareIssue.serviceOff => (
          'Le GPS est désactivé : le client ne peut pas vous suivre.',
          'Activer le GPS'
        ),
      _ShareIssue.deniedForever => (
          'Localisation refusée : autorisez-la dans les réglages pour partager votre position.',
          'Ouvrir les réglages'
        ),
      _ => (
          'Autorisez la localisation pour partager votre position avec le client.',
          'Réessayer'
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: BLColors.error.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: BLColors.error.withOpacity(0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.location_off_rounded, size: 16, color: BLColors.error),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: BLTextStyles.bodyMedium.copyWith(color: BLColors.error, fontSize: 12),
            ),
          ),
          TextButton(onPressed: onAction, child: Text(button)),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  const _InfoRow({required this.icon, required this.color, required this.label});

  @override
  Widget build(BuildContext context) => Row(children: [
        Icon(icon, size: 10, color: color),
        const SizedBox(width: 10),
        Expanded(child: Text(label, style: BLTextStyles.bodyMedium)),
      ]);
}
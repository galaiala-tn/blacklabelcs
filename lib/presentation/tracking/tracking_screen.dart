import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:geolocator/geolocator.dart'
    show
        Geolocator,
        LocationAccuracy,
        LocationPermission,
        LocationSettings,
        Position;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_constants.dart';
import '../../core/i18n/app_strings.dart';
import '../../data/models/models.dart';
import '../../providers/providers.dart';
import '../../presentation/tracking/share_trip_button.dart';
import '../shared/widgets/bl_components.dart';

// --- PALETTE DE COULEURS BASÉE SUR L'IMAGE ---
class AppGoldTheme {
  static const Color background = Color(0xFF0C0C0C);
  static const Color cardBackground = Color(0xFF161616);
  static const Color cardBorder = Color(0xFF222222);
  static const Color goldAccent = Color(0xFFD4AF37);
  static const Color goldSubtle = Color(0xFFC5A059);
  static const Color textPrimary = Color(0xFFEEEEEE);
  static const Color textSecondary = Color(0xFF8E8E93);
  static const Color dividerColor = Color(0xFF222222);
  static const Color logoutRed = Color(0xFFE53935);
}

// === UTILITAIRES GÉO ===
double _haversineKm(LatLng a, LatLng b) {
  const r = 6371.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(b.latitude - a.latitude);
  final dLng = rad(b.longitude - a.longitude);
  final h = math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(a.latitude)) *
          math.cos(rad(b.latitude)) *
          math.pow(math.sin(dLng / 2), 2);
  return 2 * r * math.asin(math.min(1.0, math.sqrt(h)));
}

/// Cap (0-360°, 0 = nord) entre deux points.
double _bearing(LatLng a, LatLng b) {
  double rad(double d) => d * math.pi / 180;
  final dLng = rad(b.longitude - a.longitude);
  final y = math.sin(dLng) * math.cos(rad(b.latitude));
  final x = math.cos(rad(a.latitude)) * math.sin(rad(b.latitude)) -
      math.sin(rad(a.latitude)) * math.cos(rad(b.latitude)) * math.cos(dLng);
  return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
}

/// Interpolation d'angle par le chemin le plus court (évite les tours complets).
double _lerpAngle(double from, double to, double t) {
  final diff = ((to - from + 540) % 360) - 180;
  return (from + diff * t + 360) % 360;
}

double _polylineKm(List<LatLng> pts) {
  double total = 0;
  for (int i = 1; i < pts.length; i++) {
    total += _haversineKm(pts[i - 1], pts[i]);
  }
  return total;
}

List<LatLng> _decodePolyline(String encoded) {
  final points = <LatLng>[];
  int index = 0, lat = 0, lng = 0;
  while (index < encoded.length) {
    int shift = 0, result = 0, b;
    do {
      b = encoded.codeUnitAt(index++) - 63;
      result |= (b & 0x1f) << shift;
      shift += 5;
    } while (b >= 0x20);
    lat += (result & 1) != 0 ? ~(result >> 1) : (result >> 1);

    shift = 0;
    result = 0;
    do {
      b = encoded.codeUnitAt(index++) - 63;
      result |= (b & 0x1f) << shift;
      shift += 5;
    } while (b >= 0x20);
    lng += (result & 1) != 0 ? ~(result >> 1) : (result >> 1);

    points.add(LatLng(lat / 1e5, lng / 1e5));
  }
  return points;
}

String _formatDistance(double km) {
  if (km < 1) return '${(km * 1000).round()} m';
  return '${km.toStringAsFixed(km < 10 ? 1 : 0)} km';
}

/// Marqueur "pin" dessiné en code (aucun asset requis) : pastille colorée + icône.
Future<BitmapDescriptor?> _buildPinIcon({
  required Color color,
  required Color iconColor,
  required IconData icon,
}) async {
  const double w = 48, h = 62, ratio = 3;
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder)..scale(ratio);

  canvas.drawOval(
    const Rect.fromLTWH(15, h - 9, w - 30, 6),
    Paint()
      ..color = Colors.black.withOpacity(0.3)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
  );
  final pointer = Path()
    ..moveTo(w / 2 - 10, 38)
    ..lineTo(w / 2, h - 6)
    ..lineTo(w / 2 + 10, 38)
    ..close();
  canvas.drawPath(pointer, Paint()..color = color);
  canvas.drawCircle(const Offset(w / 2, 24), 23, Paint()..color = Colors.white);
  canvas.drawCircle(const Offset(w / 2, 24), 20, Paint()..color = color);

  final tp = TextPainter(
    textDirection: TextDirection.ltr,
    text: TextSpan(
      text: String.fromCharCode(icon.codePoint),
      style: TextStyle(
        fontSize: 26,
        fontFamily: icon.fontFamily,
        package: icon.fontPackage,
        color: iconColor,
      ),
    ),
  )..layout();
  tp.paint(canvas, Offset(w / 2 - tp.width / 2, 24 - tp.height / 2));

  final img = await recorder
      .endRecording()
      .toImage((w * ratio).round(), (h * ratio).round());
  final data = await img.toByteData(format: ImageByteFormat.png);
  if (data == null) return null;
  return BitmapDescriptor.bytes(data.buffer.asUint8List(), imagePixelRatio: ratio);
}

/// Position + orientation affichées du chauffeur (valeurs animées).
class _DriverVisual {
  final LatLng position;
  final double bearing;
  const _DriverVisual(this.position, this.bearing);
}

/// Résultat d'un appel Google Directions.
class _RouteResult {
  final List<LatLng> points;
  final double km;
  final double minutes;
  const _RouteResult(this.points, this.km, this.minutes);
}

/// Ce que la carte affiche, déduit du statut de la réservation :
///  - idle     : confirmé / en attente → seulement le point de prise en charge
///  - toPickup : chauffeur assigné / On the Way / Arrived
///               → SEULEMENT le chauffeur en direct + l'itinéraire vers le client
///  - onTrip   : In Progress → SEULEMENT la position actuelle du client
///  - ended    : Completed / Cancelled → suivi arrêté, état final
enum _Phase { idle, toPickup, onTrip, ended }

_Phase _phaseOf(String status) {
  switch (status.toLowerCase()) {
    case 'chauffeur_assigned':
    case 'on_the_way':
    case 'arrived':
      return _Phase.toPickup;
    case 'in_progress':
      return _Phase.onTrip;
    case 'completed':
    case 'cancelled':
    case 'canceled':
      return _Phase.ended;
    default:
      return _Phase.idle;
  }
}

class TrackingScreen extends ConsumerStatefulWidget {
  final String reservationId;
  const TrackingScreen({super.key, required this.reservationId});

  @override
  ConsumerState<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends ConsumerState<TrackingScreen>
    with SingleTickerProviderStateMixin {
  static const double _sheetInitialSize = 0.42;

  /// Pendant « assigné / On the Way », afficher aussi le pin du client (fin de
  /// l'itinéraire) ? false = seulement le chauffeur et le tracé, comme demandé.
  static const bool _showPickupPinWhileDriverComes = false;

  GoogleMapController? _mapController;
  io.Socket? _socket;
  bool _socketOnline = false;
  Timer? _reconnectTimer;
  int _reconnectAttempts = 0;
  LatLng? _driverPosition; // dernière position GPS reçue (réelle)
  String? _liveStatus;
  final _storage = const FlutterSecureStorage();

  // --- Position du client (uniquement pendant In Progress) ---
  StreamSubscription<Position>? _clientSub;
  bool _clientLocationOn = false;
  String? _clientProblem; // 'service' | 'denied' | 'forever'

  // --- Animation fluide du marqueur chauffeur ---
  late final AnimationController _moveCtrl;
  final ValueNotifier<_DriverVisual?> _driverVisual = ValueNotifier(null);
  LatLng? _animFrom, _animTo;
  double _animFromBearing = 0, _animToBearing = 0;
  double _lastBearing = 0;
  DateTime? _lastFixAt;
  BitmapDescriptor? _carIcon;
  BitmapDescriptor? _clientIcon;
  BitmapDescriptor? _destinationIcon;

  // --- Itinéraire chauffeur ➜ client ---
  Reservation? _reservation;
  _Phase? _handledPhase;
  List<LatLng> _routePoints = [];
  bool _isRealRoute = false;
  double? _distanceKm;
  int? _etaMin;
  double _routeTotalKm = 0;
  double _routeTotalMin = 0;

  // --- Contrôle des appels Directions ---
  bool _fetchingRoute = false;
  LatLng? _lastRouteOrigin;
  DateTime? _lastRouteAt;
  String? _lastTargetKey;
  bool _didInitialFit = false;
  final HttpClient _http = HttpClient()
    ..connectionTimeout = const Duration(seconds: 8);

  // --- Caméra ---
  bool _following = true; // suit automatiquement tant que l'utilisateur ne touche pas la carte
  DateTime? _lastFitAt;
  bool _trafficOn = false;

  // --- Statut / phase courants ---
  String get _status =>
      (_liveStatus ?? _reservation?.status ?? '').toLowerCase();
  _Phase get _phase => _phaseOf(_status);
  bool get _isCancelled => _status == 'cancelled' || _status == 'canceled';

  @override
  void initState() {
    super.initState();
    _moveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..addListener(_onAnimTick);
    _loadIcons();
    _connectSocket();
  }

  // ---------------------------------------------------------------------
  // ICÔNES (dessinées en code, aucun asset requis)
  // ---------------------------------------------------------------------
  Future<void> _loadIcons() async {
    await _loadCarIcon();
    final client = await _buildPinIcon(
      color: AppGoldTheme.goldAccent,
      iconColor: AppGoldTheme.background,
      icon: Icons.person_rounded,
    );
    final destination = await _buildPinIcon(
      color: const Color(0xFF2E7D32),
      iconColor: Colors.white,
      icon: Icons.flag_rounded,
    );
    if (!mounted) return;
    setState(() {
      _clientIcon = client;
      _destinationIcon = destination;
    });
  }

  Future<void> _loadCarIcon() async {
    const double w = 40, h = 72, ratio = 3;
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder)..scale(ratio);

    // Ombre
    canvas.drawOval(
      Rect.fromLTWH(4, 8, w - 8, h - 12),
      Paint()
        ..color = Colors.black.withOpacity(0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    // Carrosserie
    final body = RRect.fromRectAndRadius(
        const Rect.fromLTWH(5, 4, w - 10, h - 8), const Radius.circular(13));
    canvas.drawRRect(body, Paint()..color = const Color(0xFF111111));
    canvas.drawRRect(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = AppGoldTheme.goldAccent,
    );
    // Pare-brise avant (en haut = direction du déplacement)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(10, 16, w - 20, 12), const Radius.circular(4)),
      Paint()..color = AppGoldTheme.goldAccent.withOpacity(0.85),
    );
    // Toit
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(10, 30, w - 20, 14), const Radius.circular(3)),
      Paint()..color = const Color(0xFF262626),
    );
    // Lunette arrière
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(10, 46, w - 20, 9), const Radius.circular(3)),
      Paint()..color = AppGoldTheme.goldAccent.withOpacity(0.55),
    );
    // Phares
    final light = Paint()..color = Colors.white;
    canvas.drawCircle(const Offset(11, 8), 2.2, light);
    canvas.drawCircle(const Offset(w - 11, 8), 2.2, light);

    final img = await recorder
        .endRecording()
        .toImage((w * ratio).round(), (h * ratio).round());
    final data = await img.toByteData(format: ImageByteFormat.png);
    if (data == null || !mounted) return;
    setState(() {
      // google_maps_flutter >= 2.8 : BitmapDescriptor.bytes
      // (anciennes versions : BitmapDescriptor.fromBytes(bytes))
      _carIcon = BitmapDescriptor.bytes(
        data.buffer.asUint8List(),
        imagePixelRatio: ratio,
      );
    });
  }

  // ---------------------------------------------------------------------
  // SOCKET : position du chauffeur + statut de la réservation
  // ---------------------------------------------------------------------
  Future<void> _connectSocket() async {
    final token = await _storage.read(key: AppConstants.kAccessToken);
    final baseUrl = dotenv.env['API_BASE_URL']?.replaceAll('/api/v1', '') ??
        'http://localhost:3000';
    if (!mounted) return;

    _socket = io.io(
      '$baseUrl/tracking',
      io.OptionBuilder()
          .setTransports(['websocket'])
          .setAuth({'token': token})
          .disableAutoConnect()
          .enableReconnection()
          .build(),
    );

    // À chaque (re)connexion on rejoint la room : le suivi reprend tout seul.
    _socket!.onConnect((_) {
      debugPrint('[TRACKING] connecté');
      _reconnectAttempts = 0;
      _socket!.emit('reservation:join', {'reservationId': widget.reservationId});
      if (mounted) setState(() => _socketOnline = true);
    });
    _socket!.onDisconnect((reason) {
      debugPrint('[TRACKING] disconnect: $reason');
      if (mounted) setState(() => _socketOnline = false);
      // Déconnexion décidée par le SERVEUR (ex. token refusé) : socket.io ne se
      // reconnecte PAS tout seul dans ce cas, on relance nous-mêmes.
      if (reason == 'io server disconnect') _scheduleReconnect();
    });
    // Connexion refusée (token expiré / invalide, serveur injoignable…)
    _socket!.onConnectError((e) {
      debugPrint('[TRACKING] connect_error: $e');
      if (mounted) setState(() => _socketOnline = false);
      _scheduleReconnect();
    });
    _socket!.onError((e) => debugPrint('[TRACKING] error: $e'));

    _socket!.on('location:update', (data) {
      // La position du chauffeur n'est utilisée que tant qu'il vient vers le client
      if (!mounted || _phase != _Phase.toPickup) return;
      final loc = DriverLocation.fromJson(Map<String, dynamic>.from(data as Map));
      final next = LatLng(loc.lat, loc.lng);

      // Le chauffeur renvoie sa position à intervalle régulier même à l'arrêt :
      // on ignore les mises à jour < 2 m pour ne rien reconstruire pour rien.
      final prev = _driverPosition;
      if (prev != null && _haversineKm(prev, next) * 1000 < 2) return;

      _animateDriverTo(next);
      setState(() => _driverPosition = next);
      _refreshRoute();
    });

    // Quand le chauffeur clique « On the Way » / « In Progress » / « Completed »,
    // le serveur envoie le nouveau statut : la carte change toute seule.
    _socket!.on('status:update', (data) {
      final map = Map<String, dynamic>.from(data as Map);
      if (!mounted) return;
      setState(() => _liveStatus = map['status'] as String);
      ref.invalidate(reservationDetailProvider(widget.reservationId));
      // _handleStatus() est déclenché au rebuild (changement de phase).
    });

    _socket!.connect();
  }

  /// Relance la connexion avec un token frais (backoff : 2 s, 4 s, 8 s… max 30 s).
  void _scheduleReconnect() {
    if (!mounted || _phase == _Phase.ended) return;
    if (_reconnectTimer?.isActive ?? false) return;
    final delay =
        Duration(seconds: math.min(30, 2 << math.min(_reconnectAttempts, 4)));
    _reconnectAttempts++;
    _reconnectTimer = Timer(delay, () async {
      if (!mounted || _phase == _Phase.ended) return;
      // Le token a pu expirer : un appel REST le rafraîchit (intercepteur), puis on le relit.
      try {
        ref.invalidate(reservationDetailProvider(widget.reservationId));
        await ref.read(reservationDetailProvider(widget.reservationId).future);
      } catch (_) {}
      final token = await _storage.read(key: AppConstants.kAccessToken);
      if (!mounted || _phase == _Phase.ended) return;
      _socket?.auth = {'token': token};
      _socket?.connect();
    });
  }

  @override
  void dispose() {
    _reconnectTimer?.cancel();
    _clientSub?.cancel();
    _moveCtrl.dispose();
    _driverVisual.dispose();
    _http.close(force: true);
    _socket?.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------
  // GESTION AUTOMATIQUE DES ÉTATS
  // ---------------------------------------------------------------------
  void _resetRouteState() {
    _routePoints = [];
    _isRealRoute = false;
    _distanceKm = null;
    _etaMin = null;
    _routeTotalKm = 0;
    _routeTotalMin = 0;
    _lastRouteAt = null;
    _lastRouteOrigin = null;
    _lastTargetKey = null;
    _didInitialFit = false;
  }

  /// Retire le chauffeur de la carte (animation, position, tracé).
  void _clearDriver() {
    _moveCtrl.stop();
    _driverVisual.value = null;
    _lastFixAt = null;
    setState(() {
      _driverPosition = null;
      _resetRouteState();
    });
  }

  /// Appelé après chaque rebuild : n'agit que lorsque la PHASE change.
  void _handleStatus() {
    if (!mounted) return;
    final phase = _phase;
    if (phase == _handledPhase) return;
    _handledPhase = phase;

    switch (phase) {
      case _Phase.idle:
        _stopClientTracking();
        break;

      case _Phase.toPickup:
        // Chauffeur assigné / On the Way : seulement le chauffeur + son itinéraire
        _stopClientTracking();
        setState(() {
          _clientProblem = null;
          _clientLocationOn = false;
          _resetRouteState();
        });
        _following = true;
        if (_driverPosition != null) {
          _refreshRoute(force: true);
        } else {
          WidgetsBinding.instance.addPostFrameCallback((_) => _fitCamera());
        }
        break;

      case _Phase.onTrip:
        // In Progress : le chauffeur et son itinéraire disparaissent,
        // on n'affiche plus que la position actuelle du client.
        _clearDriver();
        _following = true;
        _startClientTracking();
        WidgetsBinding.instance.addPostFrameCallback((_) => _fitCamera());
        break;

      case _Phase.ended:
        _stopLive();
        break;
    }
  }

  /// Completed / Cancelled : arrêt complet du suivi GPS temps réel.
  void _stopLive() {
    _stopClientTracking();
    _socket?.off('location:update');
    _socket?.disconnect();
    _moveCtrl.stop();
    _driverVisual.value = null;
    setState(() {
      _driverPosition = null;
      _socketOnline = false;
      _clientLocationOn = false;
      _clientProblem = null;
      _resetRouteState();
    });
    _following = false;
    WidgetsBinding.instance.addPostFrameCallback((_) => _fitCamera());
  }

  // ---------------------------------------------------------------------
  // POSITION DU CLIENT (In Progress uniquement)
  // ---------------------------------------------------------------------
  Future<void> _startClientTracking() async {
    if (_clientSub != null) return;
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        if (mounted) setState(() => _clientProblem = 'service');
        return;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.deniedForever) {
        if (mounted) setState(() => _clientProblem = 'forever');
        return;
      }
      if (perm == LocationPermission.denied) {
        if (mounted) setState(() => _clientProblem = 'denied');
        return;
      }
      // Le statut a pu changer pendant la demande de permission
      if (!mounted || _phase != _Phase.onTrip || _clientSub != null) return;

      _clientSub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 5,
        ),
      ).listen(
        _onClientPosition,
        onError: (_) {
          if (mounted) setState(() => _clientProblem = 'service');
        },
      );
      setState(() {
        _clientLocationOn = true; // active le point bleu natif de Google Maps
        _clientProblem = null;
      });
    } catch (_) {
      if (mounted) setState(() => _clientProblem = 'service');
    }
  }

  void _stopClientTracking() {
    _clientSub?.cancel();
    _clientSub = null;
  }

  /// Le point bleu est dessiné par Google Maps ; ici on ne fait que suivre
  /// le client avec la caméra (tant qu'il n'a pas touché la carte).
  void _onClientPosition(Position p) {
    if (!mounted || _phase != _Phase.onTrip) return;
    if (!_following) return;
    final now = DateTime.now();
    final first = _lastFitAt == null;
    if (!first &&
        now.difference(_lastFitAt!) < const Duration(milliseconds: 1200)) {
      return;
    }
    _lastFitAt = now;
    final pos = LatLng(p.latitude, p.longitude);
    _mapController?.animateCamera(first
        ? CameraUpdate.newLatLngZoom(pos, 17)
        : CameraUpdate.newLatLng(pos));
  }

  Future<void> _onClientProblemAction() async {
    switch (_clientProblem) {
      case 'service':
        await Geolocator.openLocationSettings();
        break;
      case 'forever':
        await Geolocator.openAppSettings();
        break;
      default:
        setState(() => _clientProblem = null);
        _startClientTracking();
    }
  }

  // ---------------------------------------------------------------------
  // ANIMATION DU MARQUEUR CHAUFFEUR (interpolation entre deux positions GPS)
  // ---------------------------------------------------------------------
  void _animateDriverTo(LatLng next) {
    final now = DateTime.now();
    final gapMs =
        _lastFixAt == null ? 1400 : now.difference(_lastFixAt!).inMilliseconds;
    _lastFixAt = now;

    final current = _driverVisual.value;
    if (current == null) {
      final r = _reservation;
      final b = r != null ? _bearing(next, LatLng(r.pickupLat, r.pickupLng)) : 0.0;
      _lastBearing = b;
      _driverVisual.value = _DriverVisual(next, b);
      return;
    }
    final from = current.position;
    final distM = _haversineKm(from, next) * 1000;
    if (distM < 1) return;

    // Grand saut (reconnexion...) : on téléporte au lieu d'animer
    if (distM > 800) {
      _moveCtrl.stop();
      _driverVisual.value = _DriverVisual(next, _lastBearing);
      return;
    }

    // L'animation dure autant que l'intervalle entre deux positions :
    // le marqueur glisse en continu, sans à-coups ni temps d'arrêt.
    _moveCtrl.duration =
        Duration(milliseconds: gapMs.clamp(700, 3500).toInt());

    // On ne change le cap que si le déplacement est significatif (anti-jitter GPS)
    final bearing = distM > 4 ? _bearing(from, next) : _lastBearing;
    _animFrom = from;
    _animTo = next;
    _animFromBearing = current.bearing;
    _animToBearing = bearing;
    _lastBearing = bearing;
    _moveCtrl.forward(from: 0);
  }

  void _onAnimTick() {
    final from = _animFrom, to = _animTo;
    if (from == null || to == null) return;
    final t = _moveCtrl.value;
    _driverVisual.value = _DriverVisual(
      LatLng(
        from.latitude + (to.latitude - from.latitude) * t,
        from.longitude + (to.longitude - from.longitude) * t,
      ),
      _lerpAngle(_animFromBearing, _animToBearing, t),
    );
  }

  /// Retire de la polyligne la partie déjà parcourue.
  /// Retourne la distance (km) entre le chauffeur et l'itinéraire.
  double _trimRoute(LatLng driver) {
    if (!_isRealRoute || _routePoints.length < 2) return 0;
    final cosLat = math.cos(driver.latitude * math.pi / 180);
    int best = 0;
    double bestD = double.infinity;
    for (int i = 0; i < _routePoints.length; i++) {
      final dLat = _routePoints[i].latitude - driver.latitude;
      final dLng = (_routePoints[i].longitude - driver.longitude) * cosLat;
      final d = dLat * dLat + dLng * dLng;
      if (d < bestD) {
        bestD = d;
        best = i;
      }
    }
    final offRouteKm = math.sqrt(bestD) * 111.32;
    _routePoints = [
      driver,
      ..._routePoints.sublist(math.min(best + 1, _routePoints.length - 1)),
    ];
    return offRouteKm;
  }

  // ---------------------------------------------------------------------
  // GOOGLE DIRECTIONS (vrai itinéraire routier, comme Google Maps)
  // ---------------------------------------------------------------------
  Future<_RouteResult?> _fetchDirections(LatLng origin, LatLng dest) async {
    final apiKey = dotenv.env['GOOGLE_MAPS_API_KEY'];
    if (apiKey == null || apiKey.isEmpty || _fetchingRoute) return null;

    _fetchingRoute = true;
    try {
      final url = 'https://maps.googleapis.com/maps/api/directions/json'
          '?origin=${origin.latitude},${origin.longitude}'
          '&destination=${dest.latitude},${dest.longitude}'
          '&mode=driving&language=fr&departure_time=now&key=$apiKey';

      final req = await _http
          .getUrl(Uri.parse(url))
          .timeout(const Duration(seconds: 10));
      final res = await req.close().timeout(const Duration(seconds: 10));
      final body = await res.transform(utf8.decoder).join();

      final json = jsonDecode(body) as Map<String, dynamic>;
      final routes = json['routes'] as List?;
      if (json['status'] != 'OK' || routes == null || routes.isEmpty) {
        return null;
      }
      final route = routes.first as Map<String, dynamic>;
      final leg = (route['legs'] as List).first as Map<String, dynamic>;

      // Polyligne détaillée (étape par étape) = tracé fidèle aux rues,
      // contrairement à overview_polyline qui est simplifiée.
      final points = <LatLng>[];
      final steps = leg['steps'] as List?;
      if (steps != null) {
        for (final s in steps) {
          points.addAll(_decodePolyline(
              (s as Map<String, dynamic>)['polyline']['points'] as String));
        }
      }
      if (points.isEmpty) {
        points.addAll(
            _decodePolyline(route['overview_polyline']['points'] as String));
      }
      if (points.isEmpty) return null;

      final meters = (leg['distance']['value'] as num).toDouble();
      // Durée avec trafic en temps réel si disponible
      final seconds = ((leg['duration_in_traffic']?['value'] ??
              leg['duration']['value']) as num)
          .toDouble();
      return _RouteResult(points, meters / 1000, seconds / 60);
    } catch (_) {
      return null; // on garde l'ancien tracé en secours
    } finally {
      _lastRouteAt = DateTime.now(); // évite de marteler l'API en cas d'erreur
      _fetchingRoute = false;
    }
  }

  Future<void> _refreshRoute({bool force = false}) async {
    if (_phase != _Phase.toPickup) return;
    final r = _reservation;
    final driver = _driverPosition;
    if (r == null || driver == null) return;
    final target = LatLng(r.pickupLat, r.pickupLng);

    final targetKey = 'pickup:${target.latitude},${target.longitude}';
    final targetChanged = targetKey != _lastTargetKey;
    _lastTargetKey = targetKey;

    // 1) Mise à jour immédiate (sans attendre le réseau)
    double offRouteKm = 0;
    if (mounted) {
      setState(() {
        if (targetChanged) {
          _isRealRoute = false;
          _routePoints = [driver, target];
        }
        if (_isRealRoute) {
          // On "mange" la route au fur et à mesure que le chauffeur avance
          offRouteKm = _trimRoute(driver);
          final remaining = _polylineKm(_routePoints);
          _distanceKm = remaining;
          if (_routeTotalKm > 0) {
            _etaMin = math.max(
                1, (_routeTotalMin * (remaining / _routeTotalKm)).ceil());
          }
        } else {
          // Estimation provisoire en attendant le vrai itinéraire (rien n'est tracé)
          final straightKm = _haversineKm(driver, target);
          _routePoints = [driver, target];
          _distanceKm = straightKm;
          _etaMin = math.max(1, (straightKm / 30 * 60).ceil());
        }
      });
    }

    if (!_didInitialFit || targetChanged) {
      _didInitialFit = true;
      _following = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _fitCamera());
    } else if (_following && _fitThrottleElapsed()) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _fitCamera());
    }

    // 2) Vrai trajet via Google Directions (limité pour économiser les appels)
    final movedEnough = _lastRouteOrigin == null ||
        _haversineKm(_lastRouteOrigin!, driver) > 0.15;
    final waitedEnough = _lastRouteAt == null ||
        DateTime.now().difference(_lastRouteAt!) > const Duration(seconds: 25);
    final offRoute = offRouteKm > 0.06; // chauffeur à > 60 m de l'itinéraire
    if (_fetchingRoute) return;
    if (!force &&
        !targetChanged &&
        !offRoute &&
        _isRealRoute &&
        !(movedEnough && waitedEnough)) {
      return;
    }
    if (!force &&
        !targetChanged &&
        !offRoute &&
        !_isRealRoute &&
        !waitedEnough &&
        _lastRouteAt != null) {
      return;
    }

    final res = await _fetchDirections(driver, target);
    // La phase a pu changer pendant l'appel réseau : on jette le résultat périmé.
    if (res == null || !mounted || _phase != _Phase.toPickup) return;
    _lastRouteOrigin = driver;
    setState(() {
      _routePoints = res.points;
      _isRealRoute = true;
      _routeTotalKm = res.km;
      _routeTotalMin = res.minutes;
      _distanceKm = res.km;
      _etaMin = math.max(1, res.minutes.ceil());
    });
  }

  bool _fitThrottleElapsed() =>
      _lastFitAt == null ||
      DateTime.now().difference(_lastFitAt!) > const Duration(seconds: 6);

  // ---------------------------------------------------------------------
  // CAMÉRA
  // ---------------------------------------------------------------------
  void _recenter() {
    _following = true;
    _lastFitAt = null; // débloque la limitation de fréquence
    _fitCamera();
  }

  Future<void> _fitCamera() async {
    final controller = _mapController;
    final r = _reservation;
    if (controller == null || r == null) return;
    _lastFitAt = DateTime.now();

    final pickup = LatLng(r.pickupLat, r.pickupLng);
    final dest = (r.destinationLat != null && r.destinationLng != null)
        ? LatLng(r.destinationLat!, r.destinationLng!)
        : null;

    try {
      switch (_phase) {
        case _Phase.onTrip:
          // Le point bleu est géré par Google Maps : on se recentre dessus
          try {
            final p = await Geolocator.getCurrentPosition(
              locationSettings: const LocationSettings(
                  accuracy: LocationAccuracy.high),
            );
            await controller.animateCamera(CameraUpdate.newLatLngZoom(
                LatLng(p.latitude, p.longitude), 17));
          } catch (_) {
            await controller.animateCamera(
                CameraUpdate.newLatLngZoom(pickup, 16));
          }
          return;

        case _Phase.toPickup:
          final driver = _driverVisual.value?.position ?? _driverPosition;
          if (driver == null) {
            await controller.animateCamera(CameraUpdate.newLatLngZoom(
                pickup, AppConstants.kDefaultMapZoom));
            return;
          }
          await _fitBounds(controller, [pickup, driver, ..._routePoints]);
          return;

        case _Phase.ended:
          await _fitBounds(controller, [pickup, if (dest != null) dest]);
          return;

        case _Phase.idle:
          await controller.animateCamera(CameraUpdate.newLatLngZoom(
              pickup, AppConstants.kDefaultMapZoom));
          return;
      }
    } catch (_) {
      // La carte n'est pas encore prête : on ignore
    }
  }

  Future<void> _fitBounds(
      GoogleMapController controller, List<LatLng> points) async {
    if (points.length == 1) {
      await controller.animateCamera(CameraUpdate.newLatLngZoom(
          points.first, AppConstants.kDefaultMapZoom));
      return;
    }
    double minLat = points.first.latitude, maxLat = points.first.latitude;
    double minLng = points.first.longitude, maxLng = points.first.longitude;
    for (final p in points) {
      minLat = math.min(minLat, p.latitude);
      maxLat = math.max(maxLat, p.latitude);
      minLng = math.min(minLng, p.longitude);
      maxLng = math.max(maxLng, p.longitude);
    }
    if ((maxLat - minLat).abs() < 0.0001 && (maxLng - minLng).abs() < 0.0001) {
      await controller.animateCamera(CameraUpdate.newLatLngZoom(
          LatLng((minLat + maxLat) / 2, (minLng + maxLng) / 2), 17));
    } else {
      await controller.animateCamera(CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(minLat, minLng),
          northeast: LatLng(maxLat, maxLng),
        ),
        80,
      ));
    }
  }

  // ---------------------------------------------------------------------
  // BUILD
  // ---------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final reservationAsync =
        ref.watch(reservationDetailProvider(widget.reservationId));
    final strings = ref.watch(stringsProvider);

    return Scaffold(
      backgroundColor: AppGoldTheme.background,
      body: reservationAsync.when(
        data: (reservation) => _buildContent(reservation, strings),
        loading: () => const Center(
          child: CircularProgressIndicator(
            color: AppGoldTheme.goldAccent,
            strokeWidth: 2.0,
          ),
        ),
        error: (e, _) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline_rounded,
                  color: AppGoldTheme.goldAccent, size: 40),
              const SizedBox(height: 12),
              Text(
                strings.t('could_not_load_trip'),
                style: const TextStyle(color: AppGoldTheme.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Tracé style Google Maps (contour foncé + trait bleu), affiché seulement
  /// quand c'est le VRAI itinéraire routier (jamais une ligne droite).
  Set<Polyline> _buildPolylines() {
    if (_phase != _Phase.toPickup || !_isRealRoute || _routePoints.length < 2) {
      return const {};
    }
    return {
      Polyline(
        polylineId: const PolylineId('route_outline'),
        points: _routePoints,
        color: const Color(0xFF1558B0),
        width: 9,
        startCap: Cap.roundCap,
        endCap: Cap.roundCap,
        jointType: JointType.round,
        geodesic: false,
      ),
      Polyline(
        polylineId: const PolylineId('route'),
        points: _routePoints,
        color: const Color(0xFF4285F4),
        width: 6,
        startCap: Cap.roundCap,
        endCap: Cap.roundCap,
        jointType: JointType.round,
        geodesic: false,
      ),
    };
  }

  Widget _buildMap(Reservation reservation, LatLng pickup, String driverName) {
    final screenHeight = MediaQuery.of(context).size.height;
    final phase = _phase;

    final showPickup = phase == _Phase.idle ||
        phase == _Phase.ended ||
        (phase == _Phase.toPickup && _showPickupPinWhileDriverComes);
    final showDestination = phase == _Phase.ended &&
        reservation.destinationLat != null &&
        reservation.destinationLng != null;

    final staticMarkers = <Marker>{
      if (showPickup)
        Marker(
          markerId: const MarkerId('pickup'),
          position: pickup,
          icon: _clientIcon ??
              BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueYellow),
          anchor: const Offset(0.5, 0.95),
          infoWindow: InfoWindow(
            title: 'Prise en charge',
            snippet: reservation.pickupAddress,
          ),
          zIndex: 2,
        ),
      if (showDestination)
        Marker(
          markerId: const MarkerId('destination'),
          position:
              LatLng(reservation.destinationLat!, reservation.destinationLng!),
          icon: _destinationIcon ??
              BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
          anchor: const Offset(0.5, 0.95),
          infoWindow: InfoWindow(
            title: 'Destination',
            snippet: reservation.destinationAddress,
          ),
          zIndex: 1,
        ),
    };

    // Seul ce sous-arbre est reconstruit à chaque frame de l'animation :
    // le panneau du bas et la barre du haut ne bougent pas => fluide.
    return Listener(
      // Dès que l'utilisateur touche la carte, on arrête de recadrer automatiquement
      onPointerDown: (_) => _following = false,
      child: ValueListenableBuilder<_DriverVisual?>(
        valueListenable: _driverVisual,
        builder: (context, driver, _) {
          return GoogleMap(
            initialCameraPosition: CameraPosition(
              target: pickup,
              zoom: AppConstants.kDefaultMapZoom,
            ),
            // Laisse de la place au panneau du bas et à la barre du haut
            padding: EdgeInsets.only(
              top: 170,
              bottom: screenHeight * _sheetInitialSize,
            ),
            onMapCreated: (c) {
              // Style Google Maps natif (rues, noms de rues, boutiques, POI, bâtiments)
              _mapController = c;
              WidgetsBinding.instance.addPostFrameCallback((_) => _fitCamera());
            },
            markers: {
              ...staticMarkers,
              // Le chauffeur n'est visible que tant qu'il vient chercher le client
              if (driver != null && phase == _Phase.toPickup)
                Marker(
                  markerId: const MarkerId('driver'),
                  position: driver.position,
                  icon: _carIcon ??
                      BitmapDescriptor.defaultMarkerWithHue(
                          BitmapDescriptor.hueAzure),
                  rotation: driver.bearing,
                  flat: true, // la voiture reste "posée" sur la carte
                  anchor: const Offset(0.5, 0.5),
                  infoWindow: InfoWindow(title: driverName),
                  zIndex: 3,
                ),
            },
            polylines: _buildPolylines(),
            mapType: MapType.normal,
            trafficEnabled: _trafficOn,
            buildingsEnabled: true,
            indoorViewEnabled: false,
            minMaxZoomPreference: const MinMaxZoomPreference(3, 20),
            // Position actuelle du client : uniquement pendant In Progress
            myLocationEnabled: phase == _Phase.onTrip && _clientLocationOn,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            compassEnabled: false,
            mapToolbarEnabled: false,
            rotateGesturesEnabled: true,
            tiltGesturesEnabled: true,
          );
        },
      ),
    );
  }

  Widget _buildContent(Reservation reservation, AppStrings strings) {
    _reservation = reservation;
    // Réagit aux changements de phase (On the Way → In Progress → Completed)
    WidgetsBinding.instance.addPostFrameCallback((_) => _handleStatus());

    final pickup = LatLng(reservation.pickupLat, reservation.pickupLng);
    final effectiveStatus = _liveStatus ?? reservation.status;
    final phase = _phaseOf(effectiveStatus);
    final hasChauffeur =
        reservation.chauffeurId != null || reservation.chauffeurName != null;
    final screenHeight = MediaQuery.of(context).size.height;
    final driverName = reservation.chauffeurName ?? strings.t('your_chauffeur');

    return Stack(
      children: [
        // Carte Google Maps en arrière-plan
        _buildMap(reservation, pickup, driverName),

        // Barre d'actions supérieure + carte d'information
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: [
                Row(
                  children: [
                    _GlassIconButton(
                      icon: Icons.arrow_back_ios_new_rounded,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                    const Spacer(),
                    BLStatusBadge(status: effectiveStatus),
                    const SizedBox(width: 8),
                    ShareIconButton(reservationId: widget.reservationId),
                    const SizedBox(width: 8),
                    _GlassIconButton(
                      icon: Icons.chat_bubble_outline_rounded,
                      onTap: () => context.push('/chat/${widget.reservationId}'),
                    ),
                  ],
                ),
                if (phase == _Phase.ended) ...[
                  const SizedBox(height: 12),
                  _InfoCard(
                    icon: _isCancelled
                        ? Icons.cancel_outlined
                        : Icons.check_circle_outline_rounded,
                    color: _isCancelled
                        ? AppGoldTheme.logoutRed
                        : AppGoldTheme.goldAccent,
                    title: _isCancelled ? 'COURSE ANNULÉE' : 'COURSE TERMINÉE',
                    subtitle: (reservation.destinationAddress != null &&
                            reservation.destinationAddress!.isNotEmpty)
                        ? '${reservation.pickupAddress} ➜ ${reservation.destinationAddress}'
                        : reservation.pickupAddress,
                  ),
                ] else if (phase == _Phase.onTrip) ...[
                  const SizedBox(height: 12),
                  const _InfoCard(
                    icon: Icons.my_location_rounded,
                    color: AppGoldTheme.goldAccent,
                    title: 'COURSE EN COURS',
                    subtitle: 'Votre position actuelle est affichée sur la carte',
                  ),
                  if (_clientProblem != null) ...[
                    const SizedBox(height: 8),
                    _ActionBanner(
                      text: _clientProblem == 'service'
                          ? 'Activez le GPS pour afficher votre position.'
                          : _clientProblem == 'forever'
                              ? 'Localisation refusée : autorisez-la dans les réglages.'
                              : 'Autorisez la localisation pour afficher votre position.',
                      actionLabel: _clientProblem == 'service'
                          ? 'Activer'
                          : _clientProblem == 'forever'
                              ? 'Réglages'
                              : 'Autoriser',
                      onAction: _onClientProblemAction,
                    ),
                  ],
                ] else if (hasChauffeur) ...[
                  const SizedBox(height: 12),
                  _DistanceCard(
                    driverName: driverName,
                    distanceKm: _distanceKm,
                    etaMin: _etaMin,
                    hasDriverPosition: _driverPosition != null,
                    toDestination: false,
                    onRecenter: _recenter,
                  ),
                ],
                if (phase == _Phase.toPickup && !_socketOnline) ...[
                  const SizedBox(height: 8),
                  const _ConnectionBanner(),
                ],
              ],
            ),
          ),
        ),

        // Boutons (recentrage pendant la course + trafic), au-dessus du panneau
        Positioned(
          right: 16,
          bottom: screenHeight * _sheetInitialSize + 16,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (phase == _Phase.onTrip) ...[
                _GlassIconButton(
                  icon: Icons.my_location_rounded,
                  onTap: _recenter,
                ),
                const SizedBox(height: 10),
              ],
              _GlassIconButton(
                icon: _trafficOn ? Icons.traffic_rounded : Icons.traffic_outlined,
                onTap: () => setState(() => _trafficOn = !_trafficOn),
              ),
            ],
          ),
        ),

        // Panneau inférieur coulissant
        DraggableScrollableSheet(
          initialChildSize: _sheetInitialSize,
          minChildSize: 0.28,
          maxChildSize: 0.75,
          builder: (context, scrollController) {
            return Container(
              decoration: BoxDecoration(
                color: AppGoldTheme.cardBackground,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(20)),
                border: const Border(
                  top: BorderSide(color: AppGoldTheme.cardBorder, width: 1),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.8),
                    blurRadius: 25,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                children: [
                  // Poignée visuelle (Drag Handle)
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppGoldTheme.textSecondary.withOpacity(0.4),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Catégorie et Référence
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            (reservation.category?.displayName ?? '')
                                .toUpperCase(),
                            style: const TextStyle(
                              color: AppGoldTheme.goldAccent,
                              fontSize: 16,
                              letterSpacing: 1.2,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'REF: ${reservation.referenceCode}',
                            style: const TextStyle(
                              color: AppGoldTheme.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppGoldTheme.goldAccent.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppGoldTheme.goldAccent.withOpacity(0.4),
                            width: 0.8,
                          ),
                        ),
                        child: Text(
                          phase == _Phase.ended
                              ? (_isCancelled ? 'ANNULÉ' : 'TERMINÉ')
                              : 'SUIVI EN DIRECT',
                          style: const TextStyle(
                            color: AppGoldTheme.goldAccent,
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Frise Chronologique du Statut
                  _StatusTimeline(
                      currentStatus: effectiveStatus, strings: strings),

                  if (hasChauffeur) ...[
                    const SizedBox(height: 20),
                    const Divider(color: AppGoldTheme.dividerColor, height: 1),
                    const SizedBox(height: 16),
                    _ChauffeurCard(reservation: reservation, strings: strings),
                  ],

                  if (reservation.vehicleMake != null) ...[
                    const SizedBox(height: 12),
                    _VehicleCard(reservation: reservation),
                  ],
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

// === CARTE D'INFORMATION (course en cours / terminée / annulée) ===
class _InfoCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;

  const _InfoCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppGoldTheme.background.withOpacity(0.75),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withOpacity(0.35), width: 1),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: color,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppGoldTheme.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// === BANDEAU AVEC BOUTON D'ACTION (GPS / permission du client) ===
class _ActionBanner extends StatelessWidget {
  final String text;
  final String actionLabel;
  final VoidCallback onAction;

  const _ActionBanner({
    required this.text,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(left: 12, right: 4, top: 4, bottom: 4),
      decoration: BoxDecoration(
        color: AppGoldTheme.background.withOpacity(0.85),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppGoldTheme.logoutRed.withOpacity(0.5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.location_off_rounded,
              size: 16, color: AppGoldTheme.logoutRed),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                  color: AppGoldTheme.textSecondary, fontSize: 11),
            ),
          ),
          TextButton(onPressed: onAction, child: Text(actionLabel)),
        ],
      ),
    );
  }
}

// === BANDEAU "RECONNEXION AU SUIVI" ===
class _ConnectionBanner extends StatelessWidget {
  const _ConnectionBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppGoldTheme.background.withOpacity(0.85),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppGoldTheme.cardBorder),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 12,
            height: 12,
            child: CircularProgressIndicator(
                strokeWidth: 1.5, color: AppGoldTheme.goldAccent),
          ),
          SizedBox(width: 10),
          Text(
            'Reconnexion au suivi en direct…',
            style: TextStyle(color: AppGoldTheme.textSecondary, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

// === CARTE DISTANCE / ETA (VERRE DÉPOLI) ===
class _DistanceCard extends StatelessWidget {
  final String driverName;
  final double? distanceKm;
  final int? etaMin;
  final bool hasDriverPosition;
  final bool toDestination;
  final VoidCallback onRecenter;

  const _DistanceCard({
    required this.driverName,
    required this.distanceKm,
    required this.etaMin,
    required this.hasDriverPosition,
    required this.toDestination,
    required this.onRecenter,
  });

  @override
  Widget build(BuildContext context) {
    final ready = hasDriverPosition && distanceKm != null;

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppGoldTheme.background.withOpacity(0.75),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppGoldTheme.goldAccent.withOpacity(0.35),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppGoldTheme.goldAccent.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  ready ? Icons.route_rounded : Icons.hourglass_top_rounded,
                  color: AppGoldTheme.goldAccent,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ready
                          ? (toDestination
                              ? 'DESTINATION DANS ${_formatDistance(distanceKm!).toUpperCase()}'
                              : 'CHAUFFEUR À ${_formatDistance(distanceKm!).toUpperCase()}')
                          : 'POSITION DU CHAUFFEUR…',
                      style: const TextStyle(
                        color: AppGoldTheme.goldAccent,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      ready && etaMin != null
                          ? '$driverName • ~$etaMin min'
                          : 'En attente du signal GPS de $driverName',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppGoldTheme.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: onRecenter,
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppGoldTheme.cardBorder),
                  ),
                  child: const Icon(
                    Icons.center_focus_strong_rounded,
                    color: AppGoldTheme.textPrimary,
                    size: 17,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// === BOUTON AVEC EFFET DE VERRE (GLASSMORPHISM) ===
class _GlassIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _GlassIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Material(
          color: AppGoldTheme.background.withOpacity(0.7),
          child: InkWell(
            onTap: onTap,
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppGoldTheme.cardBorder, width: 1),
              ),
              child: Icon(icon, color: AppGoldTheme.textPrimary, size: 18),
            ),
          ),
        ),
      ),
    );
  }
}

// === TIMELINE DE STATUT DU TRAJET ===
class _StatusTimeline extends StatelessWidget {
  final String currentStatus;
  final AppStrings strings;

  const _StatusTimeline({required this.currentStatus, required this.strings});

  static const _steps = [
    ('confirmed', 'Confirmé'),
    ('chauffeur_assigned', 'Assigné'),
    ('on_the_way', 'En route'),
    ('arrived', 'Arrivé'),
    ('in_progress', 'À bord'),
    ('completed', 'Terminé'),
  ];

  @override
  Widget build(BuildContext context) {
    final currentIndex = _steps
        .indexWhere((s) => s.$1.toLowerCase() == currentStatus.toLowerCase());

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: List.generate(_steps.length, (i) {
          final isReached = i <= currentIndex;
          final isCurrent = i == currentIndex;

          return Expanded(
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 2,
                        color: i == 0
                            ? Colors.transparent
                            : (i <= currentIndex
                                ? AppGoldTheme.goldAccent
                                : AppGoldTheme.dividerColor),
                      ),
                    ),
                    Container(
                      width: isCurrent ? 14 : 10,
                      height: isCurrent ? 14 : 10,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isReached
                            ? AppGoldTheme.goldAccent
                            : AppGoldTheme.cardBackground,
                        border: Border.all(
                          color: isReached
                              ? AppGoldTheme.goldSubtle
                              : AppGoldTheme.cardBorder,
                          width: isCurrent ? 2 : 1,
                        ),
                        boxShadow: isCurrent
                            ? [
                                BoxShadow(
                                  color: AppGoldTheme.goldAccent
                                      .withOpacity(0.5),
                                  blurRadius: 6,
                                )
                              ]
                            : null,
                      ),
                    ),
                    Expanded(
                      child: Container(
                        height: 2,
                        color: i == _steps.length - 1
                            ? Colors.transparent
                            : (i < currentIndex
                                ? AppGoldTheme.goldAccent
                                : AppGoldTheme.dividerColor),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  _steps[i].$2.toUpperCase(),
                  style: TextStyle(
                    color: isReached
                        ? AppGoldTheme.goldSubtle
                        : AppGoldTheme.textSecondary,
                    fontSize: 8,
                    fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w400,
                    letterSpacing: 0.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

// === CARTE DU CHAUFFEUR ===
class _ChauffeurCard extends StatelessWidget {
  const _ChauffeurCard({required this.reservation, required this.strings});

  final Reservation reservation;
  final AppStrings strings;

  Future<void> _call() async {
    final phone = reservation.chauffeurPhone;
    if (phone == null || phone.isEmpty) return;
    final uri = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  @override
  Widget build(BuildContext context) {
    final name = reservation.chauffeurName ?? strings.t('your_chauffeur');
    final avatarUrl = reservation.chauffeurAvatarUrl;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppGoldTheme.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppGoldTheme.cardBorder, width: 1),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                  color: AppGoldTheme.goldSubtle.withOpacity(0.4), width: 1),
            ),
            child: CircleAvatar(
              radius: 20,
              backgroundColor: AppGoldTheme.background,
              backgroundImage: avatarUrl != null && avatarUrl.isNotEmpty
                  ? NetworkImage(avatarUrl)
                  : null,
              child: avatarUrl == null || avatarUrl.isEmpty
                  ? Text(
                      name.isNotEmpty ? name[0].toUpperCase() : 'C',
                      style: const TextStyle(
                        color: AppGoldTheme.goldAccent,
                        fontSize: 16,
                        fontWeight: FontWeight.w400,
                      ),
                    )
                  : null,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'VOTRE CHAUFFEUR',
                  style: TextStyle(
                    color: AppGoldTheme.goldSubtle,
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  name,
                  style: const TextStyle(
                    color: AppGoldTheme.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          if (reservation.chauffeurPhone != null &&
              reservation.chauffeurPhone!.isNotEmpty)
            Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(22),
                onTap: _call,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppGoldTheme.goldAccent,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppGoldTheme.goldAccent.withOpacity(0.25),
                        blurRadius: 10,
                      )
                    ],
                  ),
                  child: const Icon(
                    Icons.phone_rounded,
                    color: AppGoldTheme.background,
                    size: 18,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// === CARTE DU VÉHICULE ===
class _VehicleCard extends StatelessWidget {
  const _VehicleCard({required this.reservation});

  final Reservation reservation;

  @override
  Widget build(BuildContext context) {
    final photoUrl = reservation.vehiclePhotoUrl;
    final vehicleTitle =
        '${reservation.vehicleMake ?? ''} ${reservation.vehicleModel ?? ''}'
            .trim();
    final vehicleDetails = [
      if (reservation.vehicleColor != null &&
          reservation.vehicleColor!.isNotEmpty)
        reservation.vehicleColor,
      if (reservation.vehiclePlateNumber != null &&
          reservation.vehiclePlateNumber!.isNotEmpty)
        reservation.vehiclePlateNumber,
    ].join(' • ');

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppGoldTheme.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppGoldTheme.cardBorder, width: 1),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 38,
            decoration: BoxDecoration(
              color: AppGoldTheme.background,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppGoldTheme.cardBorder, width: 1),
            ),
            child: photoUrl != null && photoUrl.isNotEmpty
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      photoUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.directions_car_filled_rounded,
                        color: AppGoldTheme.goldSubtle,
                        size: 20,
                      ),
                    ),
                  )
                : const Icon(
                    Icons.directions_car_filled_rounded,
                    color: AppGoldTheme.goldSubtle,
                    size: 20,
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  vehicleTitle.isNotEmpty ? vehicleTitle : 'Véhicule assigné',
                  style: const TextStyle(
                    color: AppGoldTheme.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (vehicleDetails.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    vehicleDetails,
                    style: const TextStyle(
                      color: AppGoldTheme.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
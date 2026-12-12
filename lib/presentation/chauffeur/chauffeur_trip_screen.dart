// chauffeur_trip_screen.dart
import 'dart:async';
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

class ChauffeurTripScreen extends ConsumerStatefulWidget {
  final String reservationId;
  const ChauffeurTripScreen({super.key, required this.reservationId});

  @override
  ConsumerState<ChauffeurTripScreen> createState() => _ChauffeurTripScreenState();
}

class _ChauffeurTripScreenState extends ConsumerState<ChauffeurTripScreen> {
  io.Socket? _socket;
  StreamSubscription<Position>? _positionSub;
  final _storage = const FlutterSecureStorage();
  bool _updatingStatus = false;

  @override
  void dispose() {
    _positionSub?.cancel();
    _socket?.dispose();
    super.dispose();
  }

  Future<void> _connectSocketAndStartSharing() async {
    if (_socket != null) return; // already connected

    final permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      final requested = await Geolocator.requestPermission();
      if (requested == LocationPermission.denied) return;
    }
    if (permission == LocationPermission.deniedForever) return;

    final token = await _storage.read(key: AppConstants.kAccessToken);
    final baseUrl = dotenv.env['API_BASE_URL']?.replaceAll('/api/v1', '') ?? 'http://localhost:3000';

    _socket = io.io(
      '$baseUrl/tracking',
      io.OptionBuilder().setTransports(['websocket']).setAuth({'token': token}).build(),
    );
    _socket!.connect();

    _positionSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 15, // metres between updates
      ),
    ).listen((position) {
      _socket?.emit('location:update', {
        'reservationId': widget.reservationId,
        'lat': position.latitude,
        'lng': position.longitude,
        'heading': position.heading,
        'speedKmh': position.speed * 3.6,
      });
    });
  }

  void _stopSharing() {
    _positionSub?.cancel();
    _positionSub = null;
    _socket?.dispose();
    _socket = null;
  }

  Future<void> _advanceStatus(String nextStatus) async {
    final strings = ref.read(stringsProvider);
    setState(() => _updatingStatus = true);
    try {
      await ref.read(chauffeurRepoProvider).updateStatus(widget.reservationId, nextStatus);
      ref.invalidate(reservationDetailProvider(widget.reservationId));
      ref.invalidate(chauffeurTripsProvider);

      if (nextStatus == 'on_the_way' || nextStatus == 'arrived' || nextStatus == 'in_progress') {
        await _connectSocketAndStartSharing();
      }
      if (nextStatus == 'completed') {
        _stopSharing();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.t('could_not_update_status'))),
        );
      }
    } finally {
      if (mounted) setState(() => _updatingStatus = false);
    }
  }

  Future<void> _openNavigation(double lat, double lng) async {
    final uri = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=driving');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final reservationAsync = ref.watch(reservationDetailProvider(widget.reservationId));
    final strings = ref.watch(stringsProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: BLAppBar(title: strings.t('trips').substring(0, strings.t('trips').length - (strings.t('trips').endsWith('s') ? 1 : 0))),
      body: reservationAsync.when(
        data: (r) => _buildContent(r, strings),
        loading: () => const Center(child: CircularProgressIndicator(color: BLColors.gold)),
        error: (e, _) => Center(child: Text(strings.t('could_not_load_trip'), style: BLTextStyles.bodyMedium)),
      ),
    );
  }

  Widget _buildContent(Reservation r, AppStrings strings) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(r.referenceCode, style: BLTextStyles.headingMedium),
            BLStatusBadge(status: r.status),
          ]),
          const SizedBox(height: 20),

          BLCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _InfoRow(icon: Icons.circle, color: BLColors.gold, label: r.pickupAddress),
            if (r.destinationAddress != null) ...[
              const SizedBox(height: 10),
              _InfoRow(icon: Icons.location_on, color: BLColors.error, label: r.destinationAddress!),
            ],
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: () => _openNavigation(r.pickupLat, r.pickupLng),
              icon: const Icon(Icons.navigation_outlined, size: 16),
              label: Text(strings.t('navigate_to_pickup')),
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

          BLCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(strings.t('trip_info'), style: BLTextStyles.labelLarge),
            const SizedBox(height: 12),
            Text(
              '${r.scheduledAt.day}/${r.scheduledAt.month}/${r.scheduledAt.year} • '
              '${TimeOfDay.fromDateTime(r.scheduledAt).format(context)}',
              style: BLTextStyles.bodyMedium,
            ),
            if (r.flightNumber != null) ...[
              const SizedBox(height: 6),
              Text('${strings.t('flight_label')}: ${r.flightNumber}', style: BLTextStyles.bodyMedium),
            ],
            if (r.trainNumber != null) ...[
              const SizedBox(height: 6),
              Text('${strings.t('train_label')}: ${r.trainNumber}', style: BLTextStyles.bodyMedium),
            ],
            if (r.notesForChauffeur != null) ...[
              const SizedBox(height: 6),
              Text('${strings.t('notes_label')}: ${r.notesForChauffeur}', style: BLTextStyles.bodyMedium),
            ],
            if (r.meetAndGreet) ...[
              const SizedBox(height: 6),
              Text(strings.t('meet_and_greet_requested'), style: BLTextStyles.bodyMedium.copyWith(color: BLColors.gold)),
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
      'on_the_way':         ('arrived',    strings.t('mark_arrived')),
      'arrived':            ('in_progress',strings.t('start_trip')),
      'in_progress':        ('completed',  strings.t('complete_trip')),
    };

    final action = next[r.status];
    if (action == null) {
      return Center(child: Text(strings.t('no_action_available'), style: BLTextStyles.bodyMedium));
    }

    return BLButton(
      label: action.$2,
      loading: _updatingStatus,
      onTap: _updatingStatus ? null : () => _advanceStatus(action.$1),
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
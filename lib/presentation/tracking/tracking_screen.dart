import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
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
  static const Color background = Color(0xFF0C0C0C);       // Noir profond
  static const Color cardBackground = Color(0xFF161616);   // Noir carte légèrement surélevé
  static const Color cardBorder = Color(0xFF222222);       // Bordure carte subtile
  static const Color goldAccent = Color(0xFFD4AF37);       // Or métallisé
  static const Color goldSubtle = Color(0xFFC5A059);       // Or textuel/icônes
  static const Color textPrimary = Color(0xFFEEEEEE);      // Blanc cassé
  static const Color textSecondary = Color(0xFF8E8E93);    // Gris secondaire
  static const Color dividerColor = Color(0xFF222222);     // Séparateurs fins
  static const Color logoutRed = Color(0xFFE53935);        // Rouge d'action
}

class TrackingScreen extends ConsumerStatefulWidget {
  final String reservationId;
  const TrackingScreen({super.key, required this.reservationId});

  @override
  ConsumerState<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends ConsumerState<TrackingScreen> {
  GoogleMapController? _mapController;
  io.Socket? _socket;
  LatLng? _driverPosition;
  String? _liveStatus;
  final _storage = const FlutterSecureStorage();

  @override
  void initState() {
    super.initState();
    _connectSocket();
  }

  Future<void> _connectSocket() async {
    final token = await _storage.read(key: AppConstants.kAccessToken);
    final baseUrl = dotenv.env['API_BASE_URL']?.replaceAll('/api/v1', '') ?? 'http://localhost:3000';

    _socket = io.io(
      '$baseUrl/tracking',
      io.OptionBuilder()
          .setTransports(['websocket'])
          .setAuth({'token': token})
          .build(),
    );

    _socket!.onConnect((_) {
      _socket!.emit('reservation:join', {'reservationId': widget.reservationId});
    });

    _socket!.on('location:update', (data) {
      final loc = DriverLocation.fromJson(Map<String, dynamic>.from(data as Map));
      if (!mounted) return;
      setState(() => _driverPosition = LatLng(loc.lat, loc.lng));
      _mapController?.animateCamera(CameraUpdate.newLatLng(_driverPosition!));
    });

    _socket!.on('status:update', (data) {
      final map = Map<String, dynamic>.from(data as Map);
      if (!mounted) return;
      setState(() => _liveStatus = map['status'] as String);
      ref.invalidate(reservationDetailProvider(widget.reservationId));
    });

    _socket!.connect();
  }

  @override
  void dispose() {
    _socket?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reservationAsync = ref.watch(reservationDetailProvider(widget.reservationId));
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
              const Icon(Icons.error_outline_rounded, color: AppGoldTheme.goldAccent, size: 40),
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

  Widget _buildContent(Reservation reservation, AppStrings strings) {
    final pickup = LatLng(reservation.pickupLat, reservation.pickupLng);
    final effectiveStatus = _liveStatus ?? reservation.status;
    final hasChauffeur = reservation.chauffeurId != null || reservation.chauffeurName != null;

    return Stack(
      children: [
        // Carte Google Maps en arrière-plan
        GoogleMap(
          initialCameraPosition: CameraPosition(
            target: pickup,
            zoom: AppConstants.kDefaultMapZoom,
          ),
          onMapCreated: (c) {
            _mapController = c;
            c.setMapStyle(AppConstants.kMapStyleDark);
          },
          markers: {
            Marker(
              markerId: const MarkerId('pickup'),
              position: pickup,
              icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueYellow),
            ),
            if (reservation.destinationLat != null && reservation.destinationLng != null)
              Marker(
                markerId: const MarkerId('destination'),
                position: LatLng(reservation.destinationLat!, reservation.destinationLng!),
              ),
            if (_driverPosition != null)
              Marker(
                markerId: const MarkerId('driver'),
                position: _driverPosition!,
                icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
              ),
          },
          myLocationButtonEnabled: false,
          zoomControlsEnabled: false,
        ),

        // Barre d'actions supérieure en verre dépoli
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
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
          ),
        ),

        // Panneau inférieur coulissant
        DraggableScrollableSheet(
          initialChildSize: 0.42,
          minChildSize: 0.28,
          maxChildSize: 0.75,
          builder: (context, scrollController) {
            return Container(
              decoration: BoxDecoration(
                color: AppGoldTheme.cardBackground,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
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
                            (reservation.category?.displayName ?? '').toUpperCase(),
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
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppGoldTheme.goldAccent.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppGoldTheme.goldAccent.withOpacity(0.4),
                            width: 0.8,
                          ),
                        ),
                        child: const Text(
                          'SUIVI EN DIRECT',
                          style: TextStyle(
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
                  _StatusTimeline(currentStatus: effectiveStatus, strings: strings),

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
    final currentIndex = _steps.indexWhere((s) => s.$1.toLowerCase() == currentStatus.toLowerCase());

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
                            : (i <= currentIndex ? AppGoldTheme.goldAccent : AppGoldTheme.dividerColor),
                      ),
                    ),
                    Container(
                      width: isCurrent ? 14 : 10,
                      height: isCurrent ? 14 : 10,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isReached ? AppGoldTheme.goldAccent : AppGoldTheme.cardBackground,
                        border: Border.all(
                          color: isReached ? AppGoldTheme.goldSubtle : AppGoldTheme.cardBorder,
                          width: isCurrent ? 2 : 1,
                        ),
                        boxShadow: isCurrent
                            ? [
                                BoxShadow(
                                  color: AppGoldTheme.goldAccent.withOpacity(0.5),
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
                            : (i < currentIndex ? AppGoldTheme.goldAccent : AppGoldTheme.dividerColor),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  _steps[i].$2.toUpperCase(),
                  style: TextStyle(
                    color: isReached ? AppGoldTheme.goldSubtle : AppGoldTheme.textSecondary,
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
              border: Border.all(color: AppGoldTheme.goldSubtle.withOpacity(0.4), width: 1),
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
          if (reservation.chauffeurPhone != null && reservation.chauffeurPhone!.isNotEmpty)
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
    final vehicleTitle = '${reservation.vehicleMake ?? ''} ${reservation.vehicleModel ?? ''}'.trim();
    final vehicleDetails = [
      if (reservation.vehicleColor != null && reservation.vehicleColor!.isNotEmpty) reservation.vehicleColor,
      if (reservation.vehiclePlateNumber != null && reservation.vehiclePlateNumber!.isNotEmpty) reservation.vehiclePlateNumber,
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
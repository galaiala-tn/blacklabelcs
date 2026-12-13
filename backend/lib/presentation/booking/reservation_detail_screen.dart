import 'dart:math';

import 'package:blacklabelcs/async_value_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_stripe/flutter_stripe.dart' as stripe;
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/i18n/app_strings.dart';
import '../../data/models/models.dart';
import '../../providers/providers.dart';

// --- PALETTE DE COULEURS BLACK & GOLD LUXE AMÉLIORÉE ---
class AppGoldTheme {
  static const Color background = Color(
    0xFF090909,
  ); // Noir pur légèrement adouci
  static const Color cardBackground = Color(
    0xFF141414,
  ); // Noir carte très profond
  static const Color cardBorder = Color(0xFF242424); // Bordure carte subtile

  // Couleurs de statut
  static const Color success = Color(0xFF4EAF51);
  static const Color warning = Color(0xFFFFB74D);
  static const Color error = Color(0xFFE53935);
  static const Color routeEnd = Color(0xFFB0B0B0);

  // Couleurs & Gradients Gold
  static const Color goldAccent = Color(0xFFD4AF37); // Or principal
  static const Color goldSubtle = Color(0xFFC5A059); // Or secondaire
  static const Color textPrimary = Color(0xFFF5F5F5); // Blanc luxe
  static const Color textSecondary = Color(0xFF8E8E93); // Gris neutre
  static const Color dividerColor = Color(0xFF1F1F1F); // Séparateurs ultrafins

  // Gradient Or Métallique pour les CTA & Highlighting
  static const LinearGradient goldGradient = LinearGradient(
    colors: [Color(0xFFE6C687), Color(0xFFC5A059), Color(0xFF9E7D3B)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

class ReservationDetailScreen extends ConsumerWidget {
  final String id;
  const ReservationDetailScreen({super.key, required this.id});

  Future<void> _makePhoneCall(String phoneNumber) async {
    final Uri launchUri = Uri(scheme: 'tel', path: phoneNumber);
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reservationAsync = ref.watch(reservationDetailProvider(id));
    final strings = ref.watch(stringsProvider);

    return Scaffold(
      backgroundColor: AppGoldTheme.background,
      appBar: _buildAppBar(context, strings),
      body: reservationAsync.when(
        data: (r) {
          final hasChauffeur = r.chauffeurName != null || r.chauffeurId != null;
          final hasDestination =
              r.destinationAddress != null && r.destinationAddress!.isNotEmpty;
          final hasVehicleInfo = r.category != null || r.vehicleMake != null;

          final subtotal = r.subtotal;
          final totalPrice = r.totalPrice;
          final taxAmount = (totalPrice - subtotal)
              .clamp(0, double.infinity)
              .toDouble();
          final showTaxBreakdown = taxAmount > 0.01;
          final taxPercent = showTaxBreakdown
              ? ((r.taxMultiplierApplied - 1) * 100)
              : 0.0;

          final modelName = (r.vehicleMake != null && r.vehicleModel != null)
              ? '${r.vehicleMake} ${r.vehicleModel}'
              : (r.category?.displayName ?? 'Véhicule à assigner');

          final estimatedArrivalAt = r.durationMinutes != null
              ? r.scheduledAt.add(Duration(minutes: r.durationMinutes!))
              : null;

          final calculatedDistanceKm =
              r.distanceKm ??
              (hasDestination &&
                      r.destinationLat != null &&
                      r.destinationLng != null
                  ? _haversineDistanceKm(
                      r.pickupLat,
                      r.pickupLng,
                      r.destinationLat!,
                      r.destinationLng!,
                    )
                  : null);

          final chauffeurEtaLabel = _buildChauffeurEtaLabel(
            r.scheduledAt,
            r.status,
            r.isUpcoming,
          );

          final optionParts = <String>[
            if (r.meetAndGreet) 'Meet & Greet',
            if (r.childSeat) 'Siège enfant',
          ];

          final tripType = r.type == 'hourly_chauffeur'
              ? 'Mise à dispo'
              : 'Aller Simple';

          final ratingAsync = r.chauffeurId != null
              ? ref.watch(chauffeurRatingSummaryProvider(r.chauffeurId!))
              : null;

          return SafeArea(
            child: RefreshIndicator(
              color: AppGoldTheme.goldAccent,
              backgroundColor: AppGoldTheme.cardBackground,
              onRefresh: () =>
                  ref.refresh(reservationDetailProvider(id).future),
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 12,
                ),
                physics: const BouncingScrollPhysics(),
                children: [
                  _buildHeader(r.referenceCode, r.status, r.createdAt, strings),
                  const SizedBox(height: 14),
                  if (hasVehicleInfo) ...[
                    _buildVehicleCard(
                      imageUrl: r.vehiclePhotoUrl ?? r.category?.imageUrl,
                      classLabel:
                          r.category?.displayName ?? 'Catégorie Standard',
                      modelName: modelName,
                      passengers: r.category?.passengerCapacity,
                      luggage: r.category?.luggageCapacity,
                      plateNumber: r.vehiclePlateNumber,
                      color: r.vehicleColor,
                    ),
                    const SizedBox(height: 14),
                  ],
                  _buildItineraryCard(
                    pickupAddress: r.pickupAddress,
                    destinationAddress: r.destinationAddress,
                    scheduledAt: r.scheduledAt,
                    estimatedArrivalAt: estimatedArrivalAt,
                    showEstimatedArrival: _showsEstimatedArrival(r.status),
                    distanceKm: calculatedDistanceKm,
                    bookedHours: r.bookedHours,
                    tripType: tripType,
                    flightNumber: r.flightNumber ?? r.trainNumber,
                    optionLabel: optionParts.isEmpty
                        ? 'Aucune'
                        : optionParts.join(' • '),
                    stops: r.stops,
                    strings: strings,
                  ),
                  const SizedBox(height: 14),
                  if (hasChauffeur)
                    _buildChauffeurCard(
                      context: context,
                      chauffeurName:
                          r.chauffeurName ??
                          'Chauffeur en cours d\'assignation',
                      chauffeurPhone: r.chauffeurPhone,
                      avatarUrl: r.chauffeurAvatarUrl,
                      chauffeurRating: ratingAsync?.valueOrNull?.ratingAvg,
                      chauffeurTotalReviews:
                          ratingAsync?.valueOrNull?.totalReviews,
                      driverNote: r.notesForChauffeur,
                      hasMeetAndGreet: r.meetAndGreet,
                      chauffeurEtaLabel: chauffeurEtaLabel,
                      reservationId: r.id,
                      showChat: !r.isCompleted,
                    ),
                  if (hasChauffeur) const SizedBox(height: 14),
                  _buildPricingCard(
                    basePrice: r.basePrice,
                    stopsPrice: r.stopsPrice,
                    optionsPrice: r.optionsPrice,
                    discountAmount: r.discountAmount,
                    taxPercent: taxPercent,
                    taxAmount: taxAmount,
                    totalPrice: totalPrice,
                    showTaxBreakdown: showTaxBreakdown,
                  ),
                  if (r.isCompleted) ...[
                    const SizedBox(height: 16),
                    _TipSection(reservationId: r.id),
                  ],
                  if (r.isCompleted && hasChauffeur) ...[
                    const SizedBox(height: 10),
                    _RatingSection(reservationId: r.id),
                  ],
                  const SizedBox(height: 20),
                ],
              ),
            ),
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(
            color: AppGoldTheme.goldAccent,
            strokeWidth: 2.0,
          ),
        ),
        error: (e, _) => _buildErrorState(strings, ref),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context, AppStrings strings) {
    return AppBar(
      backgroundColor: AppGoldTheme.background,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      leading: IconButton(
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(
          Icons.arrow_back_ios_new_rounded,
          size: 18,
          color: AppGoldTheme.textPrimary,
        ),
      ),
      title: Text(
        strings.t('trip_details').toUpperCase(),
        style: const TextStyle(
          color: AppGoldTheme.textPrimary,
          letterSpacing: 2.5,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
      ),
    );
  }

  Widget _buildErrorState(AppStrings strings, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.all(32.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AppGoldTheme.goldAccent,
            size: 48,
          ),
          const SizedBox(height: 16),
          Text(
            strings.t('could_not_load_trip_details'),
            style: const TextStyle(
              color: AppGoldTheme.textSecondary,
              fontSize: 14,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppGoldTheme.cardBackground,
              foregroundColor: AppGoldTheme.goldAccent,
              side: const BorderSide(color: AppGoldTheme.goldAccent, width: 1),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
            ),
            onPressed: () => ref.refresh(reservationDetailProvider(id)),
            child: Text(
              strings.t('retry').toUpperCase(),
              style: const TextStyle(
                fontSize: 11,
                letterSpacing: 1.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(
    String referenceCode,
    String status,
    DateTime? createdAt,
    AppStrings strings,
  ) {
    final statusColor = _getStatusColor(status);
    final statusText = _getStatusText(status, strings);
    final displayRef = referenceCode.startsWith('#')
        ? referenceCode
        : '#$referenceCode';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardBoxDecoration(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppGoldTheme.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppGoldTheme.cardBorder, width: 1),
            ),
            child: const Icon(
              Icons.confirmation_number_outlined,
              color: AppGoldTheme.goldAccent,
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.t('booking').toUpperCase(),
                  style: const TextStyle(
                    color: AppGoldTheme.goldSubtle,
                    fontSize: 10,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  displayRef,
                  style: const TextStyle(
                    color: AppGoldTheme.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
                if (createdAt != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Réservée le ${_formatDateTime(createdAt)}',
                    style: const TextStyle(
                      color: AppGoldTheme.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ],
              ],
            ),
          ),
          _StatusPill(color: statusColor, label: statusText),
        ],
      ),
    );
  }

  Widget _buildVehicleCard({
    String? imageUrl,
    required String classLabel,
    required String modelName,
    int? passengers,
    int? luggage,
    String? plateNumber,
    String? color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardBoxDecoration(),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Container(
              height: 80,
              alignment: Alignment.center,
              child: (imageUrl != null && imageUrl.isNotEmpty)
                  ? Image.network(
                      imageUrl,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.directions_car_outlined,
                        color: AppGoldTheme.textSecondary,
                        size: 38,
                      ),
                    )
                  : const Icon(
                      Icons.directions_car_outlined,
                      color: AppGoldTheme.textSecondary,
                      size: 38,
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShaderMask(
                  shaderCallback: (bounds) =>
                      AppGoldTheme.goldGradient.createShader(bounds),
                  child: Text(
                    classLabel.toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  modelName,
                  style: const TextStyle(
                    color: AppGoldTheme.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    if (passengers != null)
                      _VehicleSpecInline(
                        icon: Icons.person_outline_rounded,
                        label: '$passengers',
                      ),
                    if (luggage != null)
                      _VehicleSpecInline(
                        icon: Icons.work_outline_rounded,
                        label: '$luggage',
                      ),
                    if (color != null && color.isNotEmpty)
                      _VehicleSpecInline(
                        icon: Icons.palette_outlined,
                        label: color,
                      ),
                    if (plateNumber != null && plateNumber.isNotEmpty)
                      _VehicleSpecInline(
                        icon: Icons.pin_outlined,
                        label: plateNumber,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItineraryCard({
    required String pickupAddress,
    String? destinationAddress,
    required DateTime scheduledAt,
    DateTime? estimatedArrivalAt,
    bool showEstimatedArrival = false,
    double? distanceKm,
    int? bookedHours,
    required String tripType,
    String? flightNumber,
    required String optionLabel,
    List<ReservationStop> stops = const [],
    required AppStrings strings,
  }) {
    final hasDestination =
        destinationAddress != null && destinationAddress.isNotEmpty;

    return Container(
      decoration: _cardBoxDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  strings.t('itinerary_details').toUpperCase(),
                  style: const TextStyle(
                    color: AppGoldTheme.goldSubtle,
                    fontSize: 10,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppGoldTheme.background,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppGoldTheme.cardBorder),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.access_time_rounded,
                        size: 12,
                        color: AppGoldTheme.goldAccent,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${_formatDateOnly(scheduledAt)} à ${_formatTimeOnly(scheduledAt)}',
                        style: const TextStyle(
                          color: AppGoldTheme.textPrimary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Indicateurs du trajet
                Column(
                  children: [
                    const SizedBox(height: 4),
                    const Icon(
                      Icons.radio_button_checked,
                      size: 14,
                      color: AppGoldTheme.goldAccent,
                    ),
                    Container(
                      width: 1,
                      height: 42,
                      color: AppGoldTheme.dividerColor,
                    ),
                    Icon(
                      Icons.location_on,
                      size: 14,
                      color: hasDestination
                          ? AppGoldTheme.routeEnd
                          : AppGoldTheme.textSecondary,
                    ),
                  ],
                ),

                const SizedBox(width: 12),

                // Informations départ / arrivée
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'DÉPART',
                        style: TextStyle(
                          color: AppGoldTheme.textSecondary,
                          fontSize: 9,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 2),

                      Text(
                        pickupAddress,
                        style: const TextStyle(
                          color: AppGoldTheme.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),

                      const SizedBox(height: 18),

                      // ARRIVÉE + HEURE D'ARRIVÉE PRÉVUE
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'ARRIVÉE',
                                  style: TextStyle(
                                    color: AppGoldTheme.textSecondary,
                                    fontSize: 9,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                                const SizedBox(height: 2),

                                Text(
                                  hasDestination
                                      ? destinationAddress
                                      : strings.t('hourly_service'),
                                  style: TextStyle(
                                    color: hasDestination
                                        ? AppGoldTheme.textPrimary
                                        : AppGoldTheme.textSecondary,
                                    fontSize: 13,
                                    fontWeight: hasDestination
                                        ? FontWeight.w500
                                        : FontWeight.w400,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Heure devant l'adresse de destination
                          if (showEstimatedArrival) ...[
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                const Text(
                                  'ARRIVÉE PRÉVUE',
                                  style: TextStyle(
                                    color: AppGoldTheme.goldSubtle,
                                    fontSize: 8,
                                    letterSpacing: 0.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  estimatedArrivalAt != null
                                      ? _formatTimeOnly(estimatedArrivalAt)
                                      : '--:--',
                                  style: const TextStyle(
                                    color: AppGoldTheme.textPrimary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (stops.isNotEmpty) ...[
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'ARRÊTS INTERMÉDIAIRES',
                    style: TextStyle(
                      color: AppGoldTheme.textSecondary,
                      fontSize: 9,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 6),
                  ...stops.map(
                    (s) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.fiber_manual_record,
                            size: 6,
                            color: AppGoldTheme.goldAccent,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              s.address,
                              style: const TextStyle(
                                color: AppGoldTheme.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          const Divider(height: 1, color: AppGoldTheme.dividerColor),
          IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: _TripStat(
                    icon: Icons.swap_horiz_rounded,
                    label: 'TYPE',
                    value: tripType,
                  ),
                ),
                _verticalDivider(),
                Expanded(
                  child: _TripStat(
                    icon: Icons.alt_route_rounded,
                    label: 'DISTANCE',
                    value: distanceKm != null
                        ? '${distanceKm.toStringAsFixed(0)} km'
                        : '--',
                  ),
                ),
                _verticalDivider(),
                Expanded(
                  child: _TripStat(
                    icon: Icons.flight_land_rounded,
                    label: 'VOL/TRAIN',
                    value: flightNumber ?? '--',
                  ),
                ),
                _verticalDivider(),
                Expanded(
                  child: _TripStat(
                    icon: Icons.layers_outlined,
                    label: 'OPTION',
                    value: optionLabel,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChauffeurCard({
    required BuildContext context,
    required String chauffeurName,
    String? chauffeurPhone,
    String? avatarUrl,
    double? chauffeurRating,
    int? chauffeurTotalReviews,
    String? driverNote,
    bool? hasMeetAndGreet,
    String? chauffeurEtaLabel,
    String? reservationId,
    bool showChat = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardBoxDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'CHAUFFEUR & INSTRUCTIONS',
                style: TextStyle(
                  color: AppGoldTheme.goldSubtle,
                  fontSize: 10,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
              // if (chauffeurEtaLabel != null)
              //   Container(
              //     padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              //     decoration: BoxDecoration(
              //       color: AppGoldTheme.goldAccent.withOpacity(0.12),
              //       borderRadius: BorderRadius.circular(6),
              //       border: Border.all(color: AppGoldTheme.goldAccent.withOpacity(0.3), width: 0.8),
              //     ),
              //     child: Text(
              //       chauffeurEtaLabel.toUpperCase(),
              //       style: const TextStyle(color: AppGoldTheme.goldAccent, fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 0.5),
              //     ),
              //   ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _ChauffeurAvatar(avatarUrl: avatarUrl, radius: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      chauffeurName,
                      style: const TextStyle(
                        color: AppGoldTheme.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (chauffeurRating != null) ...[
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            size: 14,
                            color: AppGoldTheme.goldAccent,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            chauffeurRating.toStringAsFixed(1),
                            style: const TextStyle(
                              color: AppGoldTheme.textPrimary,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (chauffeurTotalReviews != null &&
                              chauffeurTotalReviews > 0) ...[
                            const SizedBox(width: 3),
                            Text(
                              '($chauffeurTotalReviews)',
                              style: const TextStyle(
                                color: AppGoldTheme.textSecondary,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (showChat && reservationId != null) ...[
                IconButton(
                  style: IconButton.styleFrom(
                    backgroundColor: AppGoldTheme.background,
                    side: const BorderSide(
                      color: AppGoldTheme.goldAccent,
                      width: 0.8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () => context.push('/chat/$reservationId'),
                  icon: const Icon(
                    Icons.chat_bubble_outline_rounded,
                    size: 16,
                    color: AppGoldTheme.goldAccent,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              if (chauffeurPhone != null)
                IconButton(
                  style: IconButton.styleFrom(
                    backgroundColor: AppGoldTheme.background,
                    side: const BorderSide(
                      color: AppGoldTheme.goldAccent,
                      width: 0.8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () => _makePhoneCall(chauffeurPhone),
                  icon: const Icon(
                    Icons.phone_outlined,
                    size: 16,
                    color: AppGoldTheme.goldAccent,
                  ),
                ),
            ],
          ),
          if ((driverNote != null && driverNote.isNotEmpty) ||
              hasMeetAndGreet == true) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(height: 1, color: AppGoldTheme.dividerColor),
            ),
            Row(
              children: [
                if (driverNote != null && driverNote.isNotEmpty)
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'NOTE',
                          style: TextStyle(
                            color: AppGoldTheme.textSecondary,
                            fontSize: 9,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          driverNote,
                          style: const TextStyle(
                            color: AppGoldTheme.textSecondary,
                            fontSize: 12,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                if (hasMeetAndGreet == true) ...[
                  if (driverNote != null && driverNote.isNotEmpty)
                    const SizedBox(width: 12),
                  // Container(
                  //   padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  //   decoration: BoxDecoration(
                  //     color: AppGoldTheme.goldAccent.withOpacity(0.08),
                  //     borderRadius: BorderRadius.circular(6),
                  //   ),
                  //   // child: const Row(
                  //   //   children: [
                  //   //     Icon(Icons.person_pin_circle_outlined, size: 14, color: AppGoldTheme.goldAccent),
                  //   //     SizedBox(width: 4),
                  //   //     Text('Meet & Greet Active', style: TextStyle(color: AppGoldTheme.goldAccent, fontSize: 10, fontWeight: FontWeight.bold)),
                  //   //   ],
                  //   // ),
                  // ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPricingCard({
    required double basePrice,
    required double stopsPrice,
    required double optionsPrice,
    required double discountAmount,
    required double taxPercent,
    required double taxAmount,
    required double totalPrice,
    required bool showTaxBreakdown,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardBoxDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'RÉCAPITULATIF & PAIEMENT',
            style: TextStyle(
              color: AppGoldTheme.goldSubtle,
              fontSize: 10,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          _PriceLine('Prix de base', basePrice),
          if (optionsPrice > 0) _PriceLine('Options incluses', optionsPrice),
          if (stopsPrice > 0) _PriceLine('Arrêts supplémentaires', stopsPrice),
          if (discountAmount > 0)
            _PriceLine('Réduction', -discountAmount, muted: true),
          if (showTaxBreakdown)
            _PriceLine('TVA (${taxPercent.toStringAsFixed(0)}%)', taxAmount),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, color: AppGoldTheme.dividerColor),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'TOTAL',
                style: TextStyle(
                  color: AppGoldTheme.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              ShaderMask(
                shaderCallback: (bounds) =>
                    AppGoldTheme.goldGradient.createShader(bounds),
                child: Text(
                  '${totalPrice.toStringAsFixed(0)} €',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  BoxDecoration _cardBoxDecoration() {
    return BoxDecoration(
      color: AppGoldTheme.cardBackground,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppGoldTheme.cardBorder, width: 1),
    );
  }

  Widget _verticalDivider() {
    return Container(width: 1, height: 32, color: AppGoldTheme.dividerColor);
  }

  bool _showsEstimatedArrival(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed':
      case 'chauffeur_assigned':
      case 'on_the_way':
        return true;
      default:
        return false;
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed':
      case 'confirmée':
      case 'chauffeur_assigned':
      case 'on_the_way':
      case 'arrived':
      case 'in_progress':
        return AppGoldTheme.goldAccent;
      case 'completed':
      case 'terminée':
        return AppGoldTheme.success;
      case 'pending':
      case 'en attente':
        return AppGoldTheme.warning;
      case 'cancelled':
      case 'annulée':
        return AppGoldTheme.error;
      default:
        return AppGoldTheme.goldAccent;
    }
  }

  String _getStatusText(String status, AppStrings strings) {
    switch (status.toLowerCase()) {
      case 'confirmed':
        return strings.t('status_confirmed');
      case 'chauffeur_assigned':
        return 'Chauffeur assigné';
      case 'on_the_way':
        return 'En route';
      case 'arrived':
        return 'Arrivé';
      case 'in_progress':
        return 'En cours';
      case 'pending':
        return strings.t('status_pending');
      case 'cancelled':
        return strings.t('status_cancelled');
      case 'completed':
        return strings.t('status_completed');
      default:
        return status;
    }
  }

  String _formatDateOnly(DateTime dt) {
    const months = [
      'Jan',
      'Fév',
      'Mar',
      'Avr',
      'Mai',
      'Juin',
      'Juil',
      'Août',
      'Sep',
      'Oct',
      'Nov',
      'Déc',
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }

  String _formatTimeOnly(DateTime dt) {
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  String _formatDateTime(DateTime dt) =>
      '${_formatDateOnly(dt)} • ${_formatTimeOnly(dt)}';

  double _haversineDistanceKm(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const earthRadiusKm = 6371.0;
    final dLat = _degToRad(lat2 - lat1);
    final dLng = _degToRad(lng2 - lng1);
    final a =
        sin(dLat / 2) * sin(dLat / 2) +
        cos(_degToRad(lat1)) *
            cos(_degToRad(lat2)) *
            sin(dLng / 2) *
            sin(dLng / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadiusKm * c;
  }

  double _degToRad(double deg) => deg * (pi / 180);

  String? _buildChauffeurEtaLabel(
    DateTime scheduledAt,
    String status,
    bool isUpcoming,
  ) {
    if (!isUpcoming) return null;
    final diff = scheduledAt.difference(DateTime.now());
    if (diff.inMinutes > 0) {
      if (diff.inMinutes < 60) return 'Dans ${diff.inMinutes} min';
      final hours = diff.inHours;
      final minutes = diff.inMinutes % 60;
      return minutes > 0 ? 'Dans ${hours}h${minutes}min' : 'Dans ${hours}h';
    }
    return 'En route';
  }
}

class _StatusPill extends StatelessWidget {
  final Color color;
  final String label;
  const _StatusPill({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3), width: 0.8),
      ),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _VehicleSpecInline extends StatelessWidget {
  final IconData icon;
  final String label;
  const _VehicleSpecInline({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: AppGoldTheme.goldSubtle),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            color: AppGoldTheme.textSecondary,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}

class _TripStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _TripStat({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 14, color: AppGoldTheme.goldAccent),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: AppGoldTheme.textSecondary,
              fontSize: 8,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppGoldTheme.textPrimary,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChauffeurAvatar extends StatelessWidget {
  final String? avatarUrl;
  final double radius;
  const _ChauffeurAvatar({required this.avatarUrl, required this.radius});

  @override
  Widget build(BuildContext context) {
    final showImage = avatarUrl != null && avatarUrl!.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: AppGoldTheme.goldAccent.withOpacity(0.5),
          width: 1,
        ),
      ),
      child: CircleAvatar(
        radius: radius,
        backgroundColor: AppGoldTheme.background,
        child: showImage
            ? ClipOval(
                child: Image.network(
                  avatarUrl!,
                  width: radius * 2,
                  height: radius * 2,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Icon(
                    Icons.person_rounded,
                    size: radius * 1.1,
                    color: AppGoldTheme.goldAccent,
                  ),
                ),
              )
            : Icon(
                Icons.person_rounded,
                size: radius * 1.1,
                color: AppGoldTheme.goldAccent,
              ),
      ),
    );
  }
}

class _PriceLine extends StatelessWidget {
  final String label;
  final double value;
  final bool muted;

  const _PriceLine(this.label, this.value, {this.muted = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: muted
                  ? AppGoldTheme.textSecondary.withOpacity(0.7)
                  : AppGoldTheme.textSecondary,
              fontSize: 12,
            ),
          ),
          Text(
            '${value.toStringAsFixed(0)} €',
            style: TextStyle(
              color: muted
                  ? AppGoldTheme.textSecondary
                  : AppGoldTheme.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _TipSection extends ConsumerWidget {
  final String reservationId;
  const _TipSection({required this.reservationId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tipAsync = ref.watch(tipForReservationProvider(reservationId));

    return tipAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (tip) {
        final alreadyTipped = tip != null && tip.status == 'paid';

        if (alreadyTipped) {
          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppGoldTheme.cardBackground,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppGoldTheme.cardBorder, width: 1),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.star_rounded,
                  size: 20,
                  color: AppGoldTheme.goldAccent,
                ),
                const SizedBox(width: 10),
                Text(
                  'Pourboire de ${tip.amount.toStringAsFixed(0)} €',
                  style: const TextStyle(
                    color: AppGoldTheme.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppGoldTheme.success.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'ENVOYÉ',
                    style: TextStyle(
                      color: AppGoldTheme.success,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return Container(
          width: double.infinity,
          height: 48,
          decoration: BoxDecoration(
            gradient: AppGoldTheme.goldGradient,
            borderRadius: BorderRadius.circular(12),
          ),
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => _showTipSheet(context, ref, reservationId),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.favorite_rounded,
                  size: 16,
                  color: AppGoldTheme.background,
                ),
                SizedBox(width: 8),
                Text(
                  'AJOUTER UN POURBOIRE',
                  style: TextStyle(
                    color: AppGoldTheme.background,
                    fontSize: 11,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showTipSheet(
    BuildContext context,
    WidgetRef ref,
    String reservationId,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppGoldTheme.background,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _TipBottomSheet(reservationId: reservationId),
    );
  }
}

class _RatingSection extends ConsumerWidget {
  final String reservationId;
  const _RatingSection({required this.reservationId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviewAsync = ref.watch(reviewForReservationProvider(reservationId));

    return reviewAsync.when(
      loading: () => _buildRateButton(context),
      error: (_, __) => _buildRateButton(context),
      data: (review) {
        if (review != null) {
          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppGoldTheme.cardBackground,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppGoldTheme.cardBorder, width: 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'VOTRE NOTE',
                      style: TextStyle(
                        color: AppGoldTheme.textSecondary,
                        fontSize: 9,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: List.generate(
                        5,
                        (i) => Icon(
                          i < review.rating
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          size: 15,
                          color: AppGoldTheme.goldAccent,
                        ),
                      ),
                    ),
                  ],
                ),
                if (review.comment != null && review.comment!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    review.comment!,
                    style: const TextStyle(
                      color: AppGoldTheme.textPrimary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          );
        }

        return _buildRateButton(context);
      },
    );
  }

  Widget _buildRateButton(BuildContext context) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppGoldTheme.goldAccent,
        side: const BorderSide(color: AppGoldTheme.goldAccent, width: 1),
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      onPressed: () => context.push('/reservation/$reservationId/rate'),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.star_outline_rounded,
            size: 16,
            color: AppGoldTheme.goldAccent,
          ),
          SizedBox(width: 8),
          Text(
            'NOTER LE CHAUFFEUR',
            style: TextStyle(
              fontSize: 11,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w700,
              color: AppGoldTheme.goldAccent,
            ),
          ),
        ],
      ),
    );
  }
}

class _TipBottomSheet extends ConsumerStatefulWidget {
  final String reservationId;
  const _TipBottomSheet({required this.reservationId});

  @override
  ConsumerState<_TipBottomSheet> createState() => _TipBottomSheetState();
}

class _TipBottomSheetState extends ConsumerState<_TipBottomSheet> {
  static const _quickAmounts = [5.0, 10.0, 20.0];

  double? _selectedAmount;
  final _customController = TextEditingController();
  bool _submitting = false;
  String? _error;

  double? get _amount {
    if (_selectedAmount != null) return _selectedAmount;
    final parsed = double.tryParse(
      _customController.text.trim().replaceAll(',', '.'),
    );
    return (parsed != null && parsed > 0) ? parsed : null;
  }

  Future<void> _submit() async {
    final amount = _amount;
    if (amount == null) {
      setState(() => _error = 'Montant invalide');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final clientSecret = await ref
          .read(tipProvider.notifier)
          .startTip(widget.reservationId, amount);

      await stripe.Stripe.instance.initPaymentSheet(
        paymentSheetParameters: stripe.SetupPaymentSheetParameters(
          paymentIntentClientSecret: clientSecret,
          merchantDisplayName: 'BlackLabel',
        ),
      );
      await stripe.Stripe.instance.presentPaymentSheet();

      await ref.read(tipProvider.notifier).confirmed(widget.reservationId);

      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Merci pour votre pourboire de ${amount.toStringAsFixed(0)} € !',
          ),
        ),
      );
    } on stripe.StripeException catch (e) {
      if (e.error.code == stripe.FailureCode.Canceled) {
        setState(() => _submitting = false);
        return;
      }
      setState(() {
        _error = e.error.localizedMessage ?? 'Paiement échoué';
        _submitting = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Erreur lors du traitement. Réessayez.';
        _submitting = false;
      });
    }
  }

  @override
  void dispose() {
    _customController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ajouter un pourboire',
            style: TextStyle(
              color: AppGoldTheme.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'L\'intégralité du montant sera reversée au chauffeur.',
            style: TextStyle(color: AppGoldTheme.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 20),
          Row(
            children: _quickAmounts.map((amount) {
              final selected = _selectedAmount == amount;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() {
                      _selectedAmount = amount;
                      _customController.clear();
                      _error = null;
                    }),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: selected
                            ? AppGoldTheme.goldAccent
                            : AppGoldTheme.cardBackground,
                        border: Border.all(
                          color: selected
                              ? AppGoldTheme.goldSubtle
                              : AppGoldTheme.cardBorder,
                        ),
                      ),
                      child: Text(
                        '${amount.toStringAsFixed(0)} €',
                        style: TextStyle(
                          color: selected
                              ? AppGoldTheme.background
                              : AppGoldTheme.textPrimary,
                          fontWeight: selected
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: AppGoldTheme.cardBackground,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppGoldTheme.cardBorder),
            ),
            child: TextField(
              controller: _customController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) => setState(() {
                _selectedAmount = null;
                _error = null;
              }),
              style: const TextStyle(color: AppGoldTheme.textPrimary),
              decoration: const InputDecoration(
                hintText: 'Autre montant (€)',
                hintStyle: TextStyle(color: AppGoldTheme.textSecondary),
                prefixIcon: Icon(
                  Icons.euro_rounded,
                  size: 16,
                  color: AppGoldTheme.goldAccent,
                ),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              style: const TextStyle(color: AppGoldTheme.error, fontSize: 12),
            ),
          ],
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppGoldTheme.goldAccent,
                foregroundColor: AppGoldTheme.background,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.0,
                        color: AppGoldTheme.background,
                      ),
                    )
                  : const Text(
                      'CONFIRMER LE POURBOIRE',
                      style: TextStyle(
                        fontSize: 11,
                        letterSpacing: 1.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

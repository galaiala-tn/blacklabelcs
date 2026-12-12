import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/i18n/app_strings.dart';
import '../../data/models/models.dart';
import '../../providers/providers.dart';

// --- PALETTE DE COULEURS BLACK & GOLD LUXE ---
class AppGoldTheme {
  static const Color background = Color(0xFF0C0C0C);       // Noir profond
  static const Color cardBackground = Color(0xFF141414);   // Noir carte
  static const Color cardBorder = Color(0xFF262626);       // Bordure carte subtile
  static const Color goldAccent = Color(0xFFD4AF37);       // Or métallisé principal
  static const Color goldSubtle = Color(0xFFC5A059);       // Or textuel/détails
  static const Color textPrimary = Color(0xFFF5F5F5);      // Blanc cassé
  static const Color textSecondary = Color(0xFF9E9E9E);    // Gris secondaire
  static const Color dividerColor = Color(0xFF222222);     // Séparateurs fins
  
  // Couleurs de statut
  static const Color success = Color(0xFF4CAF50);          // Vert confirmation
  static const Color warning = Color(0xFFFFB74D);          // Orange en attente
  static const Color error = Color(0xFFE53935);            // Rouge annulation
  static const Color routeEnd = Color(0xFFB0B0B0);         // Couleur point d'arrivée
}

class MyReservationsScreen extends ConsumerStatefulWidget {
  const MyReservationsScreen({super.key});

  @override
  ConsumerState<MyReservationsScreen> createState() =>
      _MyReservationsScreenState();
}

class _MyReservationsScreenState extends ConsumerState<MyReservationsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  bool _isUpcoming(Reservation r) => !r.isCompleted && !r.isCancelled;

  @override
  Widget build(BuildContext context) {
    final reservationsAsync = ref.watch(reservationsProvider);
    final strings = ref.watch(stringsProvider);

    return Scaffold(
      backgroundColor: AppGoldTheme.background,
      appBar: _buildAppBar(strings),
      body: SafeArea(
        child: reservationsAsync.when(
          data: (list) {
            final upcoming = list.where(_isUpcoming).toList()
              ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
            final past = list.where((r) => !_isUpcoming(r)).toList()
              ..sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));

            return TabBarView(
              controller: _tabController,
              children: [
                _ReservationList(
                  reservations: upcoming,
                  emptyTitle: strings.t('no_upcoming_reservations'),
                  emptySubtitle: strings.t('no_upcoming_reservations_sub'),
                  strings: strings,
                  isUpcomingList: true,
                  onRefresh: () async => ref.refresh(reservationsProvider),
                ),
                _ReservationList(
                  reservations: past,
                  emptyTitle: strings.t('no_past_reservations'),
                  emptySubtitle: strings.t('no_past_reservations_sub'),
                  strings: strings,
                  isUpcomingList: false,
                  onRefresh: () async => ref.refresh(reservationsProvider),
                ),
              ],
            );
          },
          loading: () => const Center(
            child: CircularProgressIndicator(
              color: AppGoldTheme.goldAccent,
              strokeWidth: 2.0,
            ),
          ),
          error: (e, _) => _buildErrorState(strings),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(AppStrings strings) {
    return AppBar(
      backgroundColor: AppGoldTheme.background,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      title: Text(
        strings.t('my_reservations').toUpperCase(),
        style: const TextStyle(
          color: AppGoldTheme.textPrimary,
          letterSpacing: 2.5,
          fontWeight: FontWeight.w500,
          fontSize: 14,
        ),
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          height: 44,
          decoration: BoxDecoration(
            color: AppGoldTheme.cardBackground,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppGoldTheme.cardBorder, width: 1),
          ),
          child: TabBar(
            controller: _tabController,
            indicator: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: AppGoldTheme.background,
              border: Border.all(
                color: AppGoldTheme.goldAccent.withAlpha(120),
                width: 1,
              ),
            ),
            indicatorSize: TabBarIndicatorSize.tab,
            dividerColor: Colors.transparent,
            labelColor: AppGoldTheme.goldAccent,
            unselectedLabelColor: AppGoldTheme.textSecondary,
            labelStyle: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 11,
              letterSpacing: 1.0,
            ),
            unselectedLabelStyle: const TextStyle(
              fontWeight: FontWeight.w400,
              fontSize: 11,
              letterSpacing: 0.8,
            ),
            tabs: [
              Tab(text: strings.t('upcoming').toUpperCase()),
              Tab(text: strings.t('past').toUpperCase()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState(AppStrings strings) {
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
            strings.t('could_not_load_bookings'),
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
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
            ),
            onPressed: () => ref.refresh(reservationsProvider),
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
}

class _ReservationList extends StatelessWidget {
  const _ReservationList({
    required this.reservations,
    required this.emptyTitle,
    required this.emptySubtitle,
    required this.strings,
    required this.isUpcomingList,
    required this.onRefresh,
  });

  final List<Reservation> reservations;
  final String emptyTitle;
  final String emptySubtitle;
  final AppStrings strings;
  final bool isUpcomingList;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: AppGoldTheme.goldAccent,
      backgroundColor: AppGoldTheme.cardBackground,
      onRefresh: onRefresh,
      child: reservations.isEmpty
          ? CustomScrollView(
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _EmptyState(
                    title: emptyTitle,
                    subtitle: emptySubtitle,
                    strings: strings,
                  ),
                ),
              ],
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
              itemCount: reservations.length,
              itemBuilder: (context, i) => _ReservationCard(
                reservation: reservations[i],
                strings: strings,
                isUpcoming: isUpcomingList,
              ),
            ),
    );
  }
}

class _ReservationCard extends StatelessWidget {
  const _ReservationCard({
    required this.reservation,
    required this.strings,
    required this.isUpcoming,
  });

  final Reservation reservation;
  final AppStrings strings;
  final bool isUpcoming;

  String _getCarImage(String? categoryName, String categoryId) {
    final name = (categoryName ?? categoryId).toLowerCase();
    if (name.contains('van') || name.contains('suv')) {
      return 'assets/images/Lincoln-Navigator.png';
    } else if (name.contains('first') ||
        name.contains('prestige') ||
        name.contains('vip')) {
      return 'assets/images/first_class.png';
    }
    return 'assets/images/Lincoln-Aviator.png';
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed':
      case 'confirmée':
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

  String _getStatusText(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed':
        return strings.t('status_confirmed');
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

 String? _getPriceText() {
  final val = reservation.totalPrice;
  if (val != null) {
    return '${val.toStringAsFixed(0)} €';
  }
  return null;
}

  String _formatDate(DateTime dt) {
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
      'Déc'
    ];
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '${dt.day} ${months[dt.month - 1]} ${dt.year} • $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final categoryName =
        reservation.category?.displayName ?? reservation.categoryId;
    final carImagePath = _getCarImage(
      reservation.category?.displayName,
      reservation.categoryId,
    );
    final statusColor = _getStatusColor(reservation.status);
    final statusText = _getStatusText(reservation.status);
    final priceText = _getPriceText();

    final destinationStr = reservation.destinationAddress;
    final hasDestination = destinationStr != null && destinationStr.isNotEmpty;
    final isActive = reservation.isActive;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppGoldTheme.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppGoldTheme.cardBorder, width: 1),
        boxShadow: const [
          BoxShadow(
            color: Colors.black54,
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => context.push('/reservation/${reservation.id}'),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // === HEADER : Date + Statut ===
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_rounded,
                          size: 13,
                          color: AppGoldTheme.goldAccent,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _formatDate(reservation.scheduledAt),
                          style: const TextStyle(
                            color: AppGoldTheme.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withAlpha(30),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: statusColor.withAlpha(80),
                          width: 0.8,
                        ),
                      ),
                      child: Text(
                        statusText.toUpperCase(),
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  ],
                ),

                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Divider(height: 1, color: AppGoldTheme.dividerColor),
                ),

                // === CORPS : Image + Infos Trajet ===
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Aperçu Voiture avec conteneur stylisé
                    Container(
                      width: 84,
                      height: 56,
                      decoration: BoxDecoration(
                        color: Colors.black26,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppGoldTheme.cardBorder,
                          width: 0.8,
                        ),
                      ),
                      padding: const EdgeInsets.all(4),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: Image.asset(
                          carImagePath,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.directions_car_outlined,
                            color: AppGoldTheme.textSecondary,
                            size: 28,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(width: 14),

                    // Trajet détaillé
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            categoryName.toUpperCase(),
                            style: const TextStyle(
                              color: AppGoldTheme.goldSubtle,
                              fontSize: 10,
                              letterSpacing: 1.2,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),

                          // Adresses Départ & Arrivée
                          _RouteView(
                            pickup: reservation.pickupAddress,
                            destination: hasDestination
                                ? destinationStr
                                : strings.t('hourly_service'),
                            hasDestination: hasDestination,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // === FOOTER : Prix + Actions ===
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.t('total_price').toUpperCase(),
                          style: const TextStyle(
                            fontSize: 8,
                            color: AppGoldTheme.textSecondary,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          priceText ?? '--',
                          style: const TextStyle(
                            color: AppGoldTheme.goldAccent,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),

                    Row(
                      children: [
                        if (isActive) ...[
                          _buildActionButton(
                            icon: Icons.navigation_rounded,
                            label: strings.t('track_driver'),
                            onPressed: () => context.push(
                              '/tracking/${reservation.id}',
                            ),
                            isPrimary: true,
                          ),
                          const SizedBox(width: 8),
                        ],
                        _buildActionButton(
                          icon: Icons.chevron_right_rounded,
                          label: strings.t('details'),
                          onPressed: () => context.push(
                            '/reservation/${reservation.id}',
                          ),
                          isPrimary: !isActive,
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    required bool isPrimary,
  }) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isPrimary
              ? AppGoldTheme.goldAccent
              : AppGoldTheme.cardBackground,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isPrimary
                ? AppGoldTheme.goldSubtle
                : AppGoldTheme.cardBorder,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isPrimary
                  ? AppGoldTheme.background
                  : AppGoldTheme.textPrimary,
            ),
            const SizedBox(width: 4),
            Text(
              label.toUpperCase(),
              style: TextStyle(
                color: isPrimary
                    ? AppGoldTheme.background
                    : AppGoldTheme.textPrimary,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Widget interne pour dessiner les points de route et la ligne de connexion
class _RouteView extends StatelessWidget {
  const _RouteView({
    required this.pickup,
    required this.destination,
    required this.hasDestination,
  });

  final String pickup;
  final String destination;
  final bool hasDestination;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                color: AppGoldTheme.goldAccent,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                pickup,
                style: const TextStyle(
                  color: AppGoldTheme.textPrimary,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(left: 2.5),
          child: Container(
            width: 1,
            height: 10,
            color: AppGoldTheme.dividerColor,
          ),
        ),
        Row(
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: hasDestination
                    ? AppGoldTheme.routeEnd
                    : AppGoldTheme.textSecondary,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                destination,
                style: const TextStyle(
                  color: AppGoldTheme.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.title,
    required this.subtitle,
    required this.strings,
  });

  final String title;
  final String subtitle;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppGoldTheme.cardBackground,
              border: Border.all(color: AppGoldTheme.cardBorder, width: 1),
            ),
            child: const Icon(
              Icons.directions_car_outlined,
              size: 32,
              color: AppGoldTheme.goldAccent,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            title,
            style: const TextStyle(
              color: AppGoldTheme.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: const TextStyle(
              color: AppGoldTheme.textSecondary,
              fontSize: 12,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 28),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppGoldTheme.goldAccent,
              foregroundColor: AppGoldTheme.background,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: 28,
                vertical: 14,
              ),
            ),
            onPressed: () => context.go('/book'),
            child: Text(
              strings.t('book_a_limousine').toUpperCase(),
              style: const TextStyle(
                fontSize: 11,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
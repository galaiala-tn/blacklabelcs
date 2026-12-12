// chauffeur_earnings_screen.dart (only the 3 remaining hardcoded error strings updated)
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../core/i18n/app_strings.dart';
import '../../providers/providers.dart';
import '../shared/widgets/bl_components.dart';

class ChauffeurEarningsScreen extends ConsumerWidget {
  const ChauffeurEarningsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(stringsProvider);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: BLAppBar(title: strings.t('my_earnings'), showBack: false),
        body: SafeArea(
          child: Column(
            children: [
              const _EarningsSummaryCard(),
              const SizedBox(height: 16),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: BLColors.blackElevated,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TabBar(
                  indicator: BoxDecoration(
                    color: BLColors.gold,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  indicatorSize: TabBarIndicatorSize.tab,
                  dividerColor: Colors.transparent,
                  labelColor: Colors.black,
                  unselectedLabelColor: Colors.white60,
                  labelStyle: BLTextStyles.bodySmall.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  unselectedLabelStyle: BLTextStyles.bodySmall,
                  tabs: [
                    Tab(text: strings.t('tips')),
                    Tab(text: strings.t('past_reservations')),
                    Tab(text: strings.t('new_reservations')),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Expanded(
                child: TabBarView(
                  children: [
                    _TipsTab(),
                    _PastReservationsTab(),
                    _NewReservationsTab(),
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

// ─── Summary card ────────────────────────────────────────────────────────────
class _EarningsSummaryCard extends ConsumerWidget {
  const _EarningsSummaryCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final earningsAsync = ref.watch(chauffeurEarningsProvider);
    final strings = ref.watch(stringsProvider);

    return earningsAsync.when(
      data: (summary) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        child: BLCard(
          goldBorder: true,
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          child: Column(
            children: [
              Text(
                strings.t('total_earnings').toUpperCase(),
                style: BLTextStyles.labelSmall.copyWith(
                  letterSpacing: 1.2,
                  color: Colors.white54,
                ),
              ),
              const SizedBox(height: 6),
              BLPriceDisplay(
                amount: summary.totalEarnings,
              ),
              const SizedBox(height: 16),
              const Divider(color: Colors.white10, height: 1),
              const SizedBox(height: 12),
              IntrinsicHeight(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Column(
                      children: [
                        Text(
                          '${summary.totalTrips}',
                          style: BLTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          strings.t('completed_trips'),
                          style: BLTextStyles.bodySmall.copyWith(
                            color: Colors.white38,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                    if (summary.totalTips > 0) ...[
                      const VerticalDivider(color: Colors.white10, width: 1),
                      Column(
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.favorite, size: 12, color: BLColors.gold),
                              const SizedBox(width: 4),
                              Text(
                                '\$${summary.totalTips.toStringAsFixed(2)}',
                                style: BLTextStyles.bodyMedium.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: BLColors.gold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            strings.t('tips'),
                            style: BLTextStyles.bodySmall.copyWith(
                              color: Colors.white38,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      loading: () => const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator(color: BLColors.gold)),
      ),
      error: (e, _) => const SizedBox.shrink(),
    );
  }
}

// ─── Empty state ─────────────────────────────────────────────────────────────
class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String label;
  const _EmptyState({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: Colors.white12),
          const SizedBox(height: 12),
          Text(
            label,
            style: BLTextStyles.bodyMedium.copyWith(color: Colors.white38),
          ),
        ],
      ),
    );
  }
}

// ─── Tab 1: Tips ─────────────────────────────────────────────────────────────
class _TipsTab extends ConsumerWidget {
  const _TipsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final earningsAsync = ref.watch(chauffeurEarningsProvider);
    final strings = ref.watch(stringsProvider);

    return RefreshIndicator(
      color: BLColors.gold,
      backgroundColor: BLColors.blackCard,
      onRefresh: () async => ref.refresh(chauffeurEarningsProvider),
      child: earningsAsync.when(
        data: (summary) {
          final tips = summary.trips.where((t) => t.tipAmount > 0).toList()
            ..sort((a, b) => (b.completedAt ?? DateTime(0)).compareTo(a.completedAt ?? DateTime(0)));

          if (tips.isEmpty) {
            return ListView(
              children: [
                SizedBox(
                  height: MediaQuery.of(context).size.height * 0.4,
                  child: _EmptyState(
                    icon: Icons.favorite_border,
                    label: strings.t('no_tips_yet'),
                  ),
                ),
              ],
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            itemCount: tips.length,
            itemBuilder: (context, i) {
              final trip = tips[i];
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: BLCard(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: BLColors.gold.withOpacity(0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.favorite, color: BLColors.gold, size: 16),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              trip.customerName ?? strings.t('client'),
                              style: BLTextStyles.bodyMedium.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              trip.completedAt != null
                                  ? '${trip.completedAt!.day}/${trip.completedAt!.month}/${trip.completedAt!.year}'
                                  : '—',
                              style: BLTextStyles.bodySmall.copyWith(
                                color: Colors.white38,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '+\$${trip.tipAmount.toStringAsFixed(2)}',
                        style: BLTextStyles.labelGold.copyWith(fontSize: 16),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator(color: BLColors.gold)),
        error: (e, _) => Center(child: Text(strings.t('could_not_load_tips'), style: BLTextStyles.bodyMedium)),
      ),
    );
  }
}

// ─── Tab 2: Past reservations ────────────────────────────────────────────────
class _PastReservationsTab extends ConsumerWidget {
  const _PastReservationsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final earningsAsync = ref.watch(chauffeurEarningsProvider);
    final strings = ref.watch(stringsProvider);

    return RefreshIndicator(
      color: BLColors.gold,
      backgroundColor: BLColors.blackCard,
      onRefresh: () async => ref.refresh(chauffeurEarningsProvider),
      child: earningsAsync.when(
        data: (summary) {
          if (summary.trips.isEmpty) {
            return ListView(
              children: [
                SizedBox(
                  height: MediaQuery.of(context).size.height * 0.4,
                  child: _EmptyState(
                    icon: Icons.history_rounded,
                    label: strings.t('no_past_reservations'),
                  ),
                ),
              ],
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            itemCount: summary.trips.length,
            itemBuilder: (context, i) {
              final trip = summary.trips[i];
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: BLCard(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: BLColors.blackElevated,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.directions_car_filled_rounded,
                          color: Colors.white70,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              trip.customerName ?? strings.t('client'),
                              style: BLTextStyles.bodyMedium.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              trip.completedAt != null
                                  ? '${trip.completedAt!.day}/${trip.completedAt!.month}/${trip.completedAt!.year}'
                                  : '—',
                              style: BLTextStyles.bodySmall.copyWith(
                                color: Colors.white38,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '+\$${trip.chauffeurEarning.toStringAsFixed(2)}',
                            style: BLTextStyles.labelGold.copyWith(fontSize: 15),
                          ),
                          if (trip.tipAmount > 0) ...[
                            const SizedBox(height: 2),
                            Text(
                              '+ \$${trip.tipAmount.toStringAsFixed(2)} ${strings.t('tips').toLowerCase()}',
                              style: BLTextStyles.bodySmall.copyWith(
                                color: BLColors.gold.withOpacity(0.8),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator(color: BLColors.gold)),
        error: (e, _) => Center(child: Text(strings.t('could_not_load_earnings'), style: BLTextStyles.bodyMedium)),
      ),
    );
  }
}

// ─── Tab 3: New reservations ──────────────────────────────────────────────────
class _NewReservationsTab extends ConsumerWidget {
  const _NewReservationsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reservationsAsync = ref.watch(chauffeurNewReservationsProvider);
    final strings = ref.watch(stringsProvider);

    return RefreshIndicator(
      color: BLColors.gold,
      backgroundColor: BLColors.blackCard,
      onRefresh: () async => ref.refresh(chauffeurNewReservationsProvider),
      child: reservationsAsync.when(
        data: (reservations) {
          if (reservations.isEmpty) {
            return ListView(
              children: [
                SizedBox(
                  height: MediaQuery.of(context).size.height * 0.4,
                  child: _EmptyState(
                    icon: Icons.event_available_rounded,
                    label: strings.t('no_new_reservations'),
                  ),
                ),
              ],
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            itemCount: reservations.length,
            itemBuilder: (context, i) {
              final r = reservations[i];
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: BLCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            r.customerName ?? strings.t('client'),
                            style: BLTextStyles.bodyMedium.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          _StatusBadge(status: r.status),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: BLColors.blackElevated,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.calendar_today_rounded, size: 12, color: BLColors.gold),
                            const SizedBox(width: 6),
                            Text(
                              '${r.scheduledAt.day}/${r.scheduledAt.month}/${r.scheduledAt.year} · '
                              '${r.scheduledAt.hour.toString().padLeft(2, '0')}:${r.scheduledAt.minute.toString().padLeft(2, '0')}',
                              style: BLTextStyles.bodySmall.copyWith(
                                color: Colors.white70,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Column(
                            children: [
                              const Icon(Icons.circle, size: 8, color: BLColors.gold),
                              if (r.destinationAddress != null) ...[
                                Container(
                                  width: 1,
                                  height: 24,
                                  color: Colors.white24,
                                ),
                                const Icon(Icons.location_on, size: 10, color: Colors.white38),
                              ]
                            ],
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  r.pickupAddress,
                                  style: BLTextStyles.bodySmall.copyWith(color: Colors.white),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (r.destinationAddress != null) ...[
                                  const SizedBox(height: 12),
                                  Text(
                                    r.destinationAddress!,
                                    style: BLTextStyles.bodySmall.copyWith(color: Colors.white60),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ]
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Divider(color: Colors.white10, height: 1),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            strings.t('total_price'),
                            style: BLTextStyles.bodySmall.copyWith(color: Colors.white38),
                          ),
                          Text(
                            '\$${r.totalPrice.toStringAsFixed(2)}',
                            style: BLTextStyles.labelGold.copyWith(fontSize: 16),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator(color: BLColors.gold)),
        error: (e, _) => Center(child: Text(strings.t('could_not_load_res_list'), style: BLTextStyles.bodyMedium)),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: BLColors.gold.withOpacity(0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: BLColors.gold.withOpacity(0.3), width: 0.5),
      ),
      child: Text(
        status.replaceAll('_', ' ').toUpperCase(),
        style: BLTextStyles.bodySmall.copyWith(
          color: BLColors.gold,
          fontSize: 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
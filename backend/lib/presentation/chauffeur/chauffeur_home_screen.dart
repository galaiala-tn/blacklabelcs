// chauffeur_home_screen.dart
import 'package:blacklabelcs/async_value_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/i18n/app_strings.dart';
import '../../data/models/models.dart';
import '../../providers/providers.dart';
import '../shared/widgets/bl_components.dart';

class ChauffeurHomeScreen extends ConsumerStatefulWidget {
  const ChauffeurHomeScreen({super.key});

  @override
  ConsumerState<ChauffeurHomeScreen> createState() =>
      _ChauffeurHomeScreenState();
}

class _ChauffeurHomeScreenState extends ConsumerState<ChauffeurHomeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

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

  @override
  Widget build(BuildContext context) {
    final tripsAsync = ref.watch(chauffeurTripsProvider);
    final auth = ref.watch(authProvider);
    final strings = ref.watch(stringsProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: BLAppBar(title: strings.t('dashboard'), showBack: false),
      body: SafeArea(
        child: RefreshIndicator(
          color: BLColors.gold,
          backgroundColor: BLColors.blackCard,
          onRefresh: () async => ref.refresh(chauffeurTripsProvider),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Profil / Carte d'accueil
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: BLCard(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: BLColors.gold.withOpacity(0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.person,
                          color: BLColors.gold,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              strings.t('welcome_back').toUpperCase(),
                              style: BLTextStyles.labelSmall.copyWith(
                                letterSpacing: 1.2,
                                color: Colors.white54,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              auth.valueOrNull?.fullName.split(' ').first ??
                                  strings.t('chauffeur'),
                              style: BLTextStyles.headingMedium,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Segmented Pill TabBar (Thème identique à Earnings)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: BLColors.blackElevated,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TabBar(
                  controller: _tabController,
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
                    Tab(text: strings.t('in_progress')),
                    Tab(text: strings.t('completed')),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // TabBarView contenu
              Expanded(
                child: tripsAsync.when(
                  data: (trips) {
                    final inProgress = trips
                        .where((t) => !t.isCompleted && !t.isCancelled)
                        .toList();

                    final completed = trips
                        .where((t) => t.isCompleted || t.isCancelled)
                        .toList();

                    if (trips.isEmpty) {
                      return _EmptyState(
                        icon: Icons.directions_car_outlined,
                        label: strings.t('no_trips_assigned'),
                      );
                    }

                    return TabBarView(
                      controller: _tabController,
                      children: [
                        _TripList(
                          trips: inProgress,
                          emptyMessage: strings.t('no_ongoing_trips'),
                          emptyIcon: Icons.timer_outlined,
                        ),
                        _TripList(
                          trips: completed,
                          emptyMessage: strings.t('no_completed_trips'),
                          emptyIcon: Icons.check_circle_outline,
                        ),
                      ],
                    );
                  },
                  loading: () => const Center(
                    child: CircularProgressIndicator(color: BLColors.gold),
                  ),
                  error: (e, _) => Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        strings.t('could_not_load_trips'),
                        style: BLTextStyles.bodyMedium,
                      ),
                    ),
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

// ─── Component État Vide ─────────────────────────────────────────────────────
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

// ─── Widget pour la liste des courses ────────────────────────────────────────
class _TripList extends StatelessWidget {
  final List<Reservation> trips;
  final String emptyMessage;
  final IconData emptyIcon;

  const _TripList({
    required this.trips,
    required this.emptyMessage,
    required this.emptyIcon,
  });

  @override
  Widget build(BuildContext context) {
    if (trips.isEmpty) {
      return _EmptyState(icon: emptyIcon, label: emptyMessage);
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      itemCount: trips.length,
      itemBuilder: (context, index) => _TripTile(reservation: trips[index]),
    );
  }
}

// ─── Widget pour une course ──────────────────────────────────────────────────
class _TripTile extends StatelessWidget {
  final Reservation reservation;
  const _TripTile({required this.reservation});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: BLCard(
        goldBorder: reservation.isActive,
        padding: const EdgeInsets.all(14),
        onTap: () => context.push('/chauffeur/trip/${reservation.id}'),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: BLColors.blackElevated,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                reservation.type == 'hourly_chauffeur'
                    ? Icons.hourglass_empty_rounded
                    : Icons.route_rounded,
                color: BLColors.gold,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    reservation.referenceCode,
                    style: BLTextStyles.bodyMedium.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    reservation.pickupAddress,
                    style: BLTextStyles.bodySmall.copyWith(
                      color: Colors.white38,
                      fontSize: 11,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            BLStatusBadge(status: reservation.status),
          ],
        ),
      ),
    );
  }
}
// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:geolocator/geolocator.dart';
// import 'package:go_router/go_router.dart';
// import '../../core/theme/app_theme.dart';
// import '../../data/models/models.dart';
// import '../../providers/providers.dart';
// import '../shared/widgets/bl_components.dart';
// import 'package:blacklabelcs/async_value_extensions.dart';
// class ChauffeurHomeScreen extends ConsumerStatefulWidget {
//   const ChauffeurHomeScreen({super.key});

//   @override
//   ConsumerState<ChauffeurHomeScreen> createState() => _ChauffeurHomeScreenState();
// }

// class _ChauffeurHomeScreenState extends ConsumerState<ChauffeurHomeScreen> {
//   @override
//   void initState() {
//     super.initState();
//     WidgetsBinding.instance.addPostFrameCallback((_) => _checkLocationPermission());
//   }

//   Future<void> _checkLocationPermission() async {
//     final serviceEnabled = await Geolocator.isLocationServiceEnabled();
//     final permission = await Geolocator.checkPermission();

//     if (!mounted) return;
//     if (!serviceEnabled ||
//         permission == LocationPermission.denied ||
//         permission == LocationPermission.deniedForever) {
//       showDialog(
//         context: context,
//         barrierDismissible: false,
//         builder: (_) => AlertDialog(
//           backgroundColor: BLColors.blackCard,
//           title: const Text('Localisation requise'),
//           content: const Text(
//             'Active la localisation pour partager ta position avec le client pendant les trajets.',
//           ),
//           actions: [
//             TextButton(
//               onPressed: () => Navigator.pop(context),
//               child: const Text('Plus tard'),
//             ),
//             TextButton(
//               onPressed: () async {
//                 Navigator.pop(context);
//                 if (!serviceEnabled) {
//                   await Geolocator.openLocationSettings();
//                 } else {
//                   await Geolocator.openAppSettings();
//                 }
//               },
//               child: const Text('Activer'),
//             ),
//           ],
//         ),
//       );
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     final tripsAsync = ref.watch(chauffeurTripsProvider);
//     final auth = ref.watch(authProvider);

//     return Scaffold(
//       backgroundColor: BLColors.black,
//       body: SafeArea(
//         child: RefreshIndicator(
//           color: BLColors.gold,
//           backgroundColor: BLColors.blackCard,
//           onRefresh: () async => ref.refresh(chauffeurTripsProvider),
//           child: ListView(
//             padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
//             children: [
//               Text('Welcome', style: BLTextStyles.bodyMedium),
//               const SizedBox(height: 2),
//               Text(
//                 auth.valueOrNull?.fullName.split(' ').first ?? 'Chauffeur',
//                 style: BLTextStyles.headingLarge,
//               ),
//               const SizedBox(height: 24),

//               tripsAsync.when(
//                 data: (trips) {
//                   final active = trips.where((t) => t.isActive).toList();
//                   final upcoming = trips.where((t) => !t.isActive && !t.isCompleted && !t.isCancelled).toList();
//                   final past = trips.where((t) => t.isCompleted || t.isCancelled).toList();

//                   if (trips.isEmpty) {
//                     return const Padding(
//                       padding: EdgeInsets.symmetric(vertical: 60),
//                       child: Center(
//                         child: Column(children: [
//                           Icon(Icons.directions_car_outlined, size: 40, color: BLColors.textMuted),
//                           SizedBox(height: 12),
//                           Text('No trips assigned yet', style: BLTextStyles.bodyMedium),
//                         ]),
//                       ),
//                     );
//                   }

//                   return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//                     if (active.isNotEmpty) ...[
//                       Text('Active', style: BLTextStyles.labelLarge),
//                       const SizedBox(height: 10),
//                       ...active.map((t) => _TripTile(reservation: t)),
//                       const SizedBox(height: 24),
//                     ],
//                     if (upcoming.isNotEmpty) ...[
//                       Text('Upcoming', style: BLTextStyles.labelLarge),
//                       const SizedBox(height: 10),
//                       ...upcoming.map((t) => _TripTile(reservation: t)),
//                       const SizedBox(height: 24),
//                     ],
//                     if (past.isNotEmpty) ...[
//                       const Text('History', style: BLTextStyles.labelLarge),
//                       const SizedBox(height: 10),
//                       ...past.map((t) => _TripTile(reservation: t)),
//                     ],
//                   ]);
//                 },
//                 loading: () => const Padding(
//                   padding: EdgeInsets.symmetric(vertical: 60),
//                   child: Center(child: CircularProgressIndicator(color: BLColors.gold)),
//                 ),
//                 error: (e, _) => const Padding(
//                   padding: EdgeInsets.symmetric(vertical: 24),
//                   child: Text('Could not load trips', style: BLTextStyles.bodyMedium),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }

// class _TripTile extends StatelessWidget {
//   final Reservation reservation;
//   const _TripTile({required this.reservation});

//   @override
//   Widget build(BuildContext context) {
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 12),
//       child: BLCard(
//         goldBorder: reservation.isActive,
//         onTap: () => context.push('/chauffeur/trip/${reservation.id}'),
//         child: Row(children: [
//           Container(
//             width: 44, height: 44,
//             decoration: BoxDecoration(
//               color: BLColors.blackElevated,
//               borderRadius: BorderRadius.circular(10),
//             ),
//             child: Icon(
//               reservation.type == 'hourly_chauffeur' ? Icons.hourglass_empty_rounded : Icons.route_rounded,
//               color: BLColors.gold, size: 20,
//             ),
//           ),
//           const SizedBox(width: 14),
//           Expanded(
//             child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//               Text(reservation.referenceCode, style: BLTextStyles.headingSmall),
//               const SizedBox(height: 3),
//               Text(reservation.pickupAddress, style: BLTextStyles.bodySmall,
//                 maxLines: 1, overflow: TextOverflow.ellipsis),
//             ]),
//           ),
//           BLStatusBadge(status: reservation.status),
//         ]),
//       ),
//     );
//   }
// }

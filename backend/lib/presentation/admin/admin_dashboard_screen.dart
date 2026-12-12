import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/providers.dart';
import '../shared/widgets/bl_components.dart';
import 'create_user_dialog.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    await ref.read(authRepoProvider).logout();
    ref.invalidate(authProvider);
    if (context.mounted) {
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(adminStatsProvider);
    final isWide = MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: isWide ? null : BLAppBar(
        title: 'Dashboard',
        showBack: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add_alt_1_outlined, size: 20),
            onPressed: () => showDialog<bool>(
              context: context,
              builder: (_) => const CreateUserDialog(),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded, size: 20),
            onPressed: () => _logout(context, ref),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: BLColors.gold,
          backgroundColor: BLColors.blackCard,
          onRefresh: () async => ref.refresh(adminStatsProvider),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              if (isWide) ...[
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('Dashboard', style: BLTextStyles.displayMedium),
                  Row(children: [
                    OutlinedButton.icon(
                      onPressed: () => showDialog<bool>(
                        context: context,
                        builder: (_) => const CreateUserDialog(), // role picker: chauffeur or admin
                      ),
                      icon: const Icon(Icons.person_add_alt_1_outlined, size: 16),
                      label: const Text('New admin / chauffeur'),
                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
                    ),
                    const SizedBox(width: 12),
                    IconButton(
                      icon: const Icon(Icons.logout_rounded, size: 20),
                      onPressed: () => _logout(context, ref),
                      tooltip: 'Logout',
                    ),
                  ]),
                ]),
                const SizedBox(height: 24),
              ],
              statsAsync.when(
                data: (stats) => _buildStats(context, stats),
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 80),
                  child: Center(child: CircularProgressIndicator(color: BLColors.gold)),
                ),
                error: (e, _) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: Text('Could not load stats', style: BLTextStyles.bodyMedium),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStats(BuildContext context, Map<String, dynamic> stats) {
    final width = MediaQuery.of(context).size.width;
    final crossAxisCount = width >= 900 ? 4 : (width >= 600 ? 3 : 2);

    final cards = [
      (label: 'Total revenue', value: '\$${(stats['totalRevenue'] as num).toStringAsFixed(0)}', icon: Icons.attach_money_rounded, gold: true),
      (label: 'Active trips',  value: '${stats['activeTrips']}', icon: Icons.directions_car_filled_rounded, gold: false),
      (label: 'Completed trips', value: '${stats['completedTrips']}', icon: Icons.check_circle_outline, gold: false),
      (label: 'Cancelled trips', value: '${stats['cancelledTrips']}', icon: Icons.cancel_outlined, gold: false),
      (label: 'Total customers', value: '${stats['totalCustomers']}', icon: Icons.people_outline, gold: false),
      (label: 'Total chauffeurs', value: '${stats['totalChauffeurs']}', icon: Icons.badge_outlined, gold: false),
    ];

    final breakdown = (stats['completedTripsByCategory'] as Map<String, dynamic>? ?? {});

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      GridView.count(
        crossAxisCount: crossAxisCount,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: 1.5,
        children: cards.map((c) => _StatCard(
          label: c.label, value: c.value, icon: c.icon, gold: c.gold,
        )).toList(),
      ),

      if (breakdown.isNotEmpty) ...[
        const SizedBox(height: 28),
        Text('Completed trips by category', style: BLTextStyles.headingSmall),
        const SizedBox(height: 14),
        BLCard(child: Column(
          children: breakdown.entries.map((e) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(e.key, style: BLTextStyles.bodyLarge),
              Text('${e.value}', style: BLTextStyles.labelGold),
            ]),
          )).toList(),
        )),
      ],
    ]);
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final bool gold;
  const _StatCard({required this.label, required this.value, required this.icon, required this.gold});

  @override
  Widget build(BuildContext context) {
    return BLCard(
      goldBorder: gold,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: BLColors.gold, size: 22),
        const Spacer(),
        Text(value, style: BLTextStyles.headingLarge),
        const SizedBox(height: 2),
        Text(label, style: BLTextStyles.bodySmall),
      ]),
    );
  }
} 
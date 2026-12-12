import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/providers.dart';
import '../shared/widgets/bl_components.dart';

class AdminCustomersScreen extends ConsumerWidget {
  const AdminCustomersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final customersAsync = ref.watch(adminCustomersProvider);
    final isWide = MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: isWide ? null : const BLAppBar(title: 'Customers', showBack: false),
      body: SafeArea(
        child: RefreshIndicator(
          color: BLColors.gold,
          backgroundColor: BLColors.blackCard,
          onRefresh: () async => ref.refresh(adminCustomersProvider),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              if (isWide) ...[
                Text('Customers', style: BLTextStyles.displayMedium),
                const SizedBox(height: 20),
              ],
              customersAsync.when(
                data: (customers) => Column(
                  children: customers.map((c) {
                    final profile = c['profiles'] as Map<String, dynamic>? ?? {};
                    final isActive = profile['is_active'] as bool? ?? true;
                    final id = c['id'] as String;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: BLCard(
                        child: Row(children: [
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: BLColors.blackElevated,
                            child: Text(
                              (profile['full_name'] as String? ?? '?').isNotEmpty
                                  ? (profile['full_name'] as String)[0].toUpperCase() : '?',
                              style: BLTextStyles.labelGold,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(profile['full_name'] as String? ?? '—', style: BLTextStyles.headingSmall),
                              const SizedBox(height: 3),
                              Text(profile['email'] as String? ?? '', style: BLTextStyles.bodySmall),
                            ]),
                          ),
                          Switch(
                            value: isActive,
                            activeColor: BLColors.gold,
                            onChanged: (v) async {
                              await ref.read(adminRepoProvider).setCustomerActive(id, v);
                              ref.invalidate(adminCustomersProvider);
                            },
                          ),
                        ]),
                      ),
                    );
                  }).toList(),
                ),
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 80),
                  child: Center(child: CircularProgressIndicator(color: BLColors.gold)),
                ),
                error: (e, _) => Text('Could not load customers', style: BLTextStyles.bodyMedium),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

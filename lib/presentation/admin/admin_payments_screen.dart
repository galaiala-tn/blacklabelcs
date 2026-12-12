import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/providers.dart';
import '../shared/widgets/bl_components.dart';

class AdminPaymentsScreen extends ConsumerWidget {
  const AdminPaymentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paymentsAsync = ref.watch(adminPaymentsProvider);
    final isWide = MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: isWide ? null : const BLAppBar(title: 'Payments', showBack: false),
      body: SafeArea(
        child: RefreshIndicator(
          color: BLColors.gold,
          backgroundColor: BLColors.blackCard,
          onRefresh: () async => ref.refresh(adminPaymentsProvider),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              if (isWide) ...[
                Text('Payments', style: BLTextStyles.displayMedium),
                const SizedBox(height: 20),
              ],
              paymentsAsync.when(
                data: (payments) => Column(
                  children: payments.map((p) {
                    final customer = (p['customers'] as Map<String, dynamic>?)?['profiles']
                        as Map<String, dynamic>?;
                    final status = p['status'] as String? ?? 'pending';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: BLCard(child: Row(children: [
                        Container(
                          width: 40, height: 40,
                          decoration: BoxDecoration(
                            color: BLColors.blackElevated,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(_iconFor(status), color: _colorFor(status), size: 18),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(customer?['full_name'] as String? ?? 'Unknown', style: BLTextStyles.headingSmall),
                            const SizedBox(height: 3),
                            Text('${p['method']} • ${p['provider']}', style: BLTextStyles.bodySmall),
                          ]),
                        ),
                        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                          Text('\$${(p['amount'] as num).toStringAsFixed(2)}', style: BLTextStyles.labelGold),
                          const SizedBox(height: 4),
                          Text(status, style: BLTextStyles.bodySmall.copyWith(color: _colorFor(status))),
                        ]),
                      ])),
                    );
                  }).toList(),
                ),
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 80),
                  child: Center(child: CircularProgressIndicator(color: BLColors.gold)),
                ),
                error: (e, _) => Text('Could not load payments', style: BLTextStyles.bodyMedium),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _iconFor(String status) {
    switch (status) {
      case 'paid': return Icons.check_circle_outline;
      case 'failed': return Icons.error_outline;
      case 'refunded': return Icons.undo_rounded;
      default: return Icons.hourglass_empty_rounded;
    }
  }

  Color _colorFor(String status) {
    switch (status) {
      case 'paid': return BLColors.success;
      case 'failed': return BLColors.error;
      case 'refunded': return BLColors.warning;
      default: return BLColors.textMuted;
    }
  }
}

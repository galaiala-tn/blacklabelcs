import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/providers.dart';
import '../shared/widgets/bl_components.dart';

class AdminInvoicesScreen extends ConsumerWidget {
  const AdminInvoicesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invoicesAsync = ref.watch(adminInvoicesProvider);
    final isWide = MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: isWide ? null : const BLAppBar(title: 'Invoices', showBack: false),
      body: SafeArea(
        child: RefreshIndicator(
          color: BLColors.gold,
          backgroundColor: BLColors.blackCard,
          onRefresh: () async => ref.refresh(adminInvoicesProvider),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              if (isWide) ...[
                Text('Invoices', style: BLTextStyles.displayMedium),
                const SizedBox(height: 20),
              ],
              invoicesAsync.when(
                data: (invoices) => Column(
                  children: invoices.map((inv) {
                    final customer = (inv['customers'] as Map<String, dynamic>?)?['profiles']
                        as Map<String, dynamic>?;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: BLCard(child: Row(children: [
                        Container(
                          width: 40, height: 40,
                          decoration: BoxDecoration(
                            color: BLColors.blackElevated,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.receipt_outlined, color: BLColors.gold, size: 18),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(inv['invoice_number'] as String? ?? '', style: BLTextStyles.headingSmall),
                            const SizedBox(height: 3),
                            Text(customer?['full_name'] as String? ?? 'Unknown', style: BLTextStyles.bodySmall),
                          ]),
                        ),
                        Text(
                          '\$${(inv['total_amount'] as num).toStringAsFixed(2)}',
                          style: BLTextStyles.labelGold,
                        ),
                      ])),
                    );
                  }).toList(),
                ),
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 80),
                  child: Center(child: CircularProgressIndicator(color: BLColors.gold)),
                ),
                error: (e, _) => Text('Could not load invoices', style: BLTextStyles.bodyMedium),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

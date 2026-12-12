import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/i18n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/providers.dart';
import '../shared/widgets/bl_components.dart';

class InvoicesScreen extends ConsumerWidget {
  const InvoicesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invoicesAsync = ref.watch(invoicesProvider);
    final strings = ref.watch(stringsProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: BLAppBar(
        title: strings.t('invoices'),
        showBack: false,
      ),
      body: SafeArea(
        child: invoicesAsync.when(
          data: (invoices) {
            if (invoices.isEmpty) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: context.blColors.surfaceAlt,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: context.blColors.accent.withOpacity(0.2),
                          width: 1,
                        ),
                      ),
                      child: Icon(
                        Icons.receipt_long_outlined,
                        size: 44,
                        color: context.blColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      strings.t('no_invoices_yet'),
                      style: BLTextStyles.bodyMedium.copyWith(
                        color: context.blColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ).animate().fadeIn(duration: 400.ms).scale(begin: const Offset(0.95, 0.95)),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              itemCount: invoices.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, i) {
                final inv = invoices[i];
                final isPaid = inv.status.toLowerCase() == 'paid';
                final formattedDate =
                    '${inv.issuedAt.day.toString().padLeft(2, '0')}/${inv.issuedAt.month.toString().padLeft(2, '0')}/${inv.issuedAt.year}';

                return BLCard(
                  onTap: () => context.push('/invoices/${inv.id}'),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        // Icone de facture dans un conteneur stylisé
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: context.blColors.surfaceAlt,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: context.blColors.accent.withOpacity(0.25),
                              width: 1,
                            ),
                          ),
                          child: Icon(
                            Icons.receipt_outlined,
                            color: context.blColors.accent,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 14),

                        // Détails (Numéro & Date)
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                inv.invoiceNumber,
                                style: BLTextStyles.headingSmall.copyWith(
                                  color: context.blColors.textPrimary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Text(
                                    formattedDate,
                                    style: BLTextStyles.bodySmall.copyWith(
                                      color: context.blColors.textMuted,
                                      fontSize: 11,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  // Badge de statut
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: isPaid
                                          ? Colors.green.withOpacity(0.12)
                                          : context.blColors.accent.withOpacity(0.12),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      inv.status.toUpperCase(),
                                      style: BLTextStyles.bodySmall.copyWith(
                                        color: isPaid ? Colors.greenAccent : context.blColors.accent,
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        // Montant
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${inv.currency == 'USD' ? '\$' : inv.currency}${inv.totalAmount.toStringAsFixed(2)}',
                              style: BLTextStyles.labelGold.copyWith(
                                color: context.blColors.accent,
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 16,
                              color: context.blColors.textMuted,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ).animate().fadeIn(duration: 300.ms, delay: (i * 50).ms).slideY(begin: 0.1, end: 0);
              },
            );
          },
          loading: () => Center(
            child: CircularProgressIndicator(color: context.blColors.accent),
          ),
          error: (e, _) => Center(
            child: Text(
              strings.t('could_not_load_invoices'),
              style: BLTextStyles.bodyMedium.copyWith(color: context.blColors.textMuted),
            ),
          ),
        ),
      ),
    );
  }
}
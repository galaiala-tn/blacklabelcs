import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/i18n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/providers.dart';
import '../shared/widgets/bl_components.dart';

class InvoiceDetailScreen extends ConsumerStatefulWidget {
  final String id;
  const InvoiceDetailScreen({super.key, required this.id});

  @override
  ConsumerState<InvoiceDetailScreen> createState() => _InvoiceDetailScreenState();
}

class _InvoiceDetailScreenState extends ConsumerState<InvoiceDetailScreen> {
  bool _loading = false;

  Future<void> _download({bool share = false}) async {
    final strings = ref.read(stringsProvider);
    setState(() => _loading = true);

    try {
      final url = await ref.read(invoicesRepoProvider).getDownloadUrl(widget.id);
      if (share) {
        await SharePlus.instance.share(
          ShareParams(uri: Uri.parse(url), text: 'Your BlackLabel invoice'),
        );
      } else {
        await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      if (mounted) {
        _showError(strings.t('could_not_open_invoice'));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final invoicesAsync = ref.watch(invoicesProvider);
    final strings = ref.watch(stringsProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: BLAppBar(
        title: strings.t('invoice'),
        actions: [
          IconButton(
            icon: Icon(
              Icons.share_outlined,
              size: 22,
              color: context.blColors.textPrimary,
            ),
            onPressed: _loading ? null : () => _download(share: true),
          ),
        ],
      ),
      body: invoicesAsync.when(
        data: (invoices) {
          final invoice = invoices.cast<dynamic>().firstWhere(
            (i) => i.id == widget.id,
            orElse: () => null,
          );

          if (invoice == null) {
            return Center(
              child: Text(
                strings.t('invoice_not_found'),
                style: BLTextStyles.bodyMedium.copyWith(color: context.blColors.textMuted),
              ),
            );
          }

          final isPaid = invoice.status.toLowerCase() == 'paid';
          final formattedDate =
              '${invoice.issuedAt.day.toString().padLeft(2, '0')}/${invoice.issuedAt.month.toString().padLeft(2, '0')}/${invoice.issuedAt.year}';

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      child: BLCard(
                        goldBorder: true,
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            // Icône Reçu & Titre
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: context.blColors.accent.withOpacity(0.12),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.receipt_long_rounded,
                                color: context.blColors.accent,
                                size: 40,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              invoice.invoiceNumber,
                              style: BLTextStyles.headingLarge.copyWith(
                                color: context.blColors.textPrimary,
                                letterSpacing: 1.1,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              formattedDate,
                              style: BLTextStyles.bodyMedium.copyWith(
                                color: context.blColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 12),

                            // Badge Statut
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                              decoration: BoxDecoration(
                                color: isPaid
                                    ? Colors.green.withOpacity(0.15)
                                    : context.blColors.accent.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isPaid
                                      ? Colors.greenAccent.withOpacity(0.4)
                                      : context.blColors.accent.withOpacity(0.4),
                                ),
                              ),
                              child: Text(
                                '${invoice.currency} • ${invoice.status.toUpperCase()}',
                                style: BLTextStyles.bodySmall.copyWith(
                                  color: isPaid ? Colors.greenAccent : context.blColors.accent,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                  letterSpacing: 1,
                                ),
                              ),
                            ),

                            const SizedBox(height: 24),
                            const BLGoldDivider(),
                            const SizedBox(height: 24),

                            // Display Prix Total
                            BLPriceDisplay(amount: invoice.totalAmount),

                            const SizedBox(height: 24),
                            const BLGoldDivider(),
                            const SizedBox(height: 20),

                            // Métadonnées & Détails secondaires
                            _DetailRow(
                              label: strings.t('payment_method'),
                              value: 'Stripe / Credit Card',
                            ),
                            const SizedBox(height: 10),
                            _DetailRow(
                              label: strings.t('tax_incl'),
                              value: 'Yes (10%)',
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Bouton Téléchargement PDF
                  BLButton(
                    label: _loading ? strings.t('opening') : strings.t('download_pdf'),
                    loading: _loading,
                    onTap: _loading ? null : () => _download(),
                  ),
                ],
              ),
            ),
          );
        },
        loading: () => Center(
          child: CircularProgressIndicator(color: context.blColors.accent),
        ),
        error: (e, _) => Center(
          child: Text(
            strings.t('could_not_load_invoice'),
            style: BLTextStyles.bodyMedium.copyWith(color: context.blColors.textMuted),
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: BLTextStyles.bodySmall.copyWith(color: context.blColors.textSecondary),
        ),
        Text(
          value,
          style: BLTextStyles.bodyMedium.copyWith(
            color: context.blColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
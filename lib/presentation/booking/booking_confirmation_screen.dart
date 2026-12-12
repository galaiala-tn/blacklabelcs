import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:go_router/go_router.dart';

import '../../core/i18n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/providers.dart';
import '../shared/widgets/bl_components.dart';

class BookingConfirmationScreen extends ConsumerStatefulWidget {
  const BookingConfirmationScreen({super.key});

  @override
  ConsumerState<BookingConfirmationScreen> createState() => _BookingConfirmationScreenState();
}

class _BookingConfirmationScreenState extends ConsumerState<BookingConfirmationScreen> {
  bool _submitting = false;
  bool _applyingPromo = false;
  final _promoCtrl = TextEditingController();
  String? _promoError;

  @override
  void dispose() {
    _promoCtrl.dispose();
    super.dispose();
  }

  Future<void> _applyPromo() async {
    if (_promoCtrl.text.trim().isEmpty) return;
    setState(() {
      _applyingPromo = true;
      _promoError = null;
    });
    final error = await ref.read(bookingProvider.notifier).applyPromo(_promoCtrl.text.trim().toUpperCase());
    if (mounted) {
      setState(() {
        _applyingPromo = false;
        _promoError = error;
      });
    }
  }

  Future<void> _confirmAndPay() async {
    final booking = ref.read(bookingProvider);
    final strings = ref.read(stringsProvider);
    setState(() => _submitting = true);

    try {
      final reservation = await ref.read(reservationsRepoProvider).create(booking.toCreateDto());
      final intentData = await ref.read(paymentsRepoProvider).createIntent(reservation.id);

      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: intentData['clientSecret'] as String,
          merchantDisplayName: 'BlackLabel Car Services',
          style: ThemeMode.dark,
        ),
      );
      await Stripe.instance.presentPaymentSheet();

      if (!mounted) return;
      ref.read(bookingProvider.notifier).reset();
      ref.invalidate(reservationsProvider);
      context.go('/tracking/${reservation.id}');
    } on StripeException catch (e) {
      _showError(e.error.localizedMessage ?? strings.t('payment_not_completed'));
    } catch (e) {
      _showError('${strings.t('something_went_wrong')}: $e');
    } finally {
      if (mounted) setState(() => _submitting = false);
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
    final booking = ref.watch(bookingProvider);
    final price = booking.priceBreakdown;
    final strings = ref.watch(stringsProvider);

    final discountedSubtotal = price != null
        ? (price.subtotal - booking.appliedDiscount).clamp(0, double.infinity)
        : 0.0;
    final displayedTotal = price != null ? discountedSubtotal * price.taxMultiplier : 0.0;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: BLAppBar(title: strings.t('confirm_and_pay')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                children: [
                  // En-tête avec Affichage du Prix Global
                  if (price != null) ...[
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                        decoration: BoxDecoration(
                          color: context.blColors.surfaceAlt,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: context.blColors.accent.withOpacity(0.3),
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.15),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: BLPriceDisplay(
                          amount: displayedTotal,
                          label: strings.t('total_incl_tax'),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],

                  // Section Résumé du Trajet
                  _SectionTitle(title: strings.t('trip_details').toUpperCase()),
                  const SizedBox(height: 10),
                  BLCard(
                    child: Column(
                      children: [
                        _SummaryRow(
                          icon: Icons.my_location_rounded,
                          label: strings.t('pickup'),
                          value: booking.pickupAddress ?? '—',
                        ),
                        if (booking.destinationAddress != null) ...[
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: BLGoldDivider(),
                          ),
                          _SummaryRow(
                            icon: Icons.location_on_rounded,
                            label: strings.t('destination'),
                            value: booking.destinationAddress!,
                          ),
                        ],
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: BLGoldDivider(),
                        ),
                        _SummaryRow(
                          icon: Icons.event_rounded,
                          label: strings.t('when'),
                          value: booking.scheduledAt != null
                              ? '${booking.scheduledAt!.day.toString().padLeft(2, '0')}/${booking.scheduledAt!.month.toString().padLeft(2, '0')}/${booking.scheduledAt!.year} à ${TimeOfDay.fromDateTime(booking.scheduledAt!).format(context)}'
                              : '—',
                        ),
                        if (booking.type == 'hourly_chauffeur') ...[
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: BLGoldDivider(),
                          ),
                          _SummaryRow(
                            icon: Icons.timer_outlined,
                            label: strings.t('duration'),
                            value: '${booking.bookedHours} ${strings.t('hours')}',
                          ),
                        ],
                        if (booking.meetAndGreet) ...[
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: BLGoldDivider(),
                          ),
                          _SummaryRow(
                            icon: Icons.person_pin_rounded,
                            label: strings.t('meet_and_greet'),
                            value: strings.t('included_plus_30'),
                          ),
                        ],
                        if (booking.childSeat) ...[
  const Padding(
    padding: EdgeInsets.symmetric(vertical: 8),
    child: BLGoldDivider(),
  ),
  _SummaryRow(
    icon: Icons.child_friendly_rounded,
    label: strings.t('child_seat'),
    value: strings.t('included'), // or '× 1'
  ),
],
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Section Code Promo
                  _SectionTitle(title: strings.t('promo_code').toUpperCase()),
                  const SizedBox(height: 10),
                  BLCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (booking.promoCode != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: context.blColors.accent.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: context.blColors.accent.withOpacity(0.3),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.local_offer_rounded, color: context.blColors.accent, size: 20),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    booking.promoCode!,
                                    style: BLTextStyles.headingSmall.copyWith(
                                      color: context.blColors.accent,
                                      letterSpacing: 1.1,
                                    ),
                                  ),
                                ),
                                Text(
                                  '-\$${booking.appliedDiscount.toStringAsFixed(2)}',
                                  style: BLTextStyles.labelGold.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                InkWell(
                                  onTap: () {
                                    ref.read(bookingProvider.notifier).clearPromo();
                                    _promoCtrl.clear();
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.all(4),
                                    child: Icon(Icons.close_rounded, size: 18, color: context.blColors.textMuted),
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _promoCtrl,
                                  textCapitalization: TextCapitalization.characters,
                                  style: BLTextStyles.bodyLarge.copyWith(
                                    color: context.blColors.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  decoration: InputDecoration(
                                    hintText: 'WELCOME20',
                                    hintStyle: TextStyle(color: context.blColors.textMuted),
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(
                                        color: context.blColors.textMuted.withOpacity(0.3),
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(color: context.blColors.accent),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              SizedBox(
                                width: 110,
                                child: BLButton(
                                  label: strings.t('apply'),
                                  height: 48,
                                  loading: _applyingPromo,
                                  onTap: _applyingPromo ? null : _applyPromo,
                                ),
                              ),
                            ],
                          ),
                        if (_promoError != null) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(Icons.error_outline_rounded, color: Colors.redAccent, size: 16),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  _promoError!,
                                  style: BLTextStyles.bodySmall.copyWith(color: Colors.redAccent),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Section Détail du Prix
                  if (price != null) ...[
                    const SizedBox(height: 24),
                    _SectionTitle(title: 'DÉTAIL DU TARIF'),
                    const SizedBox(height: 10),
                    BLCard(
                      child: Column(
                        children: [
                          _PriceRow(label: strings.t('base_fare'), value: price.basePrice),
                          if (price.stopsPrice > 0)
                            _PriceRow(label: strings.t('stops'), value: price.stopsPrice),
                          if (price.optionsPrice > 0)
                            _PriceRow(label: strings.t('options'), value: price.optionsPrice),
                          if (booking.appliedDiscount > 0)
                            _PriceRow(
                              label: strings.t('discount'),
                              value: -booking.appliedDiscount,
                              isDiscount: true,
                            ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 10),
                            child: BLGoldDivider(),
                          ),
                          _PriceRow(label: strings.t('subtotal'), value: discountedSubtotal.toDouble()),
                          _PriceRow(
                            label: strings.t('service_and_tax'),
                            value: discountedSubtotal * (price.taxMultiplier - 1),
                          ),
                          const SizedBox(height: 6),
                          _PriceRow(
                            label: strings.t('total'),
                            value: displayedTotal,
                            bold: true,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Bouton Fixe d'Action Principale
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: BLButton(
                label: strings.t('confirm_and_pay'),
                loading: _submitting,
                onTap: _submitting ? null : _confirmAndPay,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// === COMPOSANTS SECONDAIRES ===

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: BLTextStyles.labelLarge.copyWith(
        color: context.blColors.accent,
        fontSize: 11,
        letterSpacing: 1.2,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _SummaryRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: context.blColors.accent),
        const SizedBox(width: 12),
        SizedBox(
          width: 95,
          child: Text(
            label,
            style: BLTextStyles.bodyMedium.copyWith(
              color: context.blColors.textSecondary,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: BLTextStyles.bodyLarge.copyWith(
              color: context.blColors.textPrimary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class _PriceRow extends StatelessWidget {
  final String label;
  final double value;
  final bool bold;
  final bool isDiscount;

  const _PriceRow({
    required this.label,
    required this.value,
    this.bold = false,
    this.isDiscount = false,
  });

  @override
  Widget build(BuildContext context) {
    final style = bold
        ? BLTextStyles.headingSmall.copyWith(
            color: context.blColors.accent,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          )
        : BLTextStyles.bodyMedium.copyWith(
            color: isDiscount ? Colors.greenAccent : context.blColors.textPrimary,
          );

    final sign = value < 0 ? '-' : '';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: style.copyWith(
              color: bold ? context.blColors.textPrimary : null,
            ),
          ),
          Text(
            '$sign\$${value.abs().toStringAsFixed(2)}',
            style: style,
          ),
        ],
      ),
    );
  }
}
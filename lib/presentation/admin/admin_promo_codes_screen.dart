import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/providers.dart';
import '../shared/widgets/bl_components.dart';

class AdminPromoCodesScreen extends ConsumerWidget {
  const AdminPromoCodesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final promoAsync = ref.watch(adminPromoCodesProvider);
    final isWide = MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: isWide ? null : const BLAppBar(title: 'Promo codes', showBack: false),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: BLColors.gold,
        foregroundColor: BLColors.textOnGold,
        icon: const Icon(Icons.add),
        label: const Text('New code'),
        onPressed: () => showDialog<bool>(
          context: context,
          builder: (_) => const _CreatePromoDialog(),
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: BLColors.gold,
          backgroundColor: BLColors.blackCard,
          onRefresh: () async => ref.refresh(adminPromoCodesProvider),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              if (isWide) ...[
                Text('Promo codes', style: BLTextStyles.displayMedium),
                const SizedBox(height: 20),
              ],
              promoAsync.when(
                data: (codes) => Column(
                  children: codes.map((c) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: BLCard(child: Row(children: [
                      Container(
                        width: 40, height: 40,
                        decoration: BoxDecoration(
                          color: BLColors.blackElevated,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.local_offer_outlined, color: BLColors.gold, size: 18),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(c.code, style: BLTextStyles.headingSmall),
                          const SizedBox(height: 3),
                          Text(
                            c.discountType == 'percent'
                                ? '${c.discountValue.toStringAsFixed(0)}% off'
                                : '\$${c.discountValue.toStringAsFixed(0)} off',
                            style: BLTextStyles.bodySmall,
                          ),
                        ]),
                      ),
                      Switch(
                        value: c.isActive,
                        activeColor: BLColors.gold,
                        onChanged: (v) async {
                          await ref.read(promoRepoProvider).setActive(c.id, v);
                          ref.invalidate(adminPromoCodesProvider);
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: BLColors.error, size: 20),
                        onPressed: () async {
                          await ref.read(promoRepoProvider).delete(c.id);
                          ref.invalidate(adminPromoCodesProvider);
                        },
                      ),
                    ])),
                  )).toList(),
                ),
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 80),
                  child: Center(child: CircularProgressIndicator(color: BLColors.gold)),
                ),
                error: (e, _) => Text('Could not load promo codes', style: BLTextStyles.bodyMedium),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CreatePromoDialog extends ConsumerStatefulWidget {
  const _CreatePromoDialog();

  @override
  ConsumerState<_CreatePromoDialog> createState() => _CreatePromoDialogState();
}

class _CreatePromoDialogState extends ConsumerState<_CreatePromoDialog> {
  final _codeCtrl = TextEditingController();
  final _valueCtrl = TextEditingController();
  String _type = 'percent';
  bool _submitting = false;

  @override
  void dispose() {
    _codeCtrl.dispose();
    _valueCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_codeCtrl.text.trim().isEmpty || _valueCtrl.text.trim().isEmpty) return;
    setState(() => _submitting = true);
    try {
      await ref.read(promoRepoProvider).create({
        'code': _codeCtrl.text.trim().toUpperCase(),
        'discountType': _type,
        'discountValue': double.tryParse(_valueCtrl.text) ?? 0,
      });
      ref.invalidate(adminPromoCodesProvider);
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: BLColors.blackCard,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('New promo code', style: BLTextStyles.headingMedium),
          const SizedBox(height: 18),
          BLTextField(label: 'Code', hint: 'WELCOME20', controller: _codeCtrl),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: ChoiceChip(
              label: const Text('Percent'),
              selected: _type == 'percent',
              onSelected: (_) => setState(() => _type = 'percent'),
            )),
            const SizedBox(width: 8),
            Expanded(child: ChoiceChip(
              label: const Text('Flat amount'),
              selected: _type == 'flat',
              onSelected: (_) => setState(() => _type = 'flat'),
            )),
          ]),
          const SizedBox(height: 14),
          BLTextField(
            label: _type == 'percent' ? 'Percent off (0-100)' : 'Amount off (\$)',
            hint: _type == 'percent' ? '20' : '10',
            controller: _valueCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: 20),
          Row(children: [
            Expanded(child: TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel'))),
            const SizedBox(width: 8),
            Expanded(child: BLButton(label: 'Create', loading: _submitting, onTap: _submitting ? null : _submit)),
          ]),
        ]),
      ),
    );
  }
}

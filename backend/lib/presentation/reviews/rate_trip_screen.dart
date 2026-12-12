import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/i18n/app_strings.dart';
import '../../providers/providers.dart';
import '../shared/widgets/bl_components.dart';

class RateTripScreen extends ConsumerStatefulWidget {
  final String reservationId;
  const RateTripScreen({super.key, required this.reservationId});

  @override
  ConsumerState<RateTripScreen> createState() => _RateTripScreenState();
}

class _RateTripScreenState extends ConsumerState<RateTripScreen> {
  int _rating = 5;
  final _commentCtrl = TextEditingController();
  bool _submitting = false;
  bool _submitted = false;

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _submitting = true);
    try {
      await ref.read(reviewsRepoProvider).create(
        reservationId: widget.reservationId,
        rating: _rating,
        comment: _commentCtrl.text.trim().isEmpty ? null : _commentCtrl.text.trim(),
      );

      // Refresh the review + chauffeur rating so the reservation detail
      // screen (and chauffeur profile) reflect the new rating right away.
      ref.invalidate(reviewForReservationProvider(widget.reservationId));

      setState(() => _submitted = true);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not submit your review')),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);

    if (_submitted) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: SafeArea(
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.check_circle_outline, color: BLColors.gold, size: 56),
              const SizedBox(height: 20),
              Text(strings.t('thanks_for_feedback'), style: BLTextStyles.headingMedium),
              const SizedBox(height: 24),
              SizedBox(
                width: 200,
                child: BLButton(label: 'Done', onTap: () => context.pop()),
              ),
            ]),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: BLAppBar(title: strings.t('rate_your_trip')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(children: [
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (i) {
                final starIndex = i + 1;
                return GestureDetector(
                  onTap: () => setState(() => _rating = starIndex),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Icon(
                      starIndex <= _rating ? Icons.star_rounded : Icons.star_border_rounded,
                      color: BLColors.gold, size: 40,
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 32),
            BLTextField(
              label: strings.t('leave_a_comment'),
              hint: '...',
              controller: _commentCtrl,
              maxLines: 4,
            ),
            const SizedBox(height: 28),
            BLButton(
              label: strings.t('submit_review'),
              loading: _submitting,
              onTap: _submitting ? null : _submit,
            ),
          ]),
        ),
      ),
    );
  }
}
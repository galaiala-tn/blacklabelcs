import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../core/i18n/app_strings.dart';
import '../../providers/providers.dart';
import '../shared/widgets/bl_components.dart';

const _dayLabels = {
  'MO': 'Mon', 'TU': 'Tue', 'WE': 'Wed', 'TH': 'Thu',
  'FR': 'Fri', 'SA': 'Sat', 'SU': 'Sun',
};

class RecurringBookingsScreen extends ConsumerWidget {
  const RecurringBookingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recurringAsync = ref.watch(recurringBookingsProvider);
    final strings = ref.watch(stringsProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: BLAppBar(title: strings.t('recurring_bookings')),
      body: SafeArea(
        child: recurringAsync.when(
          data: (list) {
            if (list.isEmpty) {
              return Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.repeat_rounded, size: 40, color: BLColors.textMuted),
                  const SizedBox(height: 12),
                  Text('No recurring bookings yet', style: BLTextStyles.bodyMedium),
                ]),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, i) {
                final rb = list[i];
                return BLCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text(rb.categoryDisplayName ?? '', style: BLTextStyles.headingSmall)),
                    Switch(
                      value: rb.isActive,
                      activeColor: BLColors.gold,
                      onChanged: (v) async {
                        await ref.read(recurringBookingsRepoProvider).setActive(rb.id, v);
                        ref.invalidate(recurringBookingsProvider);
                      },
                    ),
                  ]),
                  const SizedBox(height: 6),
                  Text(rb.pickupAddress, style: BLTextStyles.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                  if (rb.destinationAddress != null) ...[
                    const SizedBox(height: 3),
                    Text(rb.destinationAddress!, style: BLTextStyles.bodySmall,
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                  const SizedBox(height: 10),
                  Wrap(spacing: 6, children: rb.daysOfWeek.map((d) => Chip(
                    label: Text(_dayLabels[d] ?? d, style: BLTextStyles.bodySmall),
                    backgroundColor: BLColors.blackElevated,
                    padding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                  )).toList()),
                  const SizedBox(height: 8),
                  Row(children: [
                    const Icon(Icons.access_time_rounded, size: 14, color: BLColors.textMuted),
                    const SizedBox(width: 6),
                    Text(rb.timeOfDay, style: BLTextStyles.bodySmall),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () async {
                        await ref.read(recurringBookingsRepoProvider).delete(rb.id);
                        ref.invalidate(recurringBookingsProvider);
                      },
                      icon: const Icon(Icons.delete_outline, size: 16, color: BLColors.error),
                      label: Text(strings.t('delete'), style: BLTextStyles.bodySmall.copyWith(color: BLColors.error)),
                    ),
                  ]),
                ]));
              },
            );
          },
          loading: () => const Center(child: CircularProgressIndicator(color: BLColors.gold)),
          error: (e, _) => Center(child: Text('Could not load recurring bookings', style: BLTextStyles.bodyMedium)),
        ),
      ),
    );
  }
}

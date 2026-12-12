import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../core/i18n/app_strings.dart';
import '../../providers/providers.dart';
import '../shared/widgets/bl_components.dart';

const _dayLabels = {
  'MO': 'Mon', 'TU': 'Tue', 'WE': 'Wed', 'TH': 'Thu',
  'FR': 'Fri', 'SA': 'Sat', 'SU': 'Sun',
};

class RecurringConfigScreen extends ConsumerStatefulWidget {
  const RecurringConfigScreen({super.key});

  @override
  ConsumerState<RecurringConfigScreen> createState() => _RecurringConfigScreenState();
}

class _RecurringConfigScreenState extends ConsumerState<RecurringConfigScreen> {
  final Set<String> _selectedDays = {};
  TimeOfDay _time = const TimeOfDay(hour: 8, minute: 0);
  bool _submitting = false;

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked != null) setState(() => _time = picked);
  }

  Future<void> _submit() async {
    if (_selectedDays.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select at least one day')),
      );
      return;
    }

    final booking = ref.read(bookingProvider);
    setState(() => _submitting = true);

    try {
      final timeStr = '${_time.hour.toString().padLeft(2, '0')}:${_time.minute.toString().padLeft(2, '0')}';

      await ref.read(recurringBookingsRepoProvider).create({
        'categoryId': booking.categoryId,
        'type': booking.type,
        'pickupAddress': booking.pickupAddress,
        'pickupLat': booking.pickupLat,
        'pickupLng': booking.pickupLng,
        if (booking.destinationAddress != null) 'destinationAddress': booking.destinationAddress,
        if (booking.destinationLat != null) 'destinationLat': booking.destinationLat,
        if (booking.destinationLng != null) 'destinationLng': booking.destinationLng,
        if (booking.type == 'hourly_chauffeur') 'bookedHours': booking.bookedHours,
        'daysOfWeek': _selectedDays.toList(),
        'timeOfDay': timeStr,
        'meetAndGreet': booking.meetAndGreet,
        if (booking.notesForChauffeur != null) 'notesForChauffeur': booking.notesForChauffeur,
      });

      if (!mounted) return;
      ref.read(bookingProvider.notifier).reset();
      ref.invalidate(recurringBookingsProvider);

      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: BLColors.blackCard,
          title: Text('Recurring booking created', style: BLTextStyles.headingSmall),
          content: Text(
            'Your trip will be booked automatically on the days you selected.',
            style: BLTextStyles.bodyMedium,
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                context.go('/home');
              },
              child: const Text('Done'),
            ),
          ],
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not create the recurring booking')),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: BLAppBar(title: strings.t('recurring_bookings')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(strings.t('days_of_week'), style: BLTextStyles.labelLarge),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8, runSpacing: 8,
              children: _dayLabels.entries.map((e) {
                final selected = _selectedDays.contains(e.key);
                return GestureDetector(
                  onTap: () => setState(() {
                    selected ? _selectedDays.remove(e.key) : _selectedDays.add(e.key);
                  }),
                  child: Container(
                    width: 46, height: 46,
                    decoration: BoxDecoration(
                      color: selected ? BLColors.gold.withAlpha(30) : BLColors.blackCard,
                      shape: BoxShape.circle,
                      border: Border.all(color: selected ? BLColors.gold : BLColors.divider),
                    ),
                    child: Center(
                      child: Text(e.value, style: TextStyle(
                        fontFamily: 'Montserrat', fontSize: 11, fontWeight: FontWeight.w600,
                        color: selected ? BLColors.gold : BLColors.textSecondary,
                      )),
                    ),
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 28),

            Text(strings.t('time'), style: BLTextStyles.labelLarge),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: _pickTime,
              child: BLCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(children: [
                  const Icon(Icons.access_time_rounded, color: BLColors.gold, size: 18),
                  const SizedBox(width: 12),
                  Text(_time.format(context), style: BLTextStyles.bodyLarge),
                ]),
              ),
            ),

            const Spacer(),

            BLButton(label: 'Create recurring booking', loading: _submitting, onTap: _submitting ? null : _submit),
          ]),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_constants.dart';
import '../../core/i18n/app_strings.dart';
import '../../providers/providers.dart';
import '../shared/widgets/bl_components.dart';

// --- PALETTE DE COULEURS BLACK & GOLD LUXE ---
class AppGoldTheme {
  static const Color background = Color(0xFF0C0C0C);       // Noir profond
  static const Color cardBackground = Color(0xFF161616);   // Noir carte
  static const Color cardBorder = Color(0xFF222222);       // Bordure carte subtile
  static const Color elevatedBackground = Color(0xFF1F1F1F); // Fond élevé
  static const Color goldAccent = Color(0xFFD4AF37);       // Or métallisé principal
  static const Color goldMuted = Color(0xFFC5A059);        // Or subtil
  static const Color textPrimary = Color(0xFFEEEEEE);      // Blanc cassé
  static const Color textSecondary = Color(0xFF8E8E93);    // Gris secondaire
  static const Color textMuted = Color(0xFF636366);        // Gris discret
  static const Color error = Color(0xFFE57373);            // Rouge erreur
}

class BookingDetailsScreen extends ConsumerStatefulWidget {
  const BookingDetailsScreen({super.key});

  @override
  ConsumerState<BookingDetailsScreen> createState() => _BookingDetailsScreenState();
}

class _BookingDetailsScreenState extends ConsumerState<BookingDetailsScreen> {
  late final TextEditingController _flightCtrl;
  late final TextEditingController _trainCtrl;
  late final TextEditingController _notesCtrl;

  bool _quoting = false;
  bool _makeRecurring = false;

  @override
  void initState() {
    super.initState();
    final booking = ref.read(bookingProvider);
    _flightCtrl = TextEditingController(text: booking.flightNumber);
    _trainCtrl = TextEditingController(text: booking.trainNumber);
    _notesCtrl = TextEditingController(text: booking.notesForChauffeur);

    Future.microtask(() {
      if (ref.read(bookingProvider).scheduledAt == null) {
        ref.read(bookingProvider.notifier).setScheduledAt(
              DateTime.now().add(const Duration(hours: 1)),
            );
      }
    });
  }

  @override
  void dispose() {
    _flightCtrl.dispose();
    _trainCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final booking = ref.read(bookingProvider);
    final initialDate = booking.scheduledAt ?? DateTime.now().add(const Duration(hours: 1));

    final date = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (ctx, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: AppGoldTheme.goldAccent,
            onPrimary: AppGoldTheme.background,
            surface: AppGoldTheme.cardBackground,
            onSurface: AppGoldTheme.textPrimary,
          ),
        ),
        child: child!,
      ),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initialDate),
      builder: (ctx, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: AppGoldTheme.goldAccent,
            onPrimary: AppGoldTheme.background,
            surface: AppGoldTheme.cardBackground,
            onSurface: AppGoldTheme.textPrimary,
          ),
        ),
        child: child!,
      ),
    );
    if (time == null) return;

    ref.read(bookingProvider.notifier).setScheduledAt(
          DateTime(date.year, date.month, date.day, time.hour, time.minute),
        );
  }

  Future<void> _refreshQuote() async {
    setState(() => _quoting = true);
    await ref.read(bookingProvider.notifier).refreshQuote();
    if (mounted) setState(() => _quoting = false);
  }

  @override
  Widget build(BuildContext context) {
    final booking = ref.watch(bookingProvider);
    final isHourly = booking.type == AppConstants.kHourlyChauffeur;
    final strings = ref.watch(stringsProvider);

    return Scaffold(
      backgroundColor: AppGoldTheme.background,
      appBar: BLAppBar(title: strings.t('trip_details')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            // Timeline de l'Itinéraire
            _SectionTitle(title: strings.t('itinerary').toUpperCase()),
            const SizedBox(height: 10),
            BLCard(
              child: Column(
                children: [
                  _RouteTimelineRow(
                    isFirst: true,
                    isLast: booking.stops.isEmpty && booking.destinationAddress == null,
                    dotColor: AppGoldTheme.goldAccent,
                    title: 'Départ',
                    address: booking.pickupAddress ?? 'Indéterminé',
                  ),
                  for (int i = 0; i < booking.stops.length; i++)
                    _RouteTimelineRow(
                      isFirst: false,
                      isLast: i == booking.stops.length - 1 && booking.destinationAddress == null,
                      dotColor: AppGoldTheme.textMuted,
                      title: 'Arrêt ${i + 1}',
                      address: booking.stops[i]['address'] as String,
                    ),
                  if (booking.destinationAddress != null)
                    _RouteTimelineRow(
                      isFirst: false,
                      isLast: true,
                      dotColor: AppGoldTheme.error,
                      title: 'Arrivée',
                      address: booking.destinationAddress!,
                    ),
                ],
              ),
            ),

            if (!isHourly) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: booking.stops.length >= 5
                      ? null
                      : () => context.push('/book/location?mode=stop'),
                  icon: const Icon(Icons.add_circle_outline_rounded, size: 18, color: AppGoldTheme.goldAccent),
                  label: Text(
                    strings.t('add_intermediate_stop'),
                    style: const TextStyle(
                      color: AppGoldTheme.goldAccent,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],

            const SizedBox(height: 24),

            // Date & Heure
            _SectionTitle(title: strings.t('pickup_date_time').toUpperCase()),
            const SizedBox(height: 10),
            BLCard(
              onTap: _pickDateTime,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppGoldTheme.goldAccent.withOpacity(0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.calendar_today_rounded, color: AppGoldTheme.goldAccent, size: 20),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.t('select_date_time'),
                          style: const TextStyle(
                            color: AppGoldTheme.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          booking.scheduledAt != null
                              ? '${booking.scheduledAt!.day.toString().padLeft(2, '0')}/${booking.scheduledAt!.month.toString().padLeft(2, '0')}/${booking.scheduledAt!.year} à ${TimeOfDay.fromDateTime(booking.scheduledAt!).format(context)}'
                              : 'Non définie',
                          style: const TextStyle(
                            color: AppGoldTheme.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.edit_calendar_rounded, color: AppGoldTheme.textMuted, size: 20),
                ],
              ),
            ),

            // Sélection d'heures pour service horaire
            if (isHourly) ...[
              const SizedBox(height: 24),
              _SectionTitle(title: strings.t('duration_min_hours').toUpperCase()),
              const SizedBox(height: 10),
              _HourStepper(
                hours: booking.bookedHours,
                onChanged: (h) => ref.read(bookingProvider.notifier).setBookedHours(h),
              ),
            ],

            const SizedBox(height: 24),

            // Informations de vol/train & Remarques
            const _SectionTitle(title: 'INFORMATIONS COMPLÉMENTAIRES'),
            const SizedBox(height: 10),
            BLTextField(
              label: strings.t('flight_number_optional'),
              hint: 'ex: AF1234',
              controller: _flightCtrl,
            ),
            const SizedBox(height: 12),
            BLTextField(
              label: strings.t('train_number_optional'),
              hint: 'ex: TGV 8821',
              controller: _trainCtrl,
            ),
            const SizedBox(height: 12),
            BLTextField(
              label: strings.t('notes_for_chauffeur_optional'),
              hint: strings.t('notes_hint'),
              controller: _notesCtrl,
              maxLines: 3,
            ),

            const SizedBox(height: 24),

            // Services & Options
            const _SectionTitle(title: 'OPTIONS & FRÉQUENCE'),
            const SizedBox(height: 10),

            BLCard(
              child: Column(
                children: [
                  _OptionSwitchTile(
                    title: strings.t('meet_and_greet'),
                    description: strings.t('meet_and_greet_desc'),
                    value: booking.meetAndGreet,
                    onChanged: (v) => ref.read(bookingProvider.notifier).setMeetAndGreet(v),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: BLGoldDivider(),
                  ),
                  _OptionSwitchTile(
                    title: strings.t('child_seat'),
                    description: strings.t('child_seat_desc'),
                    value: booking.childSeat ?? false,
                    onChanged: (v) => ref.read(bookingProvider.notifier).setChildSeat(v),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: BLGoldDivider(),
                  ),
                  _OptionSwitchTile(
                    title: strings.t('make_recurring'),
                    description: strings.t('recurring_desc'),
                    value: _makeRecurring,
                    onChanged: (v) => setState(() => _makeRecurring = v),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // Bouton de Validation
            BLButton(
              label: _quoting
                  ? strings.t('calculating')
                  : (_makeRecurring ? strings.t('continue_btn') : strings.t('get_price_continue')),
              loading: _quoting,
              onTap: _quoting
                  ? null
                  : () async {
                      ref.read(bookingProvider.notifier).setExtraInfo(
                            flight: _flightCtrl.text.trim().isEmpty ? null : _flightCtrl.text.trim(),
                            train: _trainCtrl.text.trim().isEmpty ? null : _trainCtrl.text.trim(),
                            notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
                          );

                      if (_makeRecurring) {
                        if (mounted) context.push('/book/recurring-config');
                        return;
                      }

                      await _refreshQuote();
                      if (mounted) context.push('/book/confirm');
                    },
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
      style: const TextStyle(
        color: AppGoldTheme.goldAccent,
        fontSize: 11,
        letterSpacing: 1.2,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _RouteTimelineRow extends StatelessWidget {
  final bool isFirst;
  final bool isLast;
  final Color dotColor;
  final String title;
  final String address;

  const _RouteTimelineRow({
    required this.isFirst,
    required this.isLast,
    required this.dotColor,
    required this.title,
    required this.address,
  });

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                if (!isFirst)
                  Expanded(child: Container(width: 1.5, color: AppGoldTheme.textMuted.withOpacity(0.3)))
                else
                  const SizedBox(height: 8),
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                if (!isLast)
                  Expanded(child: Container(width: 1.5, color: AppGoldTheme.textMuted.withOpacity(0.3)))
                else
                  const SizedBox(height: 8),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title.toUpperCase(),
                    style: const TextStyle(
                      color: AppGoldTheme.textMuted,
                      fontSize: 10,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    address,
                    style: const TextStyle(
                      color: AppGoldTheme.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OptionSwitchTile extends StatelessWidget {
  final String title;
  final String description;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _OptionSwitchTile({
    required this.title,
    required this.description,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppGoldTheme.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: const TextStyle(
                  color: AppGoldTheme.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        Switch(
          value: value,
          activeColor: AppGoldTheme.goldAccent,
          activeTrackColor: AppGoldTheme.goldMuted.withOpacity(0.4),
          inactiveThumbColor: AppGoldTheme.textMuted,
          inactiveTrackColor: AppGoldTheme.elevatedBackground,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _HourStepper extends StatelessWidget {
  final int hours;
  final ValueChanged<int> onChanged;
  const _HourStepper({required this.hours, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return BLCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Durée de mise à disposition',
            style: TextStyle(
              color: AppGoldTheme.textPrimary,
              fontSize: 14,
            ),
          ),
          Row(
            children: [
              IconButton(
                icon: Icon(
                  Icons.remove_circle_outline_rounded,
                  color: hours > 3 ? AppGoldTheme.goldAccent : AppGoldTheme.textMuted,
                ),
                onPressed: hours > 3 ? () => onChanged(hours - 1) : null,
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: AppGoldTheme.elevatedBackground,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$hours h',
                  style: const TextStyle(
                    color: AppGoldTheme.goldAccent,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.add_circle_outline_rounded, color: AppGoldTheme.goldAccent),
                onPressed: () => onChanged(hours + 1),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
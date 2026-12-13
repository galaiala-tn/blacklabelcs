import 'package:blacklabelcs/async_value_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/models.dart';
import '../../providers/providers.dart';
import '../shared/widgets/bl_components.dart';

class AdminReservationsScreen extends ConsumerWidget {
  const AdminReservationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reservationsAsync = ref.watch(adminReservationsProvider);
    final isWide = MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: isWide
          ? null
          : const BLAppBar(title: 'Reservations', showBack: false),
      body: SafeArea(
        child: RefreshIndicator(
          color: BLColors.gold,
          backgroundColor: BLColors.blackCard,
          onRefresh: () async => ref.refresh(adminReservationsProvider),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              if (isWide) ...[
                Text('Reservations', style: BLTextStyles.displayMedium),
                const SizedBox(height: 20),
              ],
              reservationsAsync.when(
                data: (list) => Column(
                  children: list
                      .map((r) => _ReservationRow(reservation: r))
                      .toList(),
                ),
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 80),
                  child: Center(
                    child: CircularProgressIndicator(color: BLColors.gold),
                  ),
                ),
                error: (e, _) => Text(
                  'Could not load reservations',
                  style: BLTextStyles.bodyMedium,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReservationRow extends ConsumerWidget {
  final Reservation reservation;
  const _ReservationRow({required this.reservation});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _showReservationDetails(context, ref),
        child: BLCard(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          reservation.referenceCode,
                          style: BLTextStyles.headingSmall,
                        ),
                        const SizedBox(width: 10),
                        BLStatusBadge(status: reservation.status),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      reservation.pickupAddress,
                      style: BLTextStyles.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${reservation.category?.displayName ?? ''} • \$${reservation.totalPrice.toStringAsFixed(2)}',
                      style: BLTextStyles.bodySmall,
                    ),
                  ],
                ),
              ),
              if (reservation.status == 'confirmed')
                TextButton(
                  onPressed: () => _showAssignDialog(context, ref),
                  child: const Text('Assign'),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAssignDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (_) => _AssignChauffeurDialog(reservationId: reservation.id),
    );
  }

  void _showReservationDetails(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: BLColors.blackCard,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _ReservationDetailsSheet(reservation: reservation),
    );
  }
}

class _ReservationDetailsSheet extends ConsumerWidget {
  const _ReservationDetailsSheet({required this.reservation});

  final Reservation reservation;

  String _formatDate(DateTime dt) {
    final d = dt.toLocal();
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final hh = d.hour.toString().padLeft(2, '0');
    final min = d.minute.toString().padLeft(2, '0');
    return '$dd/$mm/${d.year} • $hh:$min';
  }

  String _money(double v) => '\$${v.toStringAsFixed(2)}';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = reservation;

    final customersAsync = ref.watch(adminCustomersProvider);
    final chauffeursAsync = ref.watch(adminChauffeursProvider);

    String? customerName;
    final customersList = customersAsync.valueOrNull;
    if (customersList != null) {
      final match = customersList.where((c) => c['id'] == r.customerId);
      if (match.isNotEmpty) {
        final profile = match.first['profiles'] as Map<String, dynamic>? ?? {};
        customerName = profile['full_name'] as String?;
      }
    }

    String? chauffeurName;
    if (r.chauffeurId != null) {
      final chauffeursList = chauffeursAsync.valueOrNull;
      if (chauffeursList != null) {
        final match = chauffeursList.where((c) => c['id'] == r.chauffeurId);
        if (match.isNotEmpty) {
          final profile =
              match.first['profiles'] as Map<String, dynamic>? ?? {};
          chauffeurName = profile['full_name'] as String?;
        }
      }
    }

    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) => SafeArea(
        top: false,
        child: ListView(
          controller: scrollController,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 18),
                decoration: BoxDecoration(
                  color: BLColors.blackElevated,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    r.referenceCode,
                    style: BLTextStyles.headingSmall,
                  ),
                ),
                BLStatusBadge(status: r.status),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              r.type == 'hourly_chauffeur'
                  ? 'Hourly chauffeur'
                  : 'One-way transfer',
              style: BLTextStyles.bodySmall.copyWith(
                color: BLColors.textPrimary.withOpacity(0.6),
              ),
            ),

            const _SectionLabel('Trip'),
            _DetailRow(
              icon: Icons.schedule_outlined,
              label: 'Scheduled',
              value: _formatDate(r.scheduledAt),
            ),
            _DetailRow(
              icon: Icons.trip_origin,
              label: 'Pickup',
              value: r.pickupAddress,
            ),
            if (r.destinationAddress != null)
              _DetailRow(
                icon: Icons.flag_outlined,
                label: 'Destination',
                value: r.destinationAddress!,
              ),
            if (r.stops.isNotEmpty)
              for (final s in r.stops)
                _DetailRow(
                  icon: Icons.location_on_outlined,
                  label: 'Stop ${s.orderIndex + 1}',
                  value: s.address,
                ),
            if (r.bookedHours != null)
              _DetailRow(
                icon: Icons.timer_outlined,
                label: 'Booked hours',
                value: '${r.bookedHours} h',
              ),
            if (r.distanceKm != null)
              _DetailRow(
                icon: Icons.route_outlined,
                label: 'Distance',
                value: '${r.distanceKm!.toStringAsFixed(1)} km',
              ),
            if (r.durationMinutes != null)
              _DetailRow(
                icon: Icons.hourglass_bottom_outlined,
                label: 'Duration',
                value: '${r.durationMinutes} min',
              ),
            if (r.flightNumber != null)
              _DetailRow(
                icon: Icons.flight_outlined,
                label: 'Flight number',
                value: r.flightNumber!,
              ),
            if (r.trainNumber != null)
              _DetailRow(
                icon: Icons.train_outlined,
                label: 'Train number',
                value: r.trainNumber!,
              ),
            _DetailRow(
              icon: Icons.handshake_outlined,
              label: 'Meet & greet',
              value: r.meetAndGreet ? 'Yes' : 'No',
            ),
            if (r.notesForChauffeur != null && r.notesForChauffeur!.isNotEmpty)
              _DetailRow(
                icon: Icons.notes_outlined,
                label: 'Notes for chauffeur',
                value: r.notesForChauffeur!,
              ),

            const _SectionLabel('Vehicle category'),
            _DetailRow(
              icon: Icons.directions_car_outlined,
              label: 'Category',
              value: r.category?.displayName ?? 'Not specified',
            ),
            if (r.category != null)
              _DetailRow(
                icon: Icons.groups_outlined,
                label: 'Capacity',
                value:
                    '${r.category!.passengerCapacity} passengers • ${r.category!.luggageCapacity} bags',
              ),

            const _SectionLabel('Pricing'),
            _DetailRow(
              icon: Icons.attach_money,
              label: 'Base price',
              value: _money(r.basePrice),
            ),
            if (r.stopsPrice > 0)
              _DetailRow(
                icon: Icons.add_location_alt_outlined,
                label: 'Stops price',
                value: _money(r.stopsPrice),
              ),
            if (r.optionsPrice > 0)
              _DetailRow(
                icon: Icons.tune,
                label: 'Options price',
                value: _money(r.optionsPrice),
              ),
            _DetailRow(
              icon: Icons.receipt_long_outlined,
              label: 'Subtotal',
              value: _money(r.subtotal),
            ),
            _DetailRow(
              icon: Icons.percent_outlined,
              label: 'Tax multiplier',
              value: r.taxMultiplierApplied.toStringAsFixed(2),
            ),
            if (r.discountAmount > 0)
              _DetailRow(
                icon: Icons.discount_outlined,
                label: 'Discount',
                value: '-${_money(r.discountAmount)}',
              ),
            _DetailRow(
              icon: Icons.payments_outlined,
              label: 'Total price',
              value: _money(r.totalPrice),
            ),

            const _SectionLabel('Reference'),
            _DetailRow(
              icon: Icons.confirmation_number_outlined,
              label: 'Reservation ID',
              value: r.id,
            ),
            _DetailRow(
              icon: Icons.person_outline,
              label: 'Customer',
              value: (customerName != null && customerName.isNotEmpty)
                  ? '$customerName  •  ${r.customerId}'
                  : r.customerId,
            ),
            if (r.chauffeurId != null)
              _DetailRow(
                icon: Icons.badge_outlined,
                label: 'Chauffeur',
                value: (chauffeurName != null && chauffeurName.isNotEmpty)
                    ? '$chauffeurName  •  ${r.chauffeurId}'
                    : r.chauffeurId!,
              ),
            if (r.vehicleId != null)
              _DetailRow(
                icon: Icons.directions_car_filled_outlined,
                label: 'Vehicle ID',
                value: r.vehicleId!,
              ),
            _DetailRow(
              icon: Icons.event_note_outlined,
              label: 'Created',
              value: _formatDate(r.createdAt),
            ),

            if (r.status == 'confirmed') ...[
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: BLColors.gold,
                    foregroundColor: BLColors.textOnGold,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  icon: const Icon(Icons.person_add_alt_1_outlined),
                  label: const Text('Assign chauffeur'),
                  onPressed: () {
                    Navigator.of(context).pop();
                    showDialog(
                      context: context,
                      builder: (_) =>
                          _AssignChauffeurDialog(reservationId: r.id),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 6),
      child: Text(
        text.toUpperCase(),
        style: BLTextStyles.bodySmall.copyWith(
          color: BLColors.gold,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: BLColors.gold),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: BLTextStyles.bodySmall.copyWith(
                    color: BLColors.textPrimary.withOpacity(0.5),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: BLTextStyles.bodyMedium.copyWith(
                    color: BLColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AssignChauffeurDialog extends ConsumerStatefulWidget {
  final String reservationId;
  const _AssignChauffeurDialog({required this.reservationId});

  @override
  ConsumerState<_AssignChauffeurDialog> createState() =>
      _AssignChauffeurDialogState();
}

class _AssignChauffeurDialogState
    extends ConsumerState<_AssignChauffeurDialog> {
  String? _selectedChauffeurId;
  bool _submitting = false;

  @override
  Widget build(BuildContext context) {
    final chauffeursAsync = ref.watch(adminChauffeursProvider);

    return Dialog(
      backgroundColor: BLColors.blackCard,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Assign chauffeur', style: BLTextStyles.headingMedium),
            const SizedBox(height: 16),
            chauffeursAsync.when(
              data: (chauffeurs) => SizedBox(
                width: 320,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: chauffeurs.map((c) {
                    final id = c['id'] as String;
                    final name =
                        (c['profiles']
                            as Map<String, dynamic>?)?['full_name'] ??
                        id;
                    final status = c['status'] as String? ?? 'offline';
                    return RadioListTile<String>(
                      value: id,
                      groupValue: _selectedChauffeurId,
                      onChanged: (v) =>
                          setState(() => _selectedChauffeurId = v),
                      activeColor: BLColors.gold,
                      title: Text(name, style: BLTextStyles.bodyLarge),
                      subtitle: Text(status, style: BLTextStyles.bodySmall),
                    );
                  }).toList(),
                ),
              ),
              loading: () => const Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(color: BLColors.gold),
              ),
              error: (e, _) => Text(
                'Could not load chauffeurs',
                style: BLTextStyles.bodyMedium,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: BLButton(
                    label: 'Assign',
                    loading: _submitting,
                    onTap: _selectedChauffeurId == null
                        ? null
                        : () async {
                            setState(() => _submitting = true);
                            try {
                              await ref
                                  .read(adminRepoProvider)
                                  .assignChauffeur(
                                    widget.reservationId,
                                    _selectedChauffeurId!,
                                  );
                              ref.invalidate(adminReservationsProvider);
                              if (context.mounted) Navigator.of(context).pop();
                            } catch (_) {
                              setState(() => _submitting = false);
                            }
                          },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

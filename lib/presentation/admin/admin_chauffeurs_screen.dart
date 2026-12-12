import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/providers.dart';
import '../shared/widgets/bl_components.dart';
import 'create_user_dialog.dart';

class AdminChauffeursScreen extends ConsumerWidget {
  const AdminChauffeursScreen({super.key});

  static const _statuses = ['offline', 'available', 'busy'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chauffeursAsync = ref.watch(adminChauffeursProvider);
    final isWide = MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: isWide ? null : const BLAppBar(title: 'Chauffeurs', showBack: false),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: BLColors.gold,
        foregroundColor: BLColors.textOnGold,
        icon: const Icon(Icons.add),
        label: const Text('New chauffeur'),
        onPressed: () => showDialog<bool>(
          context: context,
          builder: (_) => const CreateUserDialog(lockedRole: 'chauffeur'),
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: BLColors.gold,
          backgroundColor: BLColors.blackCard,
          onRefresh: () async => ref.refresh(adminChauffeursProvider),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              if (isWide) ...[
                Text('Chauffeurs', style: BLTextStyles.displayMedium),
                const SizedBox(height: 20),
              ],
              chauffeursAsync.when(
                data: (chauffeurs) => Column(
                  children: chauffeurs.map((c) {
                    final profile = c['profiles'] as Map<String, dynamic>? ?? {};
                    final rawVehicle = c['vehicles'];
                    Map<String, dynamic>? vehicle;
                    if (rawVehicle is Map<String, dynamic>) {
                      vehicle = rawVehicle;
                    } else if (rawVehicle is List && rawVehicle.isNotEmpty) {
                      vehicle = rawVehicle.first as Map<String, dynamic>?;
                    }
                    final id = c['id'] as String;
                    final status = c['status'] as String? ?? 'offline';

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _showChauffeurDetails(context, ref, c, profile, vehicle),
                        child: BLCard(
                        child: Row(children: [
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: BLColors.blackElevated,
                            child: Text(
                              (profile['full_name'] as String? ?? '?').isNotEmpty
                                  ? (profile['full_name'] as String)[0].toUpperCase() : '?',
                              style: BLTextStyles.labelGold,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Row(children: [
                                Flexible(
                                  child: Text(profile['full_name'] as String? ?? '—',
                                      style: BLTextStyles.headingSmall, overflow: TextOverflow.ellipsis),
                                ),
                                const SizedBox(width: 8),
                                _VerificationBadge(status: c['verification_status'] as String? ?? 'pending'),
                              ]),
                              const SizedBox(height: 3),
                              Text(
                                vehicle != null
                                    ? '${vehicle['make']} ${vehicle['model']} • ${vehicle['plate_number']}'
                                    : 'No vehicle assigned',
                                style: BLTextStyles.bodySmall,
                              ),
                            ]),
                          ),
                          const SizedBox(width: 10),
                          DropdownButton<String>(
                            value: status,
                            dropdownColor: BLColors.blackElevated,
                            underline: const SizedBox(),
                            style: BLTextStyles.bodyMedium.copyWith(color: BLColors.textPrimary),
                            items: _statuses.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                            onChanged: (v) async {
                              if (v == null) return;
                              await ref.read(adminRepoProvider).updateChauffeur(id, status: v);
                              ref.invalidate(adminChauffeursProvider);
                            },
                          ),
                        ]),
                      ),
                    ),
                  );
                  }).toList(),
                ),
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 80),
                  child: Center(child: CircularProgressIndicator(color: BLColors.gold)),
                ),
                error: (e, _) => Text('Could not load chauffeurs', style: BLTextStyles.bodyMedium),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void _showChauffeurDetails(
  BuildContext context,
  WidgetRef ref,
  Map<String, dynamic> chauffeur,
  Map<String, dynamic> profile,
  Map<String, dynamic>? vehicle,
) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: BLColors.blackCard,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _ChauffeurDetailsSheet(chauffeur: chauffeur, profile: profile, vehicle: vehicle),
  );
}

class _VerificationBadge extends StatelessWidget {
  const _VerificationBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    late final String emoji;
    late final String label;
    late final Color color;

    switch (status) {
      case 'approved':
        emoji = '🟢';
        label = 'Approved';
        color = Colors.green;
        break;
      case 'rejected':
        emoji = '🔴';
        label = 'Rejected';
        color = Colors.redAccent;
        break;
      case 'pending':
      default:
        emoji = '🟡';
        label = 'Pending review';
        color = Colors.amber;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Text(
        '$emoji $label',
        style: BLTextStyles.bodySmall.copyWith(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _RejectDialog extends StatefulWidget {
  const _RejectDialog({this.chauffeurName});

  final String? chauffeurName;

  @override
  State<_RejectDialog> createState() => _RejectDialogState();
}

class _RejectDialogState extends State<_RejectDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: BLColors.blackCard,
      title: Text(
        widget.chauffeurName != null ? 'Reject ${widget.chauffeurName}?' : 'Reject chauffeur?',
        style: BLTextStyles.headingSmall,
      ),
      content: TextField(
        controller: _controller,
        maxLines: 3,
        style: BLTextStyles.bodyMedium,
        decoration: const InputDecoration(
          hintText: 'Reason (optional)',
          border: OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: const Text('Reject'),
        ),
      ],
    );
  }
}

class _ChauffeurDetailsSheet extends ConsumerWidget {
  const _ChauffeurDetailsSheet({required this.chauffeur, required this.profile, required this.vehicle});

  final Map<String, dynamic> chauffeur;
  final Map<String, dynamic> profile;
  final Map<String, dynamic>? vehicle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = chauffeur['id'] as String;
    final verificationStatus = chauffeur['verification_status'] as String? ?? 'pending';
    final fullName = profile['full_name'] as String? ?? '—';

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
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
            Row(children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: BLColors.blackElevated,
                child: Text(
                  fullName.isNotEmpty ? fullName[0].toUpperCase() : '?',
                  style: BLTextStyles.labelGold,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(fullName, style: BLTextStyles.headingSmall),
                  const SizedBox(height: 4),
                  _VerificationBadge(status: verificationStatus),
                ]),
              ),
            ]),
            const SizedBox(height: 20),
            _DetailRow(
              icon: Icons.email_outlined,
              label: 'Email',
              value: profile['email'] as String? ?? 'Not provided',
            ),
            _DetailRow(
              icon: Icons.phone_outlined,
              label: 'Phone',
              value: profile['phone'] as String? ?? 'Not provided',
            ),
            _DetailRow(
              icon: Icons.badge_outlined,
              label: 'License number',
              value: chauffeur['license_number'] as String? ?? 'Not provided',
            ),
            _VehiclePicker(chauffeurId: id, currentVehicleId: chauffeur['vehicle_id'] as String?),
            if (verificationStatus == 'pending') ...[
              const SizedBox(height: 22),
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.redAccent,
                      side: const BorderSide(color: Colors.redAccent),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    icon: const Icon(Icons.cancel_outlined),
                    label: const Text('Reject'),
                    onPressed: () async {
                      final reason = await showDialog<String>(
                        context: context,
                        builder: (_) => _RejectDialog(chauffeurName: fullName),
                      );
                      if (reason == null) return; // dialog cancelled
                      await ref.read(adminRepoProvider).verifyChauffeur(
                            id,
                            status: 'rejected',
                            notes: reason.isEmpty ? null : reason,
                          );
                      ref.invalidate(adminChauffeursProvider);
                      ref.invalidate(adminPendingVerificationsProvider);
                      if (context.mounted) Navigator.of(context).pop();
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.green,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    icon: const Icon(Icons.check_circle_outline),
                    label: const Text('Approve'),
                    onPressed: () async {
                      await ref.read(adminRepoProvider).verifyChauffeur(id, status: 'approved');
                      ref.invalidate(adminChauffeursProvider);
                      ref.invalidate(adminPendingVerificationsProvider);
                      if (context.mounted) Navigator.of(context).pop();
                    },
                  ),
                ),
              ]),
            ],
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 18, color: BLColors.gold),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: BLTextStyles.bodySmall.copyWith(color: BLColors.textPrimary.withOpacity(0.5))),
            const SizedBox(height: 2),
            Text(value, style: BLTextStyles.bodyMedium.copyWith(color: BLColors.textPrimary)),
          ]),
        ),
      ]),
    );
  }
}

class _VehiclePicker extends ConsumerWidget {
  const _VehiclePicker({required this.chauffeurId, required this.currentVehicleId});

  final String chauffeurId;
  final String? currentVehicleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vehiclesAsync = ref.watch(adminVehiclesProvider);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.directions_car_outlined, size: 18, color: BLColors.gold),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Vehicle', style: BLTextStyles.bodySmall.copyWith(color: BLColors.textPrimary.withOpacity(0.5))),
            const SizedBox(height: 4),
            vehiclesAsync.when(
              data: (vehicles) => DropdownButton<String>(
                value: currentVehicleId,
                isExpanded: true,
                hint: const Text('No vehicle assigned'),
                dropdownColor: BLColors.blackElevated,
                underline: const SizedBox(),
                style: BLTextStyles.bodyMedium.copyWith(color: BLColors.textPrimary),
                items: vehicles
                    .map((v) => DropdownMenuItem(
                          value: v.id,
                          child: Text('${v.make} ${v.model} • ${v.plateNumber}', overflow: TextOverflow.ellipsis),
                        ))
                    .toList(),
                onChanged: (vehicleId) async {
                  if (vehicleId == null) return;
                  await ref.read(adminRepoProvider).updateChauffeur(chauffeurId, vehicleId: vehicleId);
                  ref.invalidate(adminChauffeursProvider);
                },
              ),
              loading: () => const SizedBox(
                height: 20, width: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              error: (_, __) => Text('Could not load vehicles', style: BLTextStyles.bodyMedium),
            ),
          ]),
        ),
      ]),
    );
  }
}
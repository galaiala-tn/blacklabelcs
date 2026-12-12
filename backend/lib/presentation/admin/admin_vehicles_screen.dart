import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/models.dart';
import '../../providers/providers.dart';
import '../shared/widgets/bl_components.dart';

class AdminVehiclesScreen extends ConsumerWidget {
  const AdminVehiclesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vehiclesAsync = ref.watch(adminVehiclesProvider);
    final categoriesAsync = ref.watch(categoriesProvider);
    final isWide = MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: isWide ? null : const BLAppBar(title: 'Vehicles', showBack: false),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: BLColors.gold,
        foregroundColor: BLColors.textOnGold,
        icon: const Icon(Icons.add),
        label: const Text('New vehicle'),
        onPressed: () => showDialog<bool>(
          context: context,
          builder: (_) => const _CreateVehicleDialog(),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            if (isWide) ...[
              Text('Vehicles & Pricing', style: BLTextStyles.displayMedium),
              const SizedBox(height: 20),
            ],

            Text('Vehicle categories & rates', style: BLTextStyles.headingSmall),
            const SizedBox(height: 12),
            categoriesAsync.when(
              data: (categories) => Column(
                children: categories.map((c) => _CategoryEditor(category: c)).toList(),
              ),
              loading: () => const Center(child: CircularProgressIndicator(color: BLColors.gold)),
              error: (e, _) => Text('Could not load categories', style: BLTextStyles.bodyMedium),
            ),

            const SizedBox(height: 28),

            Text('Fleet', style: BLTextStyles.headingSmall),
            const SizedBox(height: 12),
            vehiclesAsync.when(
              data: (vehicles) => Column(
                children: vehicles.map((v) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _showVehicleDetails(context, ref, v),
                    child: BLCard(
                    child: Row(children: [
                      Container(
                        width: 44, height: 44,
                        decoration: BoxDecoration(
                          color: BLColors.blackElevated,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.directions_car_filled_rounded, color: BLColors.gold, size: 20),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${v.make} ${v.model}', style: BLTextStyles.headingSmall),
                          const SizedBox(height: 3),
                          Text('${v.plateNumber} • ${v.categoryDisplayName ?? ''}', style: BLTextStyles.bodySmall),
                        ]),
                      ),
                    ]),
                  ),
                  ),
                )).toList(),
              ),
              loading: () => const Center(child: CircularProgressIndicator(color: BLColors.gold)),
              error: (e, _) => Text('Could not load vehicles', style: BLTextStyles.bodyMedium),
            ),
          ],
        ),
      ),
    );
  }
}

void _showVehicleDetails(BuildContext context, WidgetRef ref, Vehicle vehicle) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: BLColors.blackCard,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _VehicleDetailsSheet(vehicle: vehicle),
  );
}

class _VehicleDetailsSheet extends ConsumerStatefulWidget {
  const _VehicleDetailsSheet({required this.vehicle});

  final Vehicle vehicle;

  @override
  ConsumerState<_VehicleDetailsSheet> createState() => _VehicleDetailsSheetState();
}

class _VehicleDetailsSheetState extends ConsumerState<_VehicleDetailsSheet> {
  bool _deleting = false;

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: BLColors.blackCard,
        title: Text('Remove ${widget.vehicle.make} ${widget.vehicle.model}?', style: BLTextStyles.headingSmall),
        content: Text('This vehicle will be removed from the fleet.', style: BLTextStyles.bodyMedium),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _deleting = true);
    try {
      await ref.read(adminRepoProvider).deleteVehicle(widget.vehicle.id);
      ref.invalidate(adminVehiclesProvider);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not remove vehicle')),
        );
      }
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.vehicle;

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
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: BLColors.blackElevated,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.directions_car_filled_rounded, color: BLColors.gold, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text('${v.make} ${v.model}', style: BLTextStyles.headingSmall),
              ),
            ]),
            const SizedBox(height: 20),
            _VehicleDetailRow(icon: Icons.directions_car_outlined, label: 'Plate number', value: v.plateNumber),
            _VehicleDetailRow(icon: Icons.category_outlined, label: 'Category', value: v.categoryDisplayName ?? 'Not set'),
            _VehicleDetailRow(icon: Icons.calendar_today_outlined, label: 'Year', value: v.year?.toString() ?? 'Not provided'),
            _VehicleDetailRow(icon: Icons.palette_outlined, label: 'Color', value: v.color ?? 'Not provided'),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.redAccent,
                  side: const BorderSide(color: Colors.redAccent),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: _deleting
                    ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.delete_outline),
                label: const Text('Remove vehicle'),
                onPressed: _deleting ? null : _delete,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VehicleDetailRow extends StatelessWidget {
  const _VehicleDetailRow({required this.icon, required this.label, required this.value});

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

class _CategoryEditor extends ConsumerStatefulWidget {
  final VehicleCategory category;
  const _CategoryEditor({required this.category});

  @override
  ConsumerState<_CategoryEditor> createState() => _CategoryEditorState();
}

class _CategoryEditorState extends ConsumerState<_CategoryEditor> {
  late final TextEditingController _minPriceCtrl;
  late final TextEditingController _hourlyCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _minPriceCtrl = TextEditingController(text: widget.category.minPriceOneWay.toStringAsFixed(2));
    _hourlyCtrl   = TextEditingController(text: widget.category.hourlyRate.toStringAsFixed(2));
  }

  @override
  void dispose() {
    _minPriceCtrl.dispose();
    _hourlyCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref.read(adminRepoProvider).updateCategory(widget.category.id, {
        'minPriceOneWay': double.tryParse(_minPriceCtrl.text) ?? widget.category.minPriceOneWay,
        'hourlyRate': double.tryParse(_hourlyCtrl.text) ?? widget.category.hourlyRate,
      });
      ref.invalidate(categoriesProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${widget.category.displayName} rates updated')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: BLCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(widget.category.displayName, style: BLTextStyles.headingSmall),
        const SizedBox(height: 4),
        Text(
          'Stop rate range: \$${widget.category.stopRateMinPerKm}–\$${widget.category.stopRateMaxPerKm}/km '
          '(edit via database — not exposed here)',
          style: BLTextStyles.bodySmall,
        ),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: BLTextField(
            label: 'Min price (one way)', controller: _minPriceCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          )),
          const SizedBox(width: 12),
          Expanded(child: BLTextField(
            label: 'Hourly rate', controller: _hourlyCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          )),
        ]),
        const SizedBox(height: 14),
        SizedBox(
          width: 140,
          child: BLButton(label: 'Save', height: 40, loading: _saving, onTap: _saving ? null : _save),
        ),
      ])),
    );
  }
}

class _CreateVehicleDialog extends ConsumerStatefulWidget {
  const _CreateVehicleDialog();

  @override
  ConsumerState<_CreateVehicleDialog> createState() => _CreateVehicleDialogState();
}

class _CreateVehicleDialogState extends ConsumerState<_CreateVehicleDialog> {
  final _makeCtrl = TextEditingController();
  final _modelCtrl = TextEditingController();
  final _plateCtrl = TextEditingController();
  final _yearCtrl = TextEditingController();
  final _colorCtrl = TextEditingController();
  final _photoUrlCtrl = TextEditingController();

  String? _categoryId;
  String? _chauffeurId;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _makeCtrl.dispose();
    _modelCtrl.dispose();
    _plateCtrl.dispose();
    _yearCtrl.dispose();
    _colorCtrl.dispose();
    _photoUrlCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_categoryId == null) {
      setState(() => _error = 'Select a category');
      return;
    }
    if (_makeCtrl.text.trim().isEmpty || _modelCtrl.text.trim().isEmpty || _plateCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Make, model and plate number are required');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(adminRepoProvider).createVehicle({
        'categoryId': _categoryId,
        if (_chauffeurId != null) 'chauffeurId': _chauffeurId,
        'make': _makeCtrl.text.trim(),
        'model': _modelCtrl.text.trim(),
        'plateNumber': _plateCtrl.text.trim(),
        if (_yearCtrl.text.trim().isNotEmpty) 'year': int.tryParse(_yearCtrl.text.trim()),
        if (_colorCtrl.text.trim().isNotEmpty) 'color': _colorCtrl.text.trim(),
        if (_photoUrlCtrl.text.trim().isNotEmpty) 'photoUrl': _photoUrlCtrl.text.trim(),
      });
      ref.invalidate(adminVehiclesProvider);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      setState(() => _error = 'Could not create vehicle');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesProvider);
    final chauffeursAsync = ref.watch(adminChauffeursProvider);

    return AlertDialog(
      backgroundColor: BLColors.blackCard,
      title: Text('New vehicle', style: BLTextStyles.headingSmall),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            categoriesAsync.when(
              data: (categories) => DropdownButtonFormField<String>(
                value: _categoryId,
                isExpanded: true,
                dropdownColor: BLColors.blackElevated,
                decoration: const InputDecoration(labelText: 'Category'),
                style: BLTextStyles.bodyMedium.copyWith(color: BLColors.textPrimary),
                items: categories
                    .map((c) => DropdownMenuItem(value: c.id, child: Text(c.displayName)))
                    .toList(),
                onChanged: (v) => setState(() => _categoryId = v),
              ),
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: LinearProgressIndicator(color: BLColors.gold),
              ),
              error: (_, __) => Text('Could not load categories', style: BLTextStyles.bodyMedium),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: BLTextField(label: 'Make', controller: _makeCtrl)),
              const SizedBox(width: 12),
              Expanded(child: BLTextField(label: 'Model', controller: _modelCtrl)),
            ]),
            const SizedBox(height: 12),
            BLTextField(label: 'Plate number', controller: _plateCtrl),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: BLTextField(
                label: 'Year (optional)', controller: _yearCtrl,
                keyboardType: TextInputType.number,
              )),
              const SizedBox(width: 12),
              Expanded(child: BLTextField(label: 'Color (optional)', controller: _colorCtrl)),
            ]),
            const SizedBox(height: 12),
            BLTextField(label: 'Photo URL (optional)', controller: _photoUrlCtrl),
            const SizedBox(height: 12),
            chauffeursAsync.when(
              data: (chauffeurs) => DropdownButtonFormField<String>(
                value: _chauffeurId,
                isExpanded: true,
                dropdownColor: BLColors.blackElevated,
                decoration: const InputDecoration(labelText: 'Assign to chauffeur (optional)'),
                style: BLTextStyles.bodyMedium.copyWith(color: BLColors.textPrimary),
                items: chauffeurs.map((c) {
                  final profile = c['profiles'] as Map<String, dynamic>? ?? {};
                  return DropdownMenuItem(
                    value: c['id'] as String,
                    child: Text(profile['full_name'] as String? ?? 'Unnamed', overflow: TextOverflow.ellipsis),
                  );
                }).toList(),
                onChanged: (v) => setState(() => _chauffeurId = v),
              ),
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: BLTextStyles.bodySmall.copyWith(color: Colors.redAccent)),
            ],
          ]),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Create'),
        ),
      ],
    );
  }
}
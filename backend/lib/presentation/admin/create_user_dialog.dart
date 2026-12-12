import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/providers.dart';
import '../shared/widgets/bl_components.dart';

/// Admin-only account creation. This is the ONLY way to create an 'admin'
/// account — public self-registration never allows that role.
class CreateUserDialog extends ConsumerStatefulWidget {
  /// Preselects a role and hides the role picker when set (e.g. opened
  /// from the Chauffeurs screen -> always creates a chauffeur).
  final String? lockedRole;

  const CreateUserDialog({super.key, this.lockedRole});

  @override
  ConsumerState<CreateUserDialog> createState() => _CreateUserDialogState();
}

class _CreateUserDialogState extends ConsumerState<CreateUserDialog> {
  final _formKey     = GlobalKey<FormState>();
  final _nameCtrl     = TextEditingController();
  final _emailCtrl    = TextEditingController();
  final _phoneCtrl    = TextEditingController();
  final _passCtrl     = TextEditingController();
  final _licenseCtrl  = TextEditingController();
  late String _role;
  bool _submitting = false;
  String? _error;

  static const _roles = ['chauffeur', 'admin'];

  @override
  void initState() {
    super.initState();
    _role = widget.lockedRole ?? 'chauffeur';
  }

  @override
  void dispose() {
    _nameCtrl.dispose(); _emailCtrl.dispose(); _phoneCtrl.dispose();
    _passCtrl.dispose(); _licenseCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _submitting = true; _error = null; });

    try {
      await ref.read(adminRepoProvider).createUser(
        email: _emailCtrl.text.trim(),
        password: _passCtrl.text,
        fullName: _nameCtrl.text.trim(),
        phone: _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
        role: _role,
        licenseNumber: _role == 'chauffeur' ? _licenseCtrl.text.trim() : null,
      );

      if (_role == 'chauffeur') {
        ref.invalidate(adminChauffeursProvider);
      }

      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      setState(() => _error = 'Could not create account. Check the details and try again.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: BLColors.blackCard,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Create account', style: BLTextStyles.headingMedium),
                const SizedBox(height: 4),
                Text(
                  widget.lockedRole == null
                      ? 'Only admins can create chauffeur or admin accounts directly.'
                      : 'New chauffeur account.',
                  style: BLTextStyles.bodySmall,
                ),
                const SizedBox(height: 20),

                if (widget.lockedRole == null) ...[
                  Text('Role', style: BLTextStyles.labelLarge),
                  const SizedBox(height: 8),
                  Row(children: _roles.map((r) => Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(r == 'admin' ? 'Admin' : 'Chauffeur'),
                        selected: _role == r,
                        onSelected: (_) => setState(() => _role = r),
                        selectedColor: BLColors.gold.withAlpha(40),
                        labelStyle: BLTextStyles.bodyMedium.copyWith(
                          color: _role == r ? BLColors.gold : BLColors.textSecondary,
                        ),
                      ),
                    ),
                  )).toList()),
                  const SizedBox(height: 18),
                ],

                BLTextField(
                  label: 'Full name', controller: _nameCtrl,
                  validator: (v) => (v == null || v.length < 2) ? 'Required' : null,
                ),
                const SizedBox(height: 14),
                BLTextField(
                  label: 'Email', controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) => (v == null || !v.contains('@')) ? 'Enter a valid email' : null,
                ),
                const SizedBox(height: 14),
                BLTextField(
                  label: 'Phone (optional)', controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                ),
                if (_role == 'chauffeur') ...[
                  const SizedBox(height: 14),
                  BLTextField(
                    label: "Driver's license number", controller: _licenseCtrl,
                    validator: (v) => (_role == 'chauffeur' && (v == null || v.trim().isEmpty))
                        ? 'Required for chauffeurs' : null,
                  ),
                ],
                const SizedBox(height: 14),
                BLTextField(
                  label: 'Temporary password', controller: _passCtrl, obscure: true,
                  validator: (v) => (v == null || v.length < 8) ? 'Minimum 8 characters' : null,
                ),

                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: BLTextStyles.bodySmall.copyWith(color: BLColors.error)),
                ],

                const SizedBox(height: 22),
                Row(children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: BLButton(
                      label: 'Create',
                      loading: _submitting,
                      onTap: _submitting ? null : _submit,
                    ),
                  ),
                ]),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

// chauffeur_profile_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/theme/app_theme.dart';
import '../../core/i18n/app_strings.dart';
import '../../providers/providers.dart';
import '../shared/widgets/bl_components.dart';

class ChauffeurProfileScreen extends ConsumerWidget {
  const ChauffeurProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final strings = ref.watch(stringsProvider);
    final themeMode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: BLAppBar(title: strings.t('profile'), showBack: false),
      body: SafeArea(
        child: auth.when(
          data: (user) {
            if (user == null) return const SizedBox();
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Center(
                  child: Column(children: [
                    _EditableAvatar(user: user),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(user.fullName, style: BLTextStyles.headingLarge),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () => _openEditProfileSheet(context, user),
                          child: const Icon(Icons.edit_outlined, size: 18, color: BLColors.gold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(user.email, style: BLTextStyles.bodyMedium),
                  ]),
                ),

                const SizedBox(height: 32),

                BLCard(child: Column(children: [
                  _ProfileTile(icon: Icons.phone_outlined, label: strings.t('phone'), value: user.phone ?? strings.t('not_set')),
                  const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: BLGoldDivider()),
                  _ProfileTile(icon: Icons.badge_outlined, label: strings.t('account_type'), value: user.role),
                ])),

                const SizedBox(height: 24),

                Text(strings.t('settings'), style: BLTextStyles.labelLarge),
                const SizedBox(height: 10),

                BLCard(child: Column(children: [
                  Row(children: [
                    const Icon(Icons.dark_mode_outlined, color: BLColors.gold, size: 20),
                    const SizedBox(width: 14),
                    Expanded(child: Text(strings.t('dark_mode'), style: BLTextStyles.headingSmall)),
                    Switch(
                      value: themeMode == ThemeMode.dark,
                      activeColor: BLColors.gold,
                      onChanged: (_) => ref.read(themeModeProvider.notifier).toggle(),
                    ),
                  ]),
                  const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: BLGoldDivider()),
                  Row(children: [
                    const Icon(Icons.language_outlined, color: BLColors.gold, size: 20),
                    const SizedBox(width: 14),
                    Expanded(child: Text(strings.t('language'), style: BLTextStyles.headingSmall)),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'en', label: Text('EN')),
                        ButtonSegment(value: 'fr', label: Text('FR')),
                      ],
                      selected: {locale.languageCode},
                      onSelectionChanged: (selection) =>
                          ref.read(localeProvider.notifier).setLocale(selection.first),
                    ),
                  ]),
                ])),

                const SizedBox(height: 32),

                BLButton(
                  label: strings.t('sign_out'),
                  outlined: true,
                  onTap: () async {
                    await ref.read(authProvider.notifier).logout();
                    if (context.mounted) context.go('/login');
                  },
                ),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator(color: BLColors.gold)),
          error: (e, _) => Center(child: Text(strings.t('could_not_load_profile'), style: BLTextStyles.bodyMedium)),
        ),
      ),
    );
  }
}

void _openEditProfileSheet(BuildContext context, dynamic user) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: BLColors.blackElevated,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _EditProfileSheet(user: user),
  );
}

class _EditProfileSheet extends ConsumerStatefulWidget {
  final dynamic user;
  const _EditProfileSheet({required this.user});

  @override
  ConsumerState<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends ConsumerState<_EditProfileSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user.fullName);
    _phoneController = TextEditingController(text: widget.user.phone ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    final ok = await ref.read(authProvider.notifier).updateProfile(
      fullName: _nameController.text.trim(),
      phone: _phoneController.text.trim(),
    );
    if (!mounted) return;
    setState(() => _saving = false);

    if (ok) {
      Navigator.of(context).pop();
    } else {
      final strings = ref.read(stringsProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.t('failed_to_update_profile'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: BLColors.textMuted,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(strings.t('edit_profile'), style: BLTextStyles.headingLarge),
            const SizedBox(height: 20),
            TextFormField(
              controller: _nameController,
              style: BLTextStyles.bodyLarge,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: strings.t('full_name')),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? strings.t('full_name_required') : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _phoneController,
              style: BLTextStyles.bodyLarge,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(labelText: strings.t('phone')),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? strings.t('phone_required') : null,
            ),
            const SizedBox(height: 24),
            BLButton(
              label: _saving ? strings.t('saving') : strings.t('save'),
              onTap: _save,
            ),
          ],
        ),
      ),
    );
  }
}

class _EditableAvatar extends ConsumerStatefulWidget {
  final dynamic user;
  const _EditableAvatar({required this.user});

  @override
  ConsumerState<_EditableAvatar> createState() => _EditableAvatarState();
}

class _EditableAvatarState extends ConsumerState<_EditableAvatar> {
  bool _uploading = false;

  Future<void> _pickAndUpload() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 800,
    );
    if (picked == null) return;

    setState(() => _uploading = true);
    final ok = await ref.read(authProvider.notifier).updateAvatar(picked.path);
    if (mounted) setState(() => _uploading = false);

    if (mounted && !ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to update photo')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    return GestureDetector(
      onTap: _uploading ? null : _pickAndUpload,
      child: Stack(children: [
        CircleAvatar(
          radius: 40,
          backgroundColor: BLColors.blackElevated,
          backgroundImage: user.avatarUrl != null ? NetworkImage(user.avatarUrl!) : null,
          child: user.avatarUrl == null
              ? Text(
                  user.fullName.isNotEmpty ? user.fullName[0].toUpperCase() : '?',
                  style: BLTextStyles.displayMedium.copyWith(color: BLColors.gold),
                )
              : null,
        ),
        Positioned(
          right: 0,
          bottom: 0,
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: BLColors.gold,
              shape: BoxShape.circle,
              border: Border.all(color: BLColors.blackElevated, width: 2),
            ),
            child: _uploading
                ? const SizedBox(
                    width: 14, height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                  )
                : const Icon(Icons.camera_alt, size: 14, color: Colors.black),
          ),
        ),
      ]),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _ProfileTile({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Row(children: [
    Icon(icon, color: BLColors.textMuted, size: 18),
    const SizedBox(width: 14),
    Expanded(child: Text(label, style: BLTextStyles.bodyMedium)),
    Text(value, style: BLTextStyles.bodyLarge),
  ]);
}
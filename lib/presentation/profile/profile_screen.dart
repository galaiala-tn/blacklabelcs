import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/i18n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/providers.dart';
import '../shared/widgets/bl_components.dart';

// --- PALETTE DE COULEURS BASÉE SUR L'IMAGE ---
class AppGoldTheme {
  static const Color background = Color(0xFF0C0C0C);       // Noir profond
  static const Color cardBackground = Color(0xFF161616);   // Noir carte légèrement surélevé
  static const Color cardBorder = Color(0xFF222222);       // Bordure carte subtile
  static const Color goldAccent = Color(0xFFD4AF37);       // Or métallisé
  static const Color goldSubtle = Color(0xFFC5A059);       // Or textuel/icônes
  static const Color textPrimary = Color(0xFFEEEEEE);      // Blanc cassé
  static const Color textSecondary = Color(0xFF8E8E93);    // Gris secondaire
  static const Color dividerColor = Color(0xFF222222);     // Séparateurs fins
  static const Color logoutRed = Color(0xFFE53935);        // Rouge déconnexion
}

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final strings = ref.watch(stringsProvider);
    final themeMode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);

    return Scaffold(
      backgroundColor: AppGoldTheme.background,
      appBar: AppBar(
        backgroundColor: AppGoldTheme.background,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: AppGoldTheme.goldAccent, size: 20),
          onPressed: () => context.pop(),
        ),
        title: Text(
          strings.t('Paramètres'),
          style: const TextStyle(
            color: AppGoldTheme.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w400,
            letterSpacing: 0.5,
          ),
        ),
      ),
      body: SafeArea(
        child: auth.when(
          data: (user) {
            if (user == null) return const SizedBox();
            return ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              children: [
                // En-tête profil (Avatar / Logo + Informations)
                Center(
                  child: Column(
                    children: [
                      _EditableAvatar(user: user),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            user.fullName,
                            style: const TextStyle(
                              color: AppGoldTheme.textPrimary,
                              fontSize: 18,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: () => _openEditProfileSheet(context, user),
                            child: const Icon(
                              Icons.edit_outlined,
                              size: 16,
                              color: AppGoldTheme.goldAccent,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user.email,
                        style: const TextStyle(
                          color: AppGoldTheme.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Badge Rôle Luxe
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppGoldTheme.goldAccent.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppGoldTheme.goldAccent.withOpacity(0.4),
                            width: 0.8,
                          ),
                        ),
                        child: Text(
                          user.role.toUpperCase(),
                          style: const TextStyle(
                            color: AppGoldTheme.goldAccent,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // SECTION COMPTE
                const _SectionHeader(title: 'COMPTE'),
                const SizedBox(height: 8),
                _GroupedCard(
                  children: [
                    _MenuTile(
                      icon: Icons.person_outline_rounded,
                      title: 'Informations personnelles',
                      subtitle: user.phone ?? 'Non renseigné',
                      onTap: () => _openEditProfileSheet(context, user),
                    ),
                    const Divider(height: 1, color: AppGoldTheme.dividerColor, indent: 48),
                    _MenuTile(
                      icon: Icons.bookmark_border_rounded,
                      title: strings.t('saved_addresses'),
                      onTap: () => context.push('/saved-addresses'),
                    ),
                    const Divider(height: 1, color: AppGoldTheme.dividerColor, indent: 48),
                    _MenuTile(
                      icon: Icons.repeat_rounded,
                      title: strings.t('recurring_bookings'),
                      onTap: () => context.push('/recurring-bookings'),
                    ),
                    const Divider(height: 1, color: AppGoldTheme.dividerColor, indent: 48),
                    _MenuTile(
                      icon: Icons.receipt_long_outlined,
                      title: strings.t('invoices'),
                      onTap: () => context.push('/invoices'),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // SECTION PRÉFÉRENCES
                const _SectionHeader(title: 'PRÉFÉRENCES'),
                const SizedBox(height: 8),
                _GroupedCard(
                  children: [
                    _MenuTile(
                      icon: Icons.language_outlined,
                      title: strings.t('language'),
                      trailingText: locale.languageCode.toUpperCase(),
                      onTap: () {
                        final nextLocale = locale.languageCode == 'fr' ? 'en' : 'fr';
                        ref.read(localeProvider.notifier).setLocale(nextLocale);
                      },
                    ),
                    const Divider(height: 1, color: AppGoldTheme.dividerColor, indent: 48),
                    _MenuTile(
                      icon: Icons.dark_mode_outlined,
                      title: strings.t('dark_mode'),
                      trailingWidget: Switch(
                        value: themeMode == ThemeMode.dark,
                        activeColor: AppGoldTheme.goldAccent,
                        activeTrackColor: AppGoldTheme.goldAccent.withOpacity(0.3),
                        inactiveTrackColor: Colors.grey.shade900,
                        onChanged: (_) => ref.read(themeModeProvider.notifier).toggle(),
                      ),
                    ),
                    const Divider(height: 1, color: AppGoldTheme.dividerColor, indent: 48),
                    _MenuTile(
                      icon: Icons.notifications_none_rounded,
                      title: strings.t('notifications'),
                      onTap: () => context.push('/notifications'),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // BOUTON DÉCONNEXION
                _GroupedCard(
                  children: [
                    InkWell(
                      onTap: () async {
                        await ref.read(authProvider.notifier).logout();
                        if (context.mounted) context.go('/login');
                      },
                      borderRadius: BorderRadius.circular(16),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                        child: Row(
                          children: [
                            Icon(Icons.logout_rounded, color: AppGoldTheme.logoutRed, size: 20),
                            SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                'Déconnexion',
                                style: TextStyle(
                                  color: AppGoldTheme.logoutRed,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            Icon(Icons.chevron_right_rounded, color: AppGoldTheme.textSecondary, size: 18),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),
              ],
            );
          },
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppGoldTheme.goldAccent, strokeWidth: 2),
          ),
          error: (e, _) => const Center(
            child: Text(
              'Impossible de charger le profil',
              style: TextStyle(color: AppGoldTheme.textSecondary),
            ),
          ),
        ),
      ),
    );
  }
}

// === COMPOSANTS DE STYLE ET REUTILISABLES ===

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title,
        style: const TextStyle(
          color: AppGoldTheme.goldSubtle,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}

class _GroupedCard extends StatelessWidget {
  final List<Widget> children;
  const _GroupedCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppGoldTheme.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppGoldTheme.cardBorder, width: 1),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: children,
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? trailingText;
  final Widget? trailingWidget;
  final VoidCallback? onTap;

  const _MenuTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailingText,
    this.trailingWidget,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            // Icône avec contour circulaire doré subtil
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppGoldTheme.goldSubtle.withOpacity(0.3), width: 1),
              ),
              child: Icon(icon, color: AppGoldTheme.goldSubtle, size: 18),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppGoldTheme.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: const TextStyle(
                        color: AppGoldTheme.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailingText != null) ...[
              Text(
                trailingText!,
                style: const TextStyle(
                  color: AppGoldTheme.goldAccent,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(width: 6),
            ],
            if (trailingWidget != null)
              trailingWidget!
            else
              const Icon(
                Icons.chevron_right_rounded,
                color: AppGoldTheme.textSecondary,
                size: 18,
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
        SnackBar(
          content: const Text('Impossible de mettre à jour la photo'),
          backgroundColor: Colors.red.shade800,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    return GestureDetector(
      onTap: _uploading ? null : _pickAndUpload,
      child: Stack(
        children: [
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppGoldTheme.goldAccent, width: 1.5),
            ),
            child: CircleAvatar(
              radius: 42,
              backgroundColor: AppGoldTheme.cardBackground,
              backgroundImage: user.avatarUrl != null ? NetworkImage(user.avatarUrl!) : null,
              child: user.avatarUrl == null
                  ? Text(
                      user.fullName.isNotEmpty ? user.fullName[0].toUpperCase() : '?',
                      style: const TextStyle(
                        color: AppGoldTheme.goldAccent,
                        fontSize: 28,
                        fontWeight: FontWeight.w300,
                      ),
                    )
                  : null,
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppGoldTheme.goldAccent,
                shape: BoxShape.circle,
                border: Border.all(color: AppGoldTheme.background, width: 2),
              ),
              child: _uploading
                  ? const SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppGoldTheme.background,
                      ),
                    )
                  : const Icon(Icons.camera_alt_rounded, size: 12, color: AppGoldTheme.background),
            ),
          ),
        ],
      ),
    );
  }
}

// === BOTTOM SHEET MODIFICATION DE PROFIL ===

void _openEditProfileSheet(BuildContext context, dynamic user) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppGoldTheme.cardBackground,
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Échec de la mise à jour du profil'),
          backgroundColor: Colors.red.shade800,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppGoldTheme.textSecondary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Modifier le profil',
              style: TextStyle(
                color: AppGoldTheme.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _nameController,
              style: const TextStyle(color: AppGoldTheme.textPrimary),
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: 'Nom complet',
                labelStyle: const TextStyle(color: AppGoldTheme.textSecondary),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppGoldTheme.cardBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppGoldTheme.goldAccent),
                ),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Le nom est obligatoire' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _phoneController,
              style: const TextStyle(color: AppGoldTheme.textPrimary),
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: 'Numéro de téléphone',
                labelStyle: const TextStyle(color: AppGoldTheme.textSecondary),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppGoldTheme.cardBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppGoldTheme.goldAccent),
                ),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Le numéro est obligatoire' : null,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppGoldTheme.goldAccent,
                foregroundColor: AppGoldTheme.background,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _save,
              child: Text(
                _saving ? 'Enregistrement…' : 'Enregistrer',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
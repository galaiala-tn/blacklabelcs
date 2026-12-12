import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/providers.dart';
import '../shared/widgets/bl_components.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey     = GlobalKey<FormState>();
  final _nameCtrl    = TextEditingController();
  final _emailCtrl   = TextEditingController();
  final _phoneCtrl   = TextEditingController();
  final _passCtrl    = TextEditingController();
  final _licenseCtrl = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  String _role = 'customer'; // 'customer' | 'chauffeur' — admin is never self-registerable

  @override
  void dispose() {
    _nameCtrl.dispose(); _emailCtrl.dispose();
    _phoneCtrl.dispose(); _passCtrl.dispose(); _licenseCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    final ok = await ref.read(authProvider.notifier).register(
      email:    _emailCtrl.text.trim(),
      password: _passCtrl.text,
      fullName: _nameCtrl.text.trim(),
      phone:    _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
      role: _role,
      licenseNumber: _role == 'chauffeur' ? _licenseCtrl.text.trim() : null,
    );

    if (!mounted) return;
    setState(() => _loading = false);

    if (ok) {
      context.go('/home');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Registration failed. Please try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Form(
            key: _formKey,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

              const SizedBox(height: 48),

              // Back button
              GestureDetector(
                onTap: () => context.go('/login'),
                child: const Icon(Icons.arrow_back_ios_new_rounded, color: BLColors.textSecondary, size: 18),
              ),

              const SizedBox(height: 32),

              Text('Create account', style: BLTextStyles.displayMedium)
                  .animate(delay: 50.ms).fadeIn().slideY(begin: 0.1, end: 0),
              const SizedBox(height: 6),
              Text('Join BlackLabel Car Services', style: BLTextStyles.bodyMedium)
                  .animate(delay: 80.ms).fadeIn(),

              const SizedBox(height: 28),

              // ─── Role selector ───
              Text('I am a', style: BLTextStyles.labelLarge).animate(delay: 100.ms).fadeIn(),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: _RoleChip(
                  label: 'Customer',
                  icon: Icons.person_outline_rounded,
                  selected: _role == 'customer',
                  onTap: () => setState(() => _role = 'customer'),
                )),
                const SizedBox(width: 12),
                Expanded(child: _RoleChip(
                  label: 'Chauffeur',
                  icon: Icons.badge_outlined,
                  selected: _role == 'chauffeur',
                  onTap: () => setState(() => _role = 'chauffeur'),
                )),
              ]).animate(delay: 110.ms).fadeIn(),

              const SizedBox(height: 24),

              BLTextField(
                label: 'Full name',
                hint: 'John Smith',
                controller: _nameCtrl,
                validator: (v) => (v == null || v.length < 2) ? 'Enter your full name' : null,
              ).animate(delay: 120.ms).fadeIn(),

              const SizedBox(height: 18),

              BLTextField(
                label: 'Email address',
                hint: 'your@email.com',
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Email is required';
                  if (!v.contains('@')) return 'Enter a valid email';
                  return null;
                },
              ).animate(delay: 150.ms).fadeIn(),

              const SizedBox(height: 18),

              BLTextField(
                label: 'Phone number (optional)',
                hint: '+1 555 000 0000',
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
              ).animate(delay: 180.ms).fadeIn(),

              if (_role == 'chauffeur') ...[
                const SizedBox(height: 18),
                BLTextField(
                  label: 'Driver\'s license number',
                  hint: 'e.g. D1234567',
                  controller: _licenseCtrl,
                  validator: (v) {
                    if (_role != 'chauffeur') return null;
                    if (v == null || v.trim().isEmpty) return 'License number is required for chauffeurs';
                    return null;
                  },
                ).animate().fadeIn(),
              ],

              const SizedBox(height: 18),

              BLTextField(
                label: 'Password',
                hint: '••••••••',
                controller: _passCtrl,
                obscure: _obscure,
                suffix: IconButton(
                  icon: Icon(
                    _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                    color: BLColors.textMuted, size: 18,
                  ),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Password is required';
                  if (v.length < 8) return 'Minimum 8 characters';
                  return null;
                },
              ).animate(delay: 210.ms).fadeIn(),

              const SizedBox(height: 32),

              // Terms notice
              Text(
                'By creating an account you agree to our Terms of Service and Privacy Policy.',
                style: BLTextStyles.bodySmall.copyWith(height: 1.6),
                textAlign: TextAlign.center,
              ).animate(delay: 240.ms).fadeIn(),

              const SizedBox(height: 24),

              BLButton(
                label: 'Create account',
                loading: _loading,
                onTap: _loading ? null : _submit,
              ).animate(delay: 270.ms).fadeIn(),

              const SizedBox(height: 24),

              Center(
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text('Already have an account? ', style: BLTextStyles.bodyMedium),
                  GestureDetector(
                    onTap: () => context.go('/login'),
                    child: Text('Sign in', style: BLTextStyles.labelGold),
                  ),
                ]),
              ).animate(delay: 300.ms).fadeIn(),

              const SizedBox(height: 40),
            ]),
          ),
        ),
      ),
    );
  }
}

class _RoleChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _RoleChip({required this.label, required this.icon, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: selected ? BLColors.gold.withAlpha(25) : BLColors.blackCard,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? BLColors.gold : BLColors.divider, width: selected ? 1.5 : 0.5),
        ),
        child: Column(children: [
          Icon(icon, color: selected ? BLColors.gold : BLColors.textSecondary, size: 20),
          const SizedBox(height: 6),
          Text(label, style: TextStyle(
            fontFamily: 'Montserrat', fontSize: 12, fontWeight: FontWeight.w600,
            color: selected ? BLColors.gold : BLColors.textSecondary,
          )),
        ]),
      ),
    );
  }
}

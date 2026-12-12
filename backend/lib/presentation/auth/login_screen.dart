import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/providers.dart';
import '../shared/widgets/bl_components.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl    = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscure = true;
  bool _loading = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    final ok = await ref.read(authProvider.notifier).login(
      _emailCtrl.text.trim(),
      _passwordCtrl.text,
    );

    if (!mounted) return;
    setState(() => _loading = false);

    if (ok) {
      context.go('/home');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid email or password')),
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

              const SizedBox(height: 20),

              // Logo area
              Center(
                child: Column(children: [
                  Image.asset('assets/images/logo.png', width: 74, height: 74),
                  const SizedBox(height: 3),
                  Text('BLACKLABEL',
                    style: const TextStyle(
                      fontFamily: 'Montserrat', fontSize: 20, fontWeight: FontWeight.w700,
                      color: BLColors.gold, letterSpacing: 5,
                    )),
                  const SizedBox(height: 4),
                  Text('CAR SERVICES', style: BLTextStyles.labelSmall.copyWith(letterSpacing: 4)),
                ]),
              ).animate().fadeIn(duration: 500.ms),

              const SizedBox(height: 56),

              Text('Welcome back', style: BLTextStyles.displayMedium)
                  .animate(delay: 100.ms).fadeIn().slideY(begin: 0.1, end: 0),

              const SizedBox(height: 6),

              Text('Sign in to your account', style: BLTextStyles.bodyMedium)
                  .animate(delay: 150.ms).fadeIn(),

              const SizedBox(height: 40),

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
              ).animate(delay: 200.ms).fadeIn().slideY(begin: 0.05, end: 0),

              const SizedBox(height: 20),

              BLTextField(
                label: 'Password',
                hint: '••••••••',
                controller: _passwordCtrl,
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
              ).animate(delay: 250.ms).fadeIn().slideY(begin: 0.05, end: 0),

              const SizedBox(height: 36),

              BLButton(
                label: 'Sign in',
                loading: _loading,
                onTap: _loading ? null : _submit,
              ).animate(delay: 300.ms).fadeIn(),

              const SizedBox(height: 24),

              Center(
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text("Don't have an account? ", style: BLTextStyles.bodyMedium),
                  GestureDetector(
                    onTap: () => context.go('/register'),
                    child: Text('Register', style: BLTextStyles.labelGold),
                  ),
                ]),
              ).animate(delay: 350.ms).fadeIn(),

              const SizedBox(height: 40),
            ]),
          ),
        ),
      ),
    );
  }
}
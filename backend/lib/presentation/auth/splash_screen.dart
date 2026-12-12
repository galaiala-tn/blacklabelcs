import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/models.dart';
import '../../providers/providers.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  bool _minDurationElapsed = false;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 2500), () {
      if (!mounted) return;
      _minDurationElapsed = true;
      _maybeNavigate();
    });
  }

  void _maybeNavigate() {
    if (_navigated || !_minDurationElapsed) return;

    final auth = ref.read(authProvider);
    auth.when(
      data: (user) {
        _navigated = true;
        context.go(user != null ? '/home' : '/login');
      },
      loading: () {},
      error: (_, __) {
        _navigated = true;
        context.go('/login');
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<UserProfile?>>(authProvider, (previous, next) {
      _maybeNavigate();
    });

    return Scaffold(
      body: Stack(
        children: [
          // Background Gradient d'ambiance haut de gamme
          Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -0.2),
                radius: 1.2,
                colors: [
                  Color(0xFF1E1A14), // Reflet doré très sombre au centre
                  BLColors.black,
                ],
                stops: [0.0, 1.0],
              ),
            ),
          ),

          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Ornement supérieur avec effet Shimmer
                Container(
                      width: 1.5,
                      height: 70,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            BLColors.gold.withOpacity(0.0),
                            BLColors.gold,
                          ],
                        ),
                      ),
                    )
                    .animate()
                    .scaleY(
                      duration: 900.ms,
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.topCenter,
                    )
                    .fadeIn(duration: 600.ms),

                const SizedBox(height: 32),

                // Icon / Insigne Subtil (Symbole de Luxe)
                Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: BLColors.gold.withOpacity(0.3),
                          width: 1,
                        ),
                      ),
                      child: Image.asset(
                        'assets/images/logo.png',
                        width: 68,
                        height: 68,
                        fit: BoxFit.contain,
                      ),
                    )
                    .animate(delay: 300.ms)
                    .fadeIn(duration: 600.ms)
                    .scale(
                      begin: const Offset(0.8, 0.8),
                      curve: Curves.easeOutBack,
                    ),

                const SizedBox(height: 24),

                // Titre de Marque "BLACKLABEL"
                Text(
                      'BLACKLABEL',
                      style: const TextStyle(
                        fontFamily: 'Montserrat',
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: BLColors.gold,
                        letterSpacing: 10,
                      ),
                    )
                    .animate(delay: 500.ms)
                    .fadeIn(duration: 700.ms)
                    .slideY(begin: 0.15, end: 0, curve: Curves.easeOut)
                    .shimmer(
                      delay: 1500.ms,
                      duration: 1200.ms,
                      color: Colors.white24,
                    ),

                const SizedBox(height: 8),

                // Sous-titre "CAR SERVICES"
                Text(
                  'C A R   S E R V I C E S',
                  style: BLTextStyles.labelSmall.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: BLColors.textSecondary.withOpacity(0.8),
                    letterSpacing: 6,
                  ),
                ).animate(delay: 800.ms).fadeIn(duration: 600.ms),

                const SizedBox(height: 32),

                // Ornement inférieur inverse
                Container(
                      width: 1.5,
                      height: 70,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            BLColors.gold,
                            BLColors.gold.withOpacity(0.0),
                          ],
                        ),
                      ),
                    )
                    .animate(delay: 300.ms)
                    .scaleY(
                      duration: 900.ms,
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.bottomCenter,
                    )
                    .fadeIn(duration: 600.ms),

                const SizedBox(height: 56),

                // Indicator discret à points pulsatils (Remplace le LinearProgressIndicator standard)
                SizedBox(
                  height: 12,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(3, (index) {
                      return Container(
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: BLColors.gold,
                            ),
                          )
                          .animate(onPlay: (controller) => controller.repeat())
                          .scale(
                            delay: (index * 200).ms,
                            duration: 600.ms,
                            begin: const Offset(0.5, 0.5),
                            end: const Offset(1.3, 1.3),
                            curve: Curves.easeInOut,
                          )
                          .fadeIn(delay: (index * 200).ms, duration: 300.ms)
                          .then()
                          .fadeOut(duration: 300.ms);
                    }),
                  ),
                ).animate(delay: 1100.ms).fadeIn(duration: 500.ms),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

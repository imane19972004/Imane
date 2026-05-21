import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../providers/auth_provider.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _navigate();
  }

  Future<void> _navigate() async {
    await Future.delayed(const Duration(milliseconds: 2500));
    if (!mounted) return;

    final authState = ref.read(authProvider);
    if (authState.status == AuthStatus.authenticated) {
      context.go('/home');
    } else {
      context.go('/onboarding');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppColors.sunriseGradient,
        ),
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logo
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppColors.primaryGradient,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withOpacity(0.3),
                        blurRadius: 30,
                        spreadRadius: 10,
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Text(
                      'س',
                      style: TextStyle(
                        fontFamily: 'Amiri',
                        fontSize: 60,
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                )
                    .animate()
                    .scale(
                      duration: 800.ms,
                      curve: Curves.elasticOut,
                    )
                    .fadeIn(duration: 600.ms),

                const SizedBox(height: 32),

                // App Name
                Text(
                  'سَكِينَة',
                  style: AppTypography.arabicLarge.copyWith(
                    color: AppColors.primaryDark,
                    fontSize: 40,
                  ),
                )
                    .animate(delay: 400.ms)
                    .slideY(begin: 0.3, duration: 600.ms, curve: Curves.easeOut)
                    .fadeIn(),

                const SizedBox(height: 8),

                Text(
                  'Sakeena',
                  style: AppTypography.headlineMedium.copyWith(
                    color: AppColors.primary,
                    letterSpacing: 4,
                  ),
                )
                    .animate(delay: 600.ms)
                    .slideY(begin: 0.3, duration: 600.ms, curve: Curves.easeOut)
                    .fadeIn(),

                const SizedBox(height: 12),

                Text(
                  'Ton compagnon spirituel',
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.textSecondary,
                    letterSpacing: 1,
                  ),
                )
                    .animate(delay: 800.ms)
                    .fadeIn(duration: 600.ms),

                const SizedBox(height: 80),

                // Loading indicator
                SizedBox(
                  width: 40,
                  height: 2,
                  child: LinearProgressIndicator(
                    backgroundColor: AppColors.divider,
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(AppColors.primary),
                    borderRadius: BorderRadius.circular(1),
                  ),
                ).animate(delay: 1000.ms).fadeIn(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

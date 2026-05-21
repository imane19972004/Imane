import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageController = PageController();
  int _currentPage = 0;

  final List<_OnboardingPage> _pages = const [
    _OnboardingPage(
      arabicTitle: 'سَكِينَة',
      title: 'Bienvenue sur Sakeena',
      subtitle: 'Ton compagnon spirituel intelligent qui comprend ta langue, ton cœur et tes émotions.',
      emoji: '🌙',
      gradient: AppColors.sunriseGradient,
    ),
    _OnboardingPage(
      arabicTitle: 'تَكَلَّمْ',
      title: 'Parle librement',
      subtitle: 'En français, arabe, anglais ou même darija marocaine — Sakeena te comprend dans ta langue naturelle.',
      emoji: '💬',
      gradient: AppColors.primaryGradient,
    ),
    _OnboardingPage(
      arabicTitle: 'قُرْآن',
      title: 'Versets du Cœur',
      subtitle: 'Chaque réponse s\'appuie sur les paroles d\'Allah — des versets authentiques, adaptés à ce que tu vis.',
      emoji: '📖',
      gradient: AppColors.spiritualGradient,
    ),
    _OnboardingPage(
      arabicTitle: 'سَلَام',
      title: 'La Paix Intérieure',
      subtitle: 'Dou\'as, rappels spirituels, journal de gratitude — tout pour te reconnecter à Allah au quotidien.',
      emoji: '✨',
      gradient: AppColors.nightGradient,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Pages
          PageView.builder(
            controller: _pageController,
            itemCount: _pages.length,
            onPageChanged: (i) => setState(() => _currentPage = i),
            itemBuilder: (ctx, i) => _buildPage(_pages[i]),
          ),

          // Bottom controls
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(32, 24, 32, 48),
              child: Column(
                children: [
                  // Dots
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      _pages.length,
                      (i) => AnimatedContainer(
                        duration: 300.ms,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: _currentPage == i ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(
                            _currentPage == i ? 1.0 : 0.4,
                          ),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // CTA Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        if (_currentPage < _pages.length - 1) {
                          _pageController.nextPage(
                            duration: 500.ms,
                            curve: Curves.easeInOut,
                          );
                        } else {
                          context.go('/auth');
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.primaryDark,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        _currentPage < _pages.length - 1
                            ? 'Suivant'
                            : 'Commencer',
                        style: AppTypography.labelLarge.copyWith(
                          color: AppColors.primaryDark,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),

                  if (_currentPage < _pages.length - 1) ...[
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: () => context.go('/auth'),
                      child: Text(
                        'Passer',
                        style: AppTypography.bodyMedium.copyWith(
                          color: Colors.white.withOpacity(0.7),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPage(_OnboardingPage page) {
    return Container(
      decoration: BoxDecoration(gradient: page.gradient),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                page.emoji,
                style: const TextStyle(fontSize: 80),
              )
                  .animate(key: ValueKey(page.emoji))
                  .scale(duration: 600.ms, curve: Curves.elasticOut),

              const SizedBox(height: 32),

              Text(
                page.arabicTitle,
                style: AppTypography.arabicLarge.copyWith(
                  color: Colors.white,
                  fontSize: 48,
                ),
                textDirection: TextDirection.rtl,
              )
                  .animate(key: ValueKey('ar_${page.arabicTitle}'))
                  .fadeIn(duration: 600.ms, delay: 200.ms)
                  .slideY(begin: 0.2),

              const SizedBox(height: 16),

              Text(
                page.title,
                style: AppTypography.headlineMedium.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              )
                  .animate(key: ValueKey('title_${page.title}'))
                  .fadeIn(duration: 500.ms, delay: 300.ms),

              const SizedBox(height: 20),

              Text(
                page.subtitle,
                style: AppTypography.bodyLarge.copyWith(
                  color: Colors.white.withOpacity(0.85),
                  height: 1.7,
                ),
                textAlign: TextAlign.center,
              )
                  .animate(key: ValueKey('sub_${page.subtitle}'))
                  .fadeIn(duration: 500.ms, delay: 400.ms),

              const SizedBox(height: 160), // Space for bottom controls
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingPage {
  final String arabicTitle;
  final String title;
  final String subtitle;
  final String emoji;
  final LinearGradient gradient;

  const _OnboardingPage({
    required this.arabicTitle,
    required this.title,
    required this.subtitle,
    required this.emoji,
    required this.gradient,
  });
}

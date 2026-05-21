import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Primary palette — inspired by Islamic art & gold
  static const Color primary = Color(0xFF8B6914);
  static const Color primaryLight = Color(0xFFD4A843);
  static const Color primaryDark = Color(0xFF5C4509);
  static const Color primarySurface = Color(0xFFFFF8E7);

  // Greens — spiritual peace
  static const Color emerald = Color(0xFF1B6B3A);
  static const Color emeraldLight = Color(0xFF2D9657);
  static const Color emeraldSurface = Color(0xFFE8F5EE);

  // Neutrals — warm beige/cream
  static const Color background = Color(0xFFFAF7F2);
  static const Color backgroundDark = Color(0xFF121212);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceDark = Color(0xFF1E1E1E);
  static const Color card = Color(0xFFF5F0E8);
  static const Color cardDark = Color(0xFF2A2A2A);

  // Text
  static const Color textPrimary = Color(0xFF1A1208);
  static const Color textSecondary = Color(0xFF6B5E45);
  static const Color textMuted = Color(0xFF9E8F78);
  static const Color textPrimaryDark = Color(0xFFF5F0E8);
  static const Color textSecondaryDark = Color(0xFFB8A898);

  // Accents — emotions
  static const Color calm = Color(0xFF6B9FD4);       // bleu apaisant
  static const Color hopeful = Color(0xFF7EC8A4);    // vert espoir
  static const Color grateful = Color(0xFFD4A843);   // or gratitude
  static const Color sorrowful = Color(0xFF8B7BA8);  // violet douceur
  static const Color anxious = Color(0xFFD4896B);    // orange doux

  // Functional
  static const Color success = Color(0xFF2D9657);
  static const Color error = Color(0xFFD4433B);
  static const Color warning = Color(0xFFD4A843);
  static const Color info = Color(0xFF4A90D9);

  // Dividers & borders
  static const Color divider = Color(0xFFE8E0D0);
  static const Color dividerDark = Color(0xFF333333);
  static const Color border = Color(0xFFD4C9B0);
  static const Color borderDark = Color(0xFF444444);

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF8B6914), Color(0xFFD4A843)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient spiritualGradient = LinearGradient(
    colors: [Color(0xFF1B6B3A), Color(0xFF7EC8A4)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient nightGradient = LinearGradient(
    colors: [Color(0xFF0D1B2A), Color(0xFF1B3A5C)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient sunriseGradient = LinearGradient(
    colors: [Color(0xFFFFF8E7), Color(0xFFFFEBB5), Color(0xFFFFD57A)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}

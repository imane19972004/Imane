import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTypography {
  AppTypography._();

  // Latin fonts
  static TextStyle get displayLarge => GoogleFonts.cormorantGaramond(
        fontSize: 40,
        fontWeight: FontWeight.w300,
        letterSpacing: -0.5,
        height: 1.2,
      );

  static TextStyle get displayMedium => GoogleFonts.cormorantGaramond(
        fontSize: 32,
        fontWeight: FontWeight.w400,
        letterSpacing: -0.3,
        height: 1.3,
      );

  static TextStyle get headlineLarge => GoogleFonts.cormorantGaramond(
        fontSize: 26,
        fontWeight: FontWeight.w600,
        height: 1.3,
      );

  static TextStyle get headlineMedium => GoogleFonts.cormorantGaramond(
        fontSize: 22,
        fontWeight: FontWeight.w500,
        height: 1.4,
      );

  static TextStyle get titleLarge => GoogleFonts.lato(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
        height: 1.4,
      );

  static TextStyle get titleMedium => GoogleFonts.lato(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.1,
        height: 1.5,
      );

  static TextStyle get bodyLarge => GoogleFonts.lato(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 1.6,
        letterSpacing: 0.1,
      );

  static TextStyle get bodyMedium => GoogleFonts.lato(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.6,
        letterSpacing: 0.1,
      );

  static TextStyle get bodySmall => GoogleFonts.lato(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.5,
        letterSpacing: 0.2,
      );

  static TextStyle get labelLarge => GoogleFonts.lato(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
        height: 1.4,
      );

  static TextStyle get labelSmall => GoogleFonts.lato(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.8,
        height: 1.4,
      );

  // Arabic fonts
  static TextStyle get arabicVerse => const TextStyle(
        fontFamily: 'Amiri',
        fontSize: 24,
        fontWeight: FontWeight.w400,
        height: 2.0,
        letterSpacing: 0,
      );

  static TextStyle get arabicLarge => const TextStyle(
        fontFamily: 'Amiri',
        fontSize: 28,
        fontWeight: FontWeight.w700,
        height: 2.0,
        letterSpacing: 0,
      );

  static TextStyle get arabicMedium => const TextStyle(
        fontFamily: 'NotoKufi',
        fontSize: 18,
        fontWeight: FontWeight.w400,
        height: 1.8,
        letterSpacing: 0,
      );

  static TextStyle get arabicSmall => const TextStyle(
        fontFamily: 'NotoKufi',
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.8,
        letterSpacing: 0,
      );

  static TextStyle get bismillah => const TextStyle(
        fontFamily: 'Amiri',
        fontSize: 32,
        fontWeight: FontWeight.w700,
        height: 2.0,
        letterSpacing: 0,
      );
}

import 'package:flutter/material.dart';

/// CivilMind Pro — design tokens.
class AppColors {
  AppColors._();

  static const ink = Color(0xFF1C2B2E);
  static const inkMuted = Color(0xFF5B6B6E);
  static const inkFaint = Color(0xFF8B9A9C);

  // Background updated to clean white while keeping standard surfaces & borders
  static const paper = Color(0xFFFFFFFF);
  static const surface = Color(0xFFFFFFFF);
  static const line = Color(0xFFE5E5EA);
  static const lineStrong = Color(0xFFC7C7CC);

  // Retained original workflow stage color system
  static const teal = Color(0xFF0E6E5C);
  static const tealSoft = Color(0xFFE1F0EA);

  static const indigo = Color(0xFF4A3FCB);
  static const indigoSoft = Color(0xFFEAE8FA);

  static const amber = Color(0xFFB8650F);
  static const amberSoft = Color(0xFFFBEBDA);

  static const green = Color(0xFF2F7A3D);
  static const greenSoft = Color(0xFFE4F1E5);

  static const rust = Color(0xFF8A4B22);
  static const rustSoft = Color(0xFFF3E7DC);

  static const red = Color(0xFFB23A2E);
  static const redSoft = Color(0xFFF9E5E2);

  static const navy = Color(0xFF122A44);
  static const navyLight = Color(0xFF1B3B5C);
  static const navyDark = Color(0xFF0E2136);
  static const accent = Color(0xFF1E6F54);
  static const accentDark = Color(0xFF155341);
  static const accentTint = Color(0xFFE6F3EE);
  static const bg = Color(0xFFF4F6F8);
  static const card = Color(0xFFFFFFFF);
  static const border = Color(0xFFE1E5EA);
  static const text = Color(0xFF182433);
  static const textMuted = Color(0xFF6B7686);
  static const blueTint = Color(0xFFE7EFFC);
  static const blueText = Color(0xFF2C5AA0);
  static const purpleTint = Color(0xFFF1EAFB);
  static const purpleText = Color(0xFF6B3FA0);
  static const amberTint = Color(0xFFFBF1E1);
  static const amberText = Color(0xFF9A6B12);

}
ThemeData buildAppTheme() {
  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.bg,
    fontFamily: 'Roboto',
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.accent,
      primary: AppColors.accentDark,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.accent, width: 1.6),
      ),
      labelStyle: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.accentDark,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
      ),
    ),
  );
}
class AppTheme {
  AppTheme._();

  static const _mono = 'monospace';

  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.paper,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.teal,
        brightness: Brightness.light,
        primary: AppColors.teal,
        surface: AppColors.surface,
      ),
      fontFamily: 'Roboto',
    );

    return base.copyWith(
      textTheme: base.textTheme.copyWith(
        headlineLarge: const TextStyle(
          color: AppColors.ink,
          fontSize: 26,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
        ),
        headlineMedium: const TextStyle(
          color: AppColors.ink,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
        titleMedium: const TextStyle(
          color: AppColors.ink,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        bodyMedium: const TextStyle(
          color: AppColors.ink,
          fontSize: 14,
          height: 1.4,
        ),
        bodySmall: const TextStyle(
          color: AppColors.inkMuted,
          fontSize: 12.5,
          height: 1.35,
        ),
        labelLarge: const TextStyle(
          color: AppColors.ink,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.paper,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: AppColors.ink,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AppColors.line, width: 1),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.line,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.teal, width: 1.4),
        ),
        labelStyle: const TextStyle(color: AppColors.inkMuted, fontSize: 13),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.teal,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.ink,
          side: const BorderSide(color: AppColors.lineStrong),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.teal,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  static const dataStyle = TextStyle(
    fontFamily: _mono,
    color: AppColors.ink,
    fontSize: 13,
    fontWeight: FontWeight.w600,
  );
}
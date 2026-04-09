import 'package:flutter/material.dart';

class AppColors {
  // Matrix/Ghost in the Shell Interface colors
  static const Color darkBg = Color(0xFF000000); // Pure black background
  static const Color terminalGreen = Color(0xFF00FF41); // Matrix green
  static const Color inceptionBlue = Color(0xFF00FFFF); // Cyan neon
  static const Color darkBlue = Color(0xFF001122); // Dark blue-green
  static const Color glitchPurple = Color(0xFFFF00FF); // Magenta neon
  static const Color mutedGreen = Color(0xFF004400); // Dark green
  static const Color darkGrey = Color(0xFF111111); // Very dark grey
  static const Color textLight = Color(0xFF00FF41); // Green text
  static const Color textMuted = Color(0xFF008800); // Muted green
  static const Color accentRed = Color(0xFFFF0040); // Neon red
  static const Color accentOrange = Color(0xFFFF8800); // Neon orange
}

class AppTheme {
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.darkBg,
      primaryColor: AppColors.inceptionBlue,
      colorScheme: ColorScheme.dark(
        primary: AppColors.terminalGreen,
        secondary: AppColors.inceptionBlue,
        surface: AppColors.darkGrey,
        onPrimary: AppColors.darkBg,
        onSecondary: AppColors.darkBg,
        onSurface: AppColors.textLight,
        background: AppColors.darkBg,
        onBackground: AppColors.textLight,
        error: AppColors.accentRed,
        onError: AppColors.darkBg,
      ),
      fontFamily: 'JetBrainsMono',
      textTheme: TextTheme(
        displayLarge: TextStyle(
          color: AppColors.inceptionBlue,
          fontSize: 32,
          fontWeight: FontWeight.bold,
          fontFamily: 'JetBrainsMono',
          letterSpacing: 1.5,
        ),
        displayMedium: TextStyle(
          color: AppColors.inceptionBlue,
          fontSize: 24,
          fontWeight: FontWeight.bold,
          fontFamily: 'JetBrainsMono',
          letterSpacing: 1.2,
        ),
        headlineSmall: TextStyle(
          color: AppColors.terminalGreen,
          fontSize: 20,
          fontWeight: FontWeight.bold,
          fontFamily: 'JetBrainsMono',
        ),
        bodyLarge: TextStyle(
          color: AppColors.textLight,
          fontSize: 16,
          fontFamily: 'JetBrainsMono',
        ),
        bodyMedium: TextStyle(
          color: AppColors.textMuted,
          fontSize: 14,
          fontFamily: 'JetBrainsMono',
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.darkBlue,
        border: OutlineInputBorder(
          borderSide: const BorderSide(color: AppColors.inceptionBlue),
          borderRadius: BorderRadius.circular(4),
        ),
        enabledBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: AppColors.inceptionBlue, width: 1),
          borderRadius: BorderRadius.circular(4),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: AppColors.inceptionBlue, width: 2),
          borderRadius: BorderRadius.circular(4),
        ),
        labelStyle: const TextStyle(
          color: AppColors.inceptionBlue,
          fontFamily: 'JetBrainsMono',
        ),
        hintStyle: const TextStyle(
          color: AppColors.textMuted,
          fontFamily: 'JetBrainsMono',
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.inceptionBlue,
          foregroundColor: AppColors.darkBg,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        ),
      ),
    );
  }
}

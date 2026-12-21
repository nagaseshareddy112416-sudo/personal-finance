import 'package:flutter/material.dart';

class AppTheme {
  // Brand Palette – MoneyWise Navy & Gold
  static const Color primaryNavy = Color(0xFF0A1128); // Deep Navy
  static const Color primaryNavyDark = Color(0xFF060B18); // Darkest Navy
  static const Color primaryNavyLight = Color(0xFF131D36); // Card Navy
  static const Color surfaceNavy = Color(0xFF162242); // Elevated Navy
  static const Color borderNavy = Color(0xFF1E2D52);

  // Radiant Premium Gold
  static const Color gold = Color(0xFFF59E0B); // Amber Gold
  static const Color goldLight = Color(0xFFFBBF24); // Bright Gold
  static const Color goldDark = Color(0xFFD97706); // Deep Gold
  static const Color goldMuted = Color(0xFFFEF3C7); // Soft Gold tint
  static const Color goldAccent = Color(0xFFEAB308);

  // Light Mode Surfaces & Neutrals
  static const Color backgroundLight = Color(0xFFF8FAFC);
  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color borderLight = Color(0xFFE2E8F0);
  static const Color textPrimaryLight = Color(0xFF0A1128);
  static const Color textSecondaryLight = Color(0xFF64748B);
  static const Color textMutedLight = Color(0xFF94A3B8);

  // Dark Mode Surfaces & Neutrals
  static const Color backgroundDark = Color(0xFF070D1E);
  static const Color cardDark = Color(0xFF10182E);
  static const Color borderDark = Color(0xFF1B2745);
  static const Color textPrimaryDark = Color(0xFFFFFFFF);
  static const Color textSecondaryDark = Color(0xFF94A3B8);
  static const Color textMutedDark = Color(0xFF64748B);

  // Financial Semantics
  static const Color successGreen = Color(0xFF10B981);
  static const Color dangerRed = Color(0xFFEF4444);
  static const Color infoBlue = Color(0xFF3B82F6);
  static const Color purpleAccent = Color(0xFF8B5CF6);
  static const Color orangeAccent = Color(0xFFF97316);

  // Backward compatibility aliases
  static const Color primaryGreen = gold;
  static const Color primaryGreenLight = goldLight;
  static const Color primaryGreenDark = goldDark;
  static const Color accentGreen = successGreen;
  static const Color surfaceGrey = Color(0xFFF1F5F9);
  static const Color dangerRedLight = Color(0xFFFEE2E2);
  static const Color textPrimary = textPrimaryLight;
  static const Color textSecondary = textSecondaryLight;
  static const Color textMuted = textMutedLight;
  static const Color backgroundWhite = cardLight;
  static const Color backgroundSoftGrey = backgroundLight;
  static const Color cardBackground = cardLight;
  static const Color borderSubtle = borderLight;
  static const Color neutralLight = Color(0xFFF1F5F9);
  static const Color amberWarning = gold;
  static const Color blueInfo = infoBlue;

  // Gradients
  static const LinearGradient goldGradient = LinearGradient(
    colors: [Color(0xFFFBBF24), Color(0xFFF59E0B), Color(0xFFD97706)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient goldCardGradient = LinearGradient(
    colors: [Color(0xFFFCD34D), Color(0xFFF59E0B), Color(0xFFD97706)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient navyHeroGradient = LinearGradient(
    colors: [Color(0xFF0F172A), Color(0xFF0A1128)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient splashGradient = LinearGradient(
    colors: [Color(0xFF070D1E), Color(0xFF0A1128), Color(0xFF111827)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  // Backward compatibility gradient aliases
  static const LinearGradient primaryGradient = goldGradient;
  static const LinearGradient heroCardGradient = goldCardGradient;

  // Elevation Shadows
  static List<BoxShadow> get cardShadowLight => [
    BoxShadow(
      color: const Color(0xFF0A1128).withValues(alpha: 0.05),
      blurRadius: 12,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> get cardShadowDark => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.25),
      blurRadius: 14,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> get goldButtonShadow => [
    BoxShadow(
      color: gold.withValues(alpha: 0.35),
      blurRadius: 14,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> get cardShadow => cardShadowLight;

  // Helper Methods to get theme-aware colors
  static Color getBackgroundColor(bool isDark) => isDark ? backgroundDark : backgroundLight;
  static Color getCardColor(bool isDark) => isDark ? cardDark : cardLight;
  static Color getBorderColor(bool isDark) => isDark ? borderDark : borderLight;
  static Color getTextPrimaryColor(bool isDark) => isDark ? textPrimaryDark : textPrimaryLight;
  static Color getTextSecondaryColor(bool isDark) => isDark ? textSecondaryDark : textSecondaryLight;
  static Color getTextMutedColor(bool isDark) => isDark ? textMutedDark : textMutedLight;

  // Light ThemeData
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: backgroundLight,
      colorScheme: const ColorScheme.light(
        primary: goldDark,
        onPrimary: Colors.white,
        secondary: gold,
        onSecondary: Colors.white,
        surface: cardLight,
        onSurface: textPrimaryLight,
        error: dangerRed,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: cardLight,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        iconTheme: IconThemeData(color: textPrimaryLight),
        titleTextStyle: TextStyle(
          color: textPrimaryLight,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardLight,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: borderLight, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardLight,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borderLight, width: 1.2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borderLight, width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: goldDark, width: 1.8),
        ),
        hintStyle: const TextStyle(color: textMutedLight, fontSize: 14),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: goldDark,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  // Dark ThemeData
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: backgroundDark,
      colorScheme: const ColorScheme.dark(
        primary: gold,
        onPrimary: primaryNavyDark,
        secondary: goldLight,
        onSecondary: primaryNavyDark,
        surface: cardDark,
        onSurface: textPrimaryDark,
        error: dangerRed,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: cardDark,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        iconTheme: IconThemeData(color: textPrimaryDark),
        titleTextStyle: TextStyle(
          color: textPrimaryDark,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardDark,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: borderDark, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardDark,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borderDark, width: 1.2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borderDark, width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: gold, width: 1.8),
        ),
        hintStyle: const TextStyle(color: textMutedDark, fontSize: 14),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: gold,
          foregroundColor: primaryNavyDark,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

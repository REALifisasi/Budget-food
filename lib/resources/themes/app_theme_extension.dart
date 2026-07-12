import 'package:flutter/material.dart';

class AppThemeColors {
  final Color bgColor;
  final Color cardColor;
  final Color primaryColor;
  final Color primaryLight;
  final Color accentColor;
  final Color darkColor;
  final Color yellowLight;
  final Color textPrimary;
  final Color textSecondary;
  final Color borderColor;
  final Color navBg;
  final Color successColor;
  final Color warningColor;
  final Color errorColor;

  const AppThemeColors({
    required this.bgColor,
    required this.cardColor,
    required this.primaryColor,
    required this.primaryLight,
    required this.accentColor,
    required this.darkColor,
    required this.yellowLight,
    required this.textPrimary,
    required this.textSecondary,
    required this.borderColor,
    required this.navBg,
    required this.successColor,
    required this.warningColor,
    required this.errorColor,
  });
}

extension AppThemeExtension on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  AppThemeColors get appColors {
    if (isDark) {
      return const AppThemeColors(
        bgColor:       Color(0xFF0F1923),
        cardColor:     Color(0xFF1A2535),
        primaryColor:  Color(0xFF4CAF82),
        primaryLight:  Color(0xFF1A3028),
        accentColor:   Color(0xFF5B8DEF),
        darkColor:     Color(0xFFE8ECF0),
        yellowLight:   Color(0xFF1A3028),
        textPrimary:   Color(0xFFE8ECF0),
        textSecondary: Color(0xFF8A99A8),
        borderColor:   Color(0xFF2A3545),
        navBg:         Color(0xFF1A2535),
        successColor:  Color(0xFF4CAF82),
        warningColor:  Color(0xFFF59E0B),
        errorColor:    Color(0xFFEF4444),
      );
    }
    return const AppThemeColors(
      bgColor:       Color(0xFFF8FAFB),
      cardColor:     Color(0xFFFFFFFF),
      primaryColor:  Color(0xFF4CAF82),
      primaryLight:  Color(0xFFE8F5EE),
      accentColor:   Color(0xFF5B8DEF),
      darkColor:     Color(0xFF1E2A38),
      yellowLight:   Color(0xFFE8F5EE),
      textPrimary:   Color(0xFF1E2A38),
      textSecondary: Color(0xFF6B7A8D),
      borderColor:   Color(0xFFE8ECF0),
      navBg:         Color(0xFFFFFFFF),
      successColor:  Color(0xFF4CAF82),
      warningColor:  Color(0xFFF59E0B),
      errorColor:    Color(0xFFEF4444),
    );
  }
}

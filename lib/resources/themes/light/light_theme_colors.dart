import 'package:flutter/material.dart';
import '/resources/themes/color_styles.dart';
import 'package:nylo_framework/nylo_framework.dart';

/* Light Theme Colors — Hitam + Kuning
|-------------------------------------------------------------------------- */

class LightThemeColors extends ColorStyles {
  @override
  GeneralColors get general => const GeneralColors(
        background:     Color(0xFFFFFDF4),
        content:        Color(0xFF1A1A1A),
        primaryAccent:  Color(0xFFFFD600),
        surface:        Color(0xFFFFFFFF),
        surfaceContent: Color(0xFF1A1A1A),
      );

  @override
  AppBarColors get appBar => const AppBarColors(
        background: Color(0xFFFFFDF4),
        content:    Color(0xFF1A1A1A),
      );

  @override
  BottomTabBarColors get bottomTabBar => const BottomTabBarColors(
        background:      Color(0xFFFFFFFF),
        iconSelected:    Color(0xFF1A1A1A),
        iconUnselected:  Color(0xFF9E9EBF),
        labelSelected:   Color(0xFF1A1A1A),
        labelUnselected: Color(0xFF9E9EBF),
      );
}

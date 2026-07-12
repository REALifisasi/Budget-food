import 'package:flutter/material.dart';
import 'package:nylo_framework/nylo_framework.dart';
import '/resources/themes/color_styles.dart';

/* Dark Theme Colors — Hitam + Kuning
|-------------------------------------------------------------------------- */

class DarkThemeColors extends ColorStyles {
  @override
  GeneralColors get general => const GeneralColors(
        background:     Color(0xFF1A1A1A),
        content:        Color(0xFFFFFFFF),
        primaryAccent:  Color(0xFFFFD600),
        surface:        Color(0xFF2A2A2A),
        surfaceContent: Colors.white,
      );

  @override
  AppBarColors get appBar => const AppBarColors(
        background: Color(0xFF2A2A2A),
        content:    Colors.white,
      );

  @override
  BottomTabBarColors get bottomTabBar => const BottomTabBarColors(
        background:      Color(0xFF2A2A2A),
        iconSelected:    Color(0xFFFFD600),
        iconUnselected:  Colors.white54,
        labelSelected:   Colors.white,
        labelUnselected: Colors.white54,
      );
}

import 'package:nylo_framework/nylo_framework.dart';

class ThemeService {
  ThemeService._();
  static final ThemeService instance = ThemeService._();

  bool get isDark => NyThemeManager.instance.isDark;

  Future<void> toggle() async {
    if (isDark) {
      await NyThemeManager.instance.setTheme('light_theme');
    } else {
      await NyThemeManager.instance.setTheme('dark_theme');
    }
  }
}

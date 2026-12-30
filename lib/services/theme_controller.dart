import 'package:material_ui/material_ui.dart';

/// Shared app-wide theme (Light / Black Dark) and launch sound preference.
class ThemeController {
  ThemeController._();

  static final ValueNotifier<ThemeMode> mode = ValueNotifier<ThemeMode>(
    ThemeMode.light,
  );

  static final ValueNotifier<bool> soundEnabled = ValueNotifier<bool>(true);

  static bool get isDark => mode.value == ThemeMode.dark;

  static void toggleTheme() {
    mode.value = isDark ? ThemeMode.light : ThemeMode.dark;
  }

  static void toggleSound() {
    soundEnabled.value = !soundEnabled.value;
  }
}

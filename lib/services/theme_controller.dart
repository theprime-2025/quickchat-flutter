import 'package:material_ui/material_ui.dart';

/// Shared app-wide state for theme (Light / Black Dark), launch sound FX,
/// and graceful offline/preview mode when Firebase isn't configured yet.
class ThemeController {
  ThemeController._();

  static final ValueNotifier<ThemeMode> mode = ValueNotifier<ThemeMode>(
    ThemeMode.light,
  );

  static final ValueNotifier<bool> soundEnabled = ValueNotifier<bool>(true);

  /// Set to `true` after `Firebase.initializeApp()` succeeds. When `false`,
  /// QuickChat runs in full-feature local preview mode instead of crashing.
  static bool firebaseReady = false;

  static final ValueNotifier<bool> localSignedIn = ValueNotifier<bool>(false);

  static String localUid = 'uid_anilkumar';
  static String localName = 'Anil Kumar L';
  static String localUsername = 'the_pri_me';
  static String localPhone = '+91 98765 43210';
  static String localEmail = 'anilkumar@gmu.edu.in';

  static bool get isDark => mode.value == ThemeMode.dark;

  static void toggleTheme() {
    mode.value = isDark ? ThemeMode.light : ThemeMode.dark;
  }

  static void toggleSound() {
    soundEnabled.value = !soundEnabled.value;
  }
}

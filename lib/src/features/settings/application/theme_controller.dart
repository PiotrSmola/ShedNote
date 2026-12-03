// Stores the user's theme choice (follow the system, light or dark), maps it to Flutter's ThemeMode, and
// stores whether the festive variant of the palette is switched on.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';

enum AppThemeChoice { system, light, dark }

ThemeMode themeModeFor(AppThemeChoice choice) => switch (choice) {
  AppThemeChoice.system => ThemeMode.system,
  AppThemeChoice.light => ThemeMode.light,
  AppThemeChoice.dark => ThemeMode.dark,
};

class ThemeController extends Notifier<AppThemeChoice> {
  static const String preferenceKey = 'theme';

  @override
  AppThemeChoice build() {
    final stored = ref.watch(sharedPreferencesProvider).getString(preferenceKey);
    return AppThemeChoice.values.asNameMap()[stored] ?? AppThemeChoice.system;
  }

  Future<void> select(AppThemeChoice choice) async {
    state = choice;
    await ref.read(sharedPreferencesProvider).setString(preferenceKey, choice.name);
  }
}

final themeChoiceProvider = NotifierProvider<ThemeController, AppThemeChoice>(ThemeController.new);

class FestiveController extends Notifier<bool> {
  static const String preferenceKey = 'festive';

  @override
  bool build() => ref.watch(sharedPreferencesProvider).getBool(preferenceKey) ?? false;

  Future<void> select(bool enabled) async {
    state = enabled;
    await ref.read(sharedPreferencesProvider).setBool(preferenceKey, enabled);
  }
}

final festiveProvider = NotifierProvider<FestiveController, bool>(FestiveController.new);

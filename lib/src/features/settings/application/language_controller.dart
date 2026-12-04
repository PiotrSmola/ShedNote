// Stores the user's language choice (system, Polish or English) and maps it to the app locale, also for
// text built outside the widget tree (reminder notifications).

import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';

enum AppLanguage { system, polish, english }

const Locale polishLocale = Locale('pl');
const Locale englishLocale = Locale('en');

Locale? localeFor(AppLanguage language) => switch (language) {
  AppLanguage.system => null,
  AppLanguage.polish => polishLocale,
  AppLanguage.english => englishLocale,
};

Locale resolveAppLocale(Locale? deviceLocale) =>
    deviceLocale?.languageCode == polishLocale.languageCode ? polishLocale : englishLocale;

class LanguageController extends Notifier<AppLanguage> {
  static const String preferenceKey = 'language';

  @override
  AppLanguage build() {
    final stored = ref.watch(sharedPreferencesProvider).getString(preferenceKey);
    return AppLanguage.values.asNameMap()[stored] ?? AppLanguage.system;
  }

  Future<void> select(AppLanguage language) async {
    state = language;
    await ref.read(sharedPreferencesProvider).setString(preferenceKey, language.name);
  }
}

final languageProvider = NotifierProvider<LanguageController, AppLanguage>(LanguageController.new);

final appLocaleProvider = Provider<Locale>(
  (ref) => localeFor(ref.watch(languageProvider)) ?? resolveAppLocale(PlatformDispatcher.instance.locale),
);

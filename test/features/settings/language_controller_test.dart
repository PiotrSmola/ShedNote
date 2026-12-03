// Unit tests for language selection, persistence and system locale resolution.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shednote/src/features/settings/application/language_controller.dart';

import '../../helpers/test_app.dart';

void main() {
  test('resolveAppLocale picks Polish for Polish devices and English otherwise', () {
    expect(resolveAppLocale(const Locale('pl', 'PL')), polishLocale);
    expect(resolveAppLocale(const Locale('de')), englishLocale);
    expect(resolveAppLocale(null), englishLocale);
  });

  test('defaults to system and persists the selection', () async {
    final harness = await TestHarness.create();
    final container = harness.container();
    expect(container.read(languageProvider), AppLanguage.system);

    await container.read(languageProvider.notifier).select(AppLanguage.polish);

    expect(container.read(languageProvider), AppLanguage.polish);
    expect(harness.preferences.getString(LanguageController.preferenceKey), 'polish');
  });

  test('restores a stored selection and ignores unknown values', () async {
    final stored = await TestHarness.create(preferences: {LanguageController.preferenceKey: 'english'});
    expect(stored.container().read(languageProvider), AppLanguage.english);

    final unknown = await TestHarness.create(preferences: {LanguageController.preferenceKey: 'klingon'});
    expect(unknown.container().read(languageProvider), AppLanguage.system);
  });
}

// Widget tests for the settings screen: switching the language, the theme and the festive variant applies
// immediately.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shednote/src/core/theme/app_theme.dart';
import 'package:shednote/src/core/widgets/festive_decorations.dart';

import '../../helpers/test_app.dart';

void main() {
  setUp(() {
    PackageInfo.setMockInitialValues(
      appName: 'ShedNote',
      packageName: 'com.piotrsmola.shednote',
      version: '0.1.0',
      buildNumber: '1',
      buildSignature: '',
    );
  });

  testWidgets('selecting Polski switches the UI to Polish', (tester) async {
    final harness = await TestHarness.create(preferences: {'language': 'english'});
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Polski'));
    await tester.pumpAndSettle();

    expect(find.text('Ustawienia'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Wersja 0.1.0'), 200);
    expect(find.text('Wersja 0.1.0'), findsOneWidget);
    expect(harness.preferences.getString('language'), 'polish');

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Rzeczy'), findsWidgets);
  });

  testWidgets('selecting Dark switches the app to the dark theme and remembers it', (tester) async {
    final harness = await TestHarness.create(preferences: {'language': 'english'});
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(find.byType(Scaffold).first)).brightness, Brightness.light);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    expect(Theme.of(tester.element(find.text('Appearance'))).brightness, Brightness.dark);
    expect(harness.preferences.getString('theme'), 'dark');
  });

  testWidgets('the Festive switch adds Christmas decorations to Start and remembers it', (tester) async {
    final harness = await TestHarness.create(preferences: {'language': 'english'});
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(FestiveSprig)), Size.zero);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Festive'), 200);
    await tester.tap(find.text('Festive'));
    await tester.pumpAndSettle();
    expect(harness.preferences.getBool('festive'), isTrue);
    expect(Theme.of(tester.element(find.text('Festive'))).extension<FestiveDecor>(), isNotNull);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(FestiveSprig)).width, greaterThan(0));
  });
}

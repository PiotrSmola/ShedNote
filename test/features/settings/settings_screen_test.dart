// Widget test for the settings screen: switching the language updates the whole UI immediately.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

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
    expect(find.text('Version 0.1.0'), findsOneWidget);

    await tester.tap(find.text('Polski'));
    await tester.pumpAndSettle();

    expect(find.text('Ustawienia'), findsOneWidget);
    expect(find.text('Wersja 0.1.0'), findsOneWidget);
    expect(harness.preferences.getString('language'), 'polish');

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Rzeczy'), findsWidgets);
  });
}

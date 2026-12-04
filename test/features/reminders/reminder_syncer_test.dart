// Widget tests for keeping notifications in step: the permission is asked once, the set follows the data,
// and switching reminders off in Settings clears it.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shednote/src/features/upkeep/data/upkeep_repository.dart';
import 'package:shednote/src/features/upkeep/domain/upkeep_draft.dart';
import 'package:shednote/src/features/upkeep/domain/upkeep_kind.dart';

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

  UpkeepDraft draft(String name, DateTime due) =>
      UpkeepDraft(name: name, kind: UpkeepKind.other, intervalMonths: 12, nextDueAt: due);

  testWidgets('nothing to remind about asks for no permission', (tester) async {
    final harness = await TestHarness.create(preferences: {'language': 'english'});
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();
    expect(harness.reminders.current, isEmpty);
    expect(harness.reminders.permissionRequests, 0);
  });

  testWidgets('the permission is asked once and the set follows new data', (tester) async {
    final harness = await TestHarness.create(preferences: {'language': 'english'});
    final repository = UpkeepRepository(harness.database, clock: () => harness.now);
    await repository.insert(draft('Gutters', DateTime(2026, 6, 1)));
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();
    expect(harness.reminders.current, hasLength(2));

    await tester.runAsync(() => repository.insert(draft('Water filter', DateTime(2026, 7, 1))));
    await tester.pumpAndSettle();
    expect(harness.reminders.current, hasLength(4));
    expect(harness.reminders.permissionRequests, 1);
  });

  testWidgets('a failing permission request still schedules the reminders', (tester) async {
    final harness = await TestHarness.create(preferences: {'language': 'english'});
    harness.reminders.permissionError = StateError('request in progress');
    await UpkeepRepository(
      harness.database,
      clock: () => harness.now,
    ).insert(draft('Gutters', DateTime(2026, 6, 1)));
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();
    expect(harness.reminders.permissionRequests, 1);
    expect(harness.reminders.current, hasLength(2));
  });

  testWidgets('switching reminders off clears them and on asks for the permission again', (tester) async {
    final harness = await TestHarness.create(preferences: {'language': 'english'});
    await UpkeepRepository(
      harness.database,
      clock: () => harness.now,
    ).insert(draft('Gutters', DateTime(2026, 6, 1)));
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();
    expect(harness.reminders.current, hasLength(2));

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Due-date notifications'), 200);
    await tester.tap(find.text('Due-date notifications'));
    await tester.pumpAndSettle();
    expect(harness.reminders.current, isEmpty);
    expect(harness.preferences.getBool('reminders'), isFalse);

    await tester.tap(find.text('Due-date notifications'));
    await tester.pumpAndSettle();
    expect(harness.reminders.current, hasLength(2));
    expect(harness.reminders.permissionRequests, 2);
    expect(find.byType(SwitchListTile), findsWidgets);
  });
}

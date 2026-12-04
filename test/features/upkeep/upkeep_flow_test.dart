// Widget tests for the upkeep scenario: schedule the chimney sweep from a template, mark it done, see it on
// Start, and get notifications planned seven days and one day before.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shednote/src/features/upkeep/data/upkeep_repository.dart';
import 'package:shednote/src/features/upkeep/domain/upkeep_draft.dart';
import 'package:shednote/src/features/upkeep/domain/upkeep_kind.dart';

import '../../helpers/test_app.dart';

void main() {
  testWidgets('schedule the chimney sweep from a template and mark it done', (tester) async {
    final harness = await TestHarness.create(preferences: {'language': 'english'});
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();
    await openTab(tester, 'Upkeep');

    expect(find.textContaining('Nothing scheduled yet'), findsOneWidget);
    await tester.tap(find.text('Add the first one'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chimney sweep inspection'));
    await tester.pumpAndSettle();
    expect(find.text('New upkeep'), findsOneWidget);
    expect(find.text('Every 12 months'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    await tester.pumpAndSettle();

    var task = (await harness.database.select(harness.database.upkeepTasks).get()).single;
    expect(
      (task.name, task.kind, task.nextDueAt),
      ('Chimney sweep inspection', 'chimney_sweep', DateTime(2027, 5, 10)),
    );
    expect(harness.reminders.current.map((r) => r.at), [DateTime(2027, 5, 3, 9), DateTime(2027, 5, 9, 9)]);
    expect(harness.reminders.permissionRequests, 1);

    await tester.tap(find.text('Chimney sweep inspection'));
    await tester.pumpAndSettle();
    expect(find.text('Not done yet.'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Mark as done'));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Save')));
    await tester.pumpAndSettle();

    expect(find.text('Not done yet.'), findsNothing);
    final log = await harness.database.select(harness.database.upkeepLog).get();
    expect(log.single.doneAt, DateTime(2026, 5, 10));
    task = (await harness.database.select(harness.database.upkeepTasks).get()).single;
    expect(task.nextDueAt, DateTime(2027, 5, 10));
  });

  testWidgets('upkeep due this week shows on Start and opens from there', (tester) async {
    final harness = await TestHarness.create(preferences: {'language': 'english'});
    await UpkeepRepository(harness.database, clock: () => harness.now).insert(
      UpkeepDraft(
        name: 'Boiler service',
        kind: UpkeepKind.boilerService,
        intervalMonths: 12,
        nextDueAt: DateTime(2026, 5, 12),
      ),
    );
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();

    expect(find.text('Upkeep within 30 days'), findsOneWidget);
    await tester.ensureVisible(find.text('Boiler service'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Boiler service'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'Mark as done'), findsOneWidget);
    expect(harness.reminders.current.map((r) => r.title), ['Tomorrow: Boiler service']);
  });

  testWidgets('editing a finished one-off keeps it finished', (tester) async {
    final harness = await TestHarness.create(preferences: {'language': 'english'});
    final repository = UpkeepRepository(harness.database, clock: () => harness.now);
    final id = await repository.insert(
      UpkeepDraft(name: 'Roof check', kind: UpkeepKind.other, intervalMonths: null, nextDueAt: harness.now),
    );
    await repository.markDone(id, harness.now);
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();
    await openTab(tester, 'Upkeep');

    await tester.tap(find.text('Roof check'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Name'), 'Roof inspection');
    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    await tester.pumpAndSettle();

    final task = (await harness.database.select(harness.database.upkeepTasks).get()).single;
    expect((task.name, task.nextDueAt), ('Roof inspection', null));
  });
}

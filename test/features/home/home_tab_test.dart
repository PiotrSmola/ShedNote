// Widget tests for the Start tab: date at the top, counts that open their tab, the attention list, five
// pro tips, the first-run welcome, the backup reminder and the side rail on wide screens.

import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shednote/src/app/app.dart';
import 'package:shednote/src/features/backup/ui/backup_actions.dart';
import 'package:shednote/src/features/home/application/home_providers.dart';
import 'package:shednote/src/features/items/data/items_repository.dart';
import 'package:shednote/src/features/loans/data/loans_repository.dart';
import 'package:shednote/src/features/loans/domain/loan_draft.dart';

import '../../helpers/test_app.dart';

Widget _app(TestHarness harness) => ProviderScope(
  overrides: [...harness.overrides, randomProvider.overrideWithValue(Random(7))],
  child: const ShedNoteApp(),
);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('pl');
  });

  testWidgets('first run shows the date, a welcome card and five tips', (tester) async {
    final harness = await TestHarness.create(preferences: {'language': 'english'});
    await tester.pumpWidget(_app(harness));
    await tester.pumpAndSettle();

    expect(find.text('Sunday, May 10, 2026'), findsOneWidget);
    expect(find.text('Welcome to your notebook'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Pro tips'), 300, scrollable: find.byType(Scrollable).first);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.lightbulb_outline), findsNWidgets(5));
  });

  testWidgets('counts and overdue loans are shown and open their tab', (tester) async {
    final harness = await TestHarness.create(preferences: {'language': 'polish'});
    final items = ItemsRepository(harness.database, clock: () => harness.now);
    final jigsaw = await items.insert(name: 'Wyrzynarka', homePlace: 'Garaż', note: '');
    await LoansRepository(harness.database).create(
      LoanDraft.lentOut(
        itemId: jigsaw,
        person: 'Marek',
        lentAt: DateTime(2026, 4, 1),
        dueAt: DateTime(2026, 5, 1),
      ),
    );
    await tester.pumpWidget(_app(harness));
    await tester.pumpAndSettle();

    expect(find.text('Niedziela, 10 maja 2026'), findsOneWidget);
    expect(find.text('Wymaga uwagi'), findsOneWidget);
    expect(find.textContaining('Marek'), findsWidgets);
    expect(find.bySemanticsLabel('U innych: 1'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Rzeczy: 1'));
    await tester.pumpAndSettle();
    expect(find.text('Dodaj rzecz'), findsOneWidget);
  });

  testWidgets('wide screens use a navigation rail instead of the bottom bar', (tester) async {
    tester.view.physicalSize = const Size(2000, 1200);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final harness = await TestHarness.create(preferences: {'language': 'english'});
    await tester.pumpWidget(_app(harness));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('the backup reminder shows only when a backup is due and leaves no slot otherwise', (
    tester,
  ) async {
    final due = await TestHarness.create(preferences: {'language': 'english'});
    await ItemsRepository(
      due.database,
      clock: () => due.now,
    ).insert(name: 'Spade', homePlace: 'Shed', note: '');
    await tester.pumpWidget(_app(due));
    await tester.pumpAndSettle();
    expect(find.text('No backup yet'), findsOneWidget);
    expect(find.text('Back up now'), findsOneWidget);

    final recent = await TestHarness.create(
      preferences: {'language': 'english', 'lastBackupAt': DateTime(2026, 5, 1).toUtc().toIso8601String()},
    );
    await ItemsRepository(
      recent.database,
      clock: () => recent.now,
    ).insert(name: 'Spade', homePlace: 'Shed', note: '');
    await tester.pumpWidget(_app(recent));
    await tester.pumpAndSettle();
    expect(find.text('No backup yet'), findsNothing);
    expect(find.byType(BackupReminderCard), findsNothing);
  });
}

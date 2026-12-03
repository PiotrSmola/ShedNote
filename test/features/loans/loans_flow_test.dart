// Widget tests for the stage 2 scenario: lend the jigsaw to Mark, find it by his name, remind him,
// take it back; record a ladder borrowed from a neighbour.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shednote/src/features/items/data/items_repository.dart';

import '../../helpers/test_app.dart';

void main() {
  testWidgets('lend, search by person, remind and mark returned', (tester) async {
    final harness = await TestHarness.create(preferences: {'language': 'english'});
    await ItemsRepository(
      harness.database,
      clock: () => harness.now,
    ).insert(name: 'Jigsaw', homePlace: 'Garage · shelf', note: '');
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();
    await openTab(tester, 'Items');

    await tester.tap(find.text('Jigsaw'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Lend'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Lent to'), 'Mark');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(find.text('Lent out to Mark'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Mark as returned'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('With Mark'), findsOneWidget);

    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'mark');
    await tester.pumpAndSettle();
    expect(find.text('Jigsaw'), findsWidgets);
    expect(find.text('Loans'), findsOneWidget);

    await tester.tap(find.text('To Mark · Since May 10, 2026'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remind'));
    await tester.pumpAndSettle();
    expect(harness.sharer.shared.single, contains('Jigsaw'));

    await tester.tap(find.widgetWithText(FilledButton, 'Mark as returned'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Returned May 10, 2026'), findsOneWidget);
  });

  testWidgets('a borrowed ladder appears under Borrowed', (tester) async {
    final harness = await TestHarness.create(preferences: {'language': 'english'});
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();

    await openTab(tester, 'Loans');
    await tester.tap(find.text('Borrowed'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Add borrowed'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'What did you borrow?'), 'Ladder');
    await tester.enterText(find.widgetWithText(TextFormField, 'Borrowed from'), 'Neighbour');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(find.text('Ladder'), findsOneWidget);
    expect(find.text('From Neighbour · Since May 10, 2026'), findsOneWidget);

    await tester.tap(find.text('Lent out'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing is lent out right now.'), findsOneWidget);
  });

  testWidgets('a borrowed loan can be edited from its details', (tester) async {
    final harness = await TestHarness.create(preferences: {'language': 'english'});
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();

    await openTab(tester, 'Loans');
    await tester.tap(find.text('Borrowed'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Add borrowed'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'What did you borrow?'), 'Ladder');
    await tester.enterText(find.widgetWithText(TextFormField, 'Borrowed from'), 'Neighbour');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ladder'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
    expect(find.text('Edit loan'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'What did you borrow?'), 'Long ladder');
    await tester.enterText(find.widgetWithText(TextFormField, 'Borrowed from'), 'Zofia');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(find.text('Long ladder'), findsOneWidget);
    expect(find.text('Zofia'), findsOneWidget);
    final loan = await harness.database.select(harness.database.loans).getSingle();
    expect(loan.itemName, 'Long ladder');
  });
}

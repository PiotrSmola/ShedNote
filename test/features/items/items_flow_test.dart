// Widget tests for the items tab: empty state, adding an item, validation and the Polish UI.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:shednote/src/features/items/data/items_repository.dart';

import '../../helpers/test_app.dart';

void main() {
  testWidgets('empty list offers to add the first item', (tester) async {
    final harness = await TestHarness.create(preferences: {'language': 'english'});
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();
    await openTab(tester, 'Items');

    expect(find.text('Add your first item'), findsOneWidget);
    expect(find.text('Items'), findsWidgets);
  });

  testWidgets('adding an item shows it in the list with its place', (tester) async {
    final harness = await TestHarness.create(preferences: {'language': 'english'});
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();
    await openTab(tester, 'Items');

    await tester.tap(find.text('Add your first item'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Name'), 'Jigsaw');
    await tester.enterText(find.widgetWithText(TextFormField, 'Home place'), 'Garage · shelf');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(find.text('Jigsaw'), findsOneWidget);
    expect(find.text('Garage · shelf'), findsOneWidget);

    await tester.tap(find.text('Jigsaw'));
    await tester.pumpAndSettle();
    expect(find.text('In place'), findsOneWidget);
  });

  testWidgets('saving without required fields shows validation messages', (tester) async {
    final harness = await TestHarness.create(preferences: {'language': 'english'});
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();
    await openTab(tester, 'Items');

    await tester.tap(find.text('Add your first item'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a name'), findsOneWidget);
    expect(find.text('Enter where it is kept'), findsOneWidget);
  });

  testWidgets('Polish language shows Polish labels', (tester) async {
    final harness = await TestHarness.create(preferences: {'language': 'polish'});
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();

    await openTab(tester, 'Rzeczy');
    expect(find.text('Dodaj pierwszą rzecz'), findsOneWidget);
  });

  testWidgets('picking an icon stores it with the item', (tester) async {
    final harness = await TestHarness.create(preferences: {'language': 'english'});
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();
    await openTab(tester, 'Items');

    await tester.tap(find.text('Add your first item'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Name'), 'Ladder');
    await tester.enterText(find.widgetWithText(TextFormField, 'Home place'), 'Shed');
    await tester.scrollUntilVisible(find.text('Choose icon'), 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Choose icon'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Ladder'));
    await tester.pumpAndSettle();
    expect(find.text('Ladder'), findsWidgets);
    await tester.scrollUntilVisible(
      find.widgetWithText(FilledButton, 'Save'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    final item = await harness.database.select(harness.database.items).getSingle();
    expect(item.icon, 'ladder');
  });

  testWidgets('place chips narrow the list to one place', (tester) async {
    final harness = await TestHarness.create(preferences: {'language': 'english'});
    final repository = ItemsRepository(harness.database, clock: () => harness.now);
    await repository.insert(name: 'Ladder', homePlace: 'Shed', note: '');
    await repository.insert(name: 'Drill', homePlace: 'Garage', note: '');
    await repository.insert(name: 'Saw', homePlace: 'Garage', note: '');
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();
    await openTab(tester, 'Items');

    expect(find.widgetWithText(ChoiceChip, 'All places'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Garage'));
    await tester.pumpAndSettle();
    expect(find.text('Drill'), findsOneWidget);
    expect(find.text('Saw'), findsOneWidget);
    expect(find.text('Ladder'), findsNothing);

    await tester.tap(find.widgetWithText(ChoiceChip, 'All places'));
    await tester.pumpAndSettle();
    expect(find.text('Ladder'), findsOneWidget);
  });

  testWidgets('one place only shows no chips', (tester) async {
    final harness = await TestHarness.create(preferences: {'language': 'english'});
    await ItemsRepository(
      harness.database,
      clock: () => harness.now,
    ).insert(name: 'Ladder', homePlace: 'Shed', note: '');
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();
    await openTab(tester, 'Items');
    expect(find.byType(ChoiceChip), findsNothing);
  });
}

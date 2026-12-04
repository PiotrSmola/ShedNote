// Widget tests for wide windows: items and loans open their details beside the list, deleting the shown
// item clears the detail pane, a foldable's hinge decides where the panes split, and content stays clear
// of a display cutout in landscape.

import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shednote/src/features/items/data/items_repository.dart';
import 'package:shednote/src/features/loans/data/loans_repository.dart';
import 'package:shednote/src/features/loans/domain/loan_draft.dart';

import '../../helpers/test_app.dart';

void main() {
  Future<TestHarness> seed() async {
    final harness = await TestHarness.create(preferences: {'language': 'english'});
    final items = ItemsRepository(harness.database, clock: () => harness.now);
    await items.insert(name: 'Drill', homePlace: 'Garage', note: 'Cordless');
    await items.insert(name: 'Ladder', homePlace: 'Shed', note: '');
    await LoansRepository(harness.database)
        .create(LoanDraft.borrowed(itemName: 'Mower', owner: 'Neighbour', lentAt: harness.now));
    return harness;
  }

  void wide(WidgetTester tester, {List<DisplayFeature> features = const []}) {
    tester.view.physicalSize = const Size(2400, 1600);
    tester.view.devicePixelRatio = 2;
    tester.view.displayFeatures = features;
    addTearDown(tester.view.reset);
  }

  testWidgets('tapping an item shows it beside the list and deleting it clears the pane', (tester) async {
    wide(tester);
    final harness = await seed();
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();
    await openTab(tester, 'Items');

    expect(find.text('Choose an item to see its details.'), findsOneWidget);
    await tester.tap(find.text('Drill'));
    await tester.pumpAndSettle();
    expect(find.text('Cordless'), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);
    expect(tester.widget<ListTile>(find.widgetWithText(ListTile, 'Drill')).selected, isTrue);

    await tester.tap(find.byTooltip('More actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Drill'), findsNothing);
    expect(find.text('Choose an item to see its details.'), findsOneWidget);
  });

  testWidgets('loans open beside the list', (tester) async {
    wide(tester);
    final harness = await seed();
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();
    await openTab(tester, 'Loans');
    await tester.tap(find.text('Borrowed'));
    await tester.pumpAndSettle();

    expect(find.text('Choose a loan to see its details.'), findsOneWidget);
    await tester.tap(find.text('Mower'));
    await tester.pumpAndSettle();
    expect(find.text('Neighbour'), findsOneWidget);
    expect(find.byTooltip('Edit'), findsOneWidget);
  });

  testWidgets('a vertical hinge splits the panes at the hinge', (tester) async {
    wide(
      tester,
      features: const [
        DisplayFeature(
          bounds: Rect.fromLTWH(700, 0, 20, 800),
          type: DisplayFeatureType.hinge,
          state: DisplayFeatureState.postureFlat,
        ),
      ],
    );
    final harness = await seed();
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();
    await openTab(tester, 'Items');
    await tester.pumpAndSettle();

    final list = tester.getRect(find.byType(ListView).first);
    final hint = tester.getRect(find.text('Choose an item to see its details.'));
    expect(list.right, moreOrLessEquals(700, epsilon: 1));
    expect(hint.left, greaterThan(720));
  });

  testWidgets('a landscape cutout and the gesture area never cover content', (tester) async {
    tester.view.physicalSize = const Size(2340, 1080);
    tester.view.devicePixelRatio = 2.75;
    tester.view.padding = const FakeViewPadding(right: 132, bottom: 66);
    tester.view.viewPadding = const FakeViewPadding(right: 132, bottom: 66);
    addTearDown(tester.view.reset);
    final harness = await seed();
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();
    await openTab(tester, 'Items');
    expect(tester.getRect(find.byType(FloatingActionButton)).bottom, lessThanOrEqualTo((1080 - 66) / 2.75));
    expect(tester.getRect(find.byType(ListView).first).bottom, lessThanOrEqualTo((1080 - 66) / 2.75));
    await tester.tap(find.text('Drill'));
    await tester.pumpAndSettle();

    const safeRight = (2340 - 132) / 2.75;
    expect(tester.getRect(find.text('Cordless')).right, lessThanOrEqualTo(safeRight));
    expect(tester.getRect(find.byTooltip('More actions')).right, lessThanOrEqualTo(2340 / 2.75));
  });
}

// Widget tests for the circuits tab: adding a switchboard and circuit, placing a marker on the photo and
// opening a circuit from search with its marker highlighted.

import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shednote/src/core/database/app_database.dart';
import 'package:shednote/src/features/circuits/ui/board_screen.dart';
import 'package:shednote/src/features/circuits/ui/widgets/board_photo_viewer.dart';

import '../../helpers/test_app.dart';

Future<int> _seedBoardWithPhoto(TestHarness harness) {
  const relative = 'photos/board.png';
  File('${harness.storage.photosDirectory.path}/board.png').writeAsBytesSync([0]);
  return harness.database
      .into(harness.database.boards)
      .insert(
        BoardsCompanion.insert(
          name: 'Garage',
          photoPath: const Value(relative),
          photoWidth: const Value(400),
          photoHeight: const Value(300),
          searchText: 'garage',
          createdAt: harness.now,
        ),
      );
}

Future<int> _seedCircuit(TestHarness harness, int boardId, {double? x, double? y}) {
  return harness.database
      .into(harness.database.circuits)
      .insert(
        CircuitsCompanion.insert(
          boardId: boardId,
          number: 3,
          name: 'Garden',
          feeds: const Value('Pump'),
          x: Value(x),
          y: Value(y),
          searchText: 'garden pump',
        ),
      );
}

void main() {
  testWidgets('adds a switchboard without a photo and a circuit to it', (tester) async {
    final harness = await TestHarness.create(preferences: {'language': 'english'});
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Circuits'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add first switchboard'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Name'), 'House');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(find.text('House'), findsOneWidget);
    expect(find.text('Add a photo of the switchboard to mark where each circuit is.'), findsOneWidget);

    await tester.tap(find.text('Add circuit'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextFormField, '1'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'Name'), 'Kitchen sockets');
    await tester.enterText(find.widgetWithText(TextFormField, 'What it powers'), 'Fridge, kettle');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(find.text('Kitchen sockets'), findsOneWidget);
    expect(find.text('Fridge, kettle'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('1 circuit'), findsOneWidget);
  });

  testWidgets('places an unplaced circuit with one tap on the photo', (tester) async {
    final harness = await TestHarness.create(preferences: {'language': 'english'});
    final boardId = await _seedBoardWithPhoto(harness);
    final circuitId = await _seedCircuit(harness, boardId);
    await tester.pumpWidget(harness.screen(BoardScreen(boardId: boardId)));
    await tester.pumpAndSettle();

    expect(find.text('Not marked on the photo'), findsOneWidget);
    await tester.tap(find.descendant(of: find.byType(ListTile), matching: find.byTooltip('More actions')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mark on photo'));
    await tester.pumpAndSettle();
    expect(find.text('Tap the photo where breaker 3 is.'), findsOneWidget);

    await tester.tapAt(tester.getCenter(find.byType(BoardPhotoViewer)));
    await tester.pumpAndSettle();

    final circuit = await (harness.database.select(
      harness.database.circuits,
    )..where((t) => t.id.equals(circuitId))).getSingle();
    expect(circuit.x, closeTo(0.5, 0.01));
    expect(circuit.y, closeTo(0.5, 0.01));
    expect(find.text('Not marked on the photo'), findsNothing);
    expect(
      find.descendant(of: find.byType(BoardPhotoViewer), matching: find.byType(CircuitMarker)),
      findsOneWidget,
    );
  });

  testWidgets('search opens the switchboard with the found circuit highlighted', (tester) async {
    final harness = await TestHarness.create(preferences: {'language': 'english'});
    final boardId = await _seedBoardWithPhoto(harness);
    await _seedCircuit(harness, boardId, x: 0.2, y: 0.4);
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'pump');
    await tester.pumpAndSettle();
    expect(find.text('Breaker 3 · Garage\nPump'), findsOneWidget);

    await tester.tap(find.text('Garden'));
    await tester.pumpAndSettle();
    final markers = tester.widgetList<CircuitMarker>(find.byType(CircuitMarker));
    expect(markers.where((m) => m.highlighted).length, 2);
  });
}

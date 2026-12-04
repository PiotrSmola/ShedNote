// Widget tests for switchboard export from the board menu: printing opens the print dialog with the board
// name, and PNG sharing renders the sheet into images.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shednote/src/core/paper/paper_output.dart';
import 'package:shednote/src/features/circuits/data/boards_repository.dart';
import 'package:shednote/src/features/circuits/domain/circuit_drafts.dart';
import 'package:shednote/src/features/circuits/ui/board_screen.dart';

import '../../helpers/test_app.dart';

void main() {
  Future<TestHarness> seeded() async {
    final harness = await TestHarness.create(preferences: {'language': 'english'});
    final boards = BoardsRepository(harness.database, clock: () => harness.now);
    final id = await boards.insertBoard(name: 'House – ground floor');
    await boards.insertCircuit(id, CircuitDraft(number: 1, name: 'Kitchen sockets', feeds: 'Fridge'));
    return harness;
  }

  testWidgets('Print sends the A4 sheet to the print dialog', (tester) async {
    final harness = await seeded();
    await tester.pumpWidget(harness.screen(const BoardScreen(boardId: 1)));
    await tester.pumpAndSettle();

    await tester.tap(find.descendant(of: find.byType(AppBar), matching: find.byTooltip('More actions')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Print or save PDF'));
    await waitUntil(tester, () => harness.paper.printed.isNotEmpty);

    final (job, pdf) = harness.paper.printed.single;
    expect(job, 'House – ground floor');
    expect(String.fromCharCodes(pdf.take(5)), '%PDF-');
  });

  testWidgets('Share image renders the sheet to PNG with an ASCII file name', (tester) async {
    final harness = await seeded();
    await tester.pumpWidget(harness.screen(const BoardScreen(boardId: 1)));
    await tester.pumpAndSettle();

    await tester.tap(find.descendant(of: find.byType(AppBar), matching: find.byTooltip('More actions')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Share image (PNG)'));
    await waitUntil(tester, () => harness.paper.shared.isNotEmpty);

    final file = harness.paper.shared.single.$1.single;
    expect((file.name, file.mimeType), ('house-ground-floor.png', PaperFile.pngType));
    expect(find.byType(SnackBar), findsNothing);
  });
}

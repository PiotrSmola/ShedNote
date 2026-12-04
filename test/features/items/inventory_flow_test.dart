// Widget test for the inventory export: on the Items tab the print menu shares the inventory as a PDF; the
// action is not offered on other tabs.

import 'package:flutter_test/flutter_test.dart';
import 'package:shednote/src/core/paper/paper_output.dart';
import 'package:shednote/src/features/items/data/items_repository.dart';

import '../../helpers/test_app.dart';

void main() {
  testWidgets('Items offers sharing the inventory as a PDF', (tester) async {
    final harness = await TestHarness.create(preferences: {'language': 'english'});
    await ItemsRepository(
      harness.database,
      clock: () => harness.now,
    ).insert(name: 'Spade', homePlace: 'Shed', note: '');
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();
    expect(find.byTooltip('Item inventory'), findsNothing);

    await openTab(tester, 'Items');
    await tester.tap(find.byTooltip('Item inventory'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Share PDF'));
    await waitUntil(tester, () => harness.paper.shared.isNotEmpty);

    final file = harness.paper.shared.single.$1.single;
    expect((file.name, file.mimeType), ('item-inventory.pdf', PaperFile.pdfType));
  });
}

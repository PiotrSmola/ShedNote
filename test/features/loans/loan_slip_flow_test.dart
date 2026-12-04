// Widget test for sharing a loan slip: the QR action renders the slip and hands one PNG to the share sheet
// together with the slip text.

import 'package:flutter_test/flutter_test.dart';
import 'package:shednote/src/core/paper/paper_output.dart';
import 'package:shednote/src/features/items/data/items_repository.dart';
import 'package:shednote/src/features/loans/data/loans_repository.dart';
import 'package:shednote/src/features/loans/domain/loan_draft.dart';
import 'package:shednote/src/features/loans/ui/loan_detail_screen.dart';

import '../../helpers/test_app.dart';

void main() {
  testWidgets('the QR action shares the loan slip as a PNG', (tester) async {
    final harness = await TestHarness.create(preferences: {'language': 'english'});
    final itemId = await ItemsRepository(
      harness.database,
      clock: () => harness.now,
    ).insert(name: 'Jigsaw', homePlace: 'Garage', note: '');
    final loanId = await LoansRepository(harness.database)
        .create(LoanDraft.lentOut(itemId: itemId, person: 'Mark', lentAt: harness.now));
    await tester.pumpWidget(harness.screen(LoanDetailScreen(loanId: loanId)));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Share loan slip'));
    await waitUntil(tester, () => harness.paper.shared.isNotEmpty);

    final (files, text) = harness.paper.shared.single;
    expect(files.single.name, 'loan-slip.png');
    expect(files.single.mimeType, PaperFile.pngType);
    expect(text, contains('Lent to: Mark'));
    expect(harness.paper.rasterized, [220]);
  });
}

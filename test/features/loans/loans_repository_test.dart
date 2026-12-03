// Unit tests for loans: lending rules, editing, ordering, returns, lendable items, people and item renames.

import 'package:flutter_test/flutter_test.dart';
import 'package:shednote/src/core/database/app_database.dart';
import 'package:shednote/src/features/items/data/items_repository.dart';
import 'package:shednote/src/features/loans/data/loans_repository.dart';
import 'package:shednote/src/features/loans/domain/loan_draft.dart';
import 'package:shednote/src/features/loans/domain/loan_errors.dart';
import 'package:shednote/src/features/loans/domain/loan_status.dart';

import '../../helpers/test_app.dart';

void main() {
  late AppDatabase db;
  late ItemsRepository items;
  late LoansRepository loans;
  final may10 = DateTime(2026, 5, 10);

  setUp(() {
    db = createTestDatabase();
    items = ItemsRepository(db, clock: () => may10);
    loans = LoansRepository(db);
  });
  tearDown(() => db.close());

  Future<int> addItem(String name) => items.insert(name: name, homePlace: 'Garage', note: '');

  test('lending stores the item name and folded search text', () async {
    final jigsaw = await addItem('Wyrzynarka');
    final id = await loans.create(LoanDraft.lentOut(itemId: jigsaw, person: ' Marek ', lentAt: may10));
    final loan = await loans.watchById(id).first;
    expect(loan!.itemName, 'Wyrzynarka');
    expect(loan.person, 'Marek');
    expect(loan.searchText, 'wyrzynarka marek');
  });

  test('lending an item that is already lent out is rejected', () async {
    final jigsaw = await addItem('Jigsaw');
    await loans.create(LoanDraft.lentOut(itemId: jigsaw, person: 'Mark', lentAt: may10));
    await expectLater(
      () => loans.create(LoanDraft.lentOut(itemId: jigsaw, person: 'Anna', lentAt: may10)),
      throwsA(isA<ItemAlreadyLentException>()),
    );
  });

  test('lending a missing item is rejected', () async {
    await expectLater(
      () => loans.create(LoanDraft.lentOut(itemId: 999, person: 'Mark', lentAt: may10)),
      throwsA(isA<ItemNotFoundException>()),
    );
  });

  test('invalid drafts are rejected', () async {
    await expectLater(
      () => loans.create(LoanDraft.borrowed(itemName: ' ', owner: 'Neighbour', lentAt: may10)),
      throwsArgumentError,
    );
    await expectLater(
      () => loans.create(
        LoanDraft.borrowed(
          itemName: 'Ladder',
          owner: 'Neighbour',
          lentAt: may10,
          dueAt: may10.subtract(const Duration(days: 1)),
        ),
      ),
      throwsArgumentError,
    );
  });

  test('borrowed loans are listed separately and do not enter the inventory', () async {
    await loans.create(LoanDraft.borrowed(itemName: 'Ladder', owner: 'Neighbour', lentAt: may10));
    expect(await loans.watchByDirection(LoanDirection.borrowed).first, hasLength(1));
    expect(await loans.watchByDirection(LoanDirection.lentOut).first, isEmpty);
    expect(await items.watchAll().first, isEmpty);
  });

  test('lists active loans first, newest first, then history by return date', () async {
    final a = await loans.create(LoanDraft.borrowed(itemName: 'A', owner: 'X', lentAt: DateTime(2026, 1, 1)));
    final b = await loans.create(LoanDraft.borrowed(itemName: 'B', owner: 'X', lentAt: DateTime(2026, 2, 1)));
    await loans.create(LoanDraft.borrowed(itemName: 'C', owner: 'X', lentAt: DateTime(2026, 3, 1)));
    await loans.create(LoanDraft.borrowed(itemName: 'D', owner: 'X', lentAt: DateTime(2026, 4, 1)));
    await loans.markReturned(a, DateTime(2026, 5, 1));
    await loans.markReturned(b, DateTime(2026, 6, 1));
    final names = (await loans.watchByDirection(LoanDirection.borrowed).first).map((l) => l.itemName);
    expect(names, ['D', 'C', 'B', 'A']);
  });

  test('marking returned frees the item and never dates the return before the loan', () async {
    final jigsaw = await addItem('Jigsaw');
    final id = await loans.create(LoanDraft.lentOut(itemId: jigsaw, person: 'Mark', lentAt: may10));
    expect(await loans.watchLendableItems().first, isEmpty);

    await loans.markReturned(id, DateTime(2026, 5, 1));

    final loan = await loans.watchById(id).first;
    expect(loan!.returnedAt, may10);
    expect(loan.isActive, isFalse);
    expect((await loans.watchLendableItems().first).map((i) => i.id), [jigsaw]);
  });

  test('markItemReturned closes the active loan of an item', () async {
    final jigsaw = await addItem('Jigsaw');
    await loans.create(LoanDraft.lentOut(itemId: jigsaw, person: 'Mark', lentAt: may10));
    await loans.markItemReturned(jigsaw, may10);
    expect((await items.watchById(jigsaw).first)!.isLent, isFalse);
    expect(await loans.watchForItem(jigsaw).first, hasLength(1));
  });

  test('people suggestions are distinct and sorted', () async {
    await loans.create(LoanDraft.borrowed(itemName: 'Ladder', owner: 'Łukasz', lentAt: may10));
    await loans.create(LoanDraft.borrowed(itemName: 'Saw', owner: 'Anna', lentAt: may10));
    await loans.create(LoanDraft.borrowed(itemName: 'Rake', owner: 'Anna', lentAt: may10));
    expect(await loans.watchPeople().first, ['Anna', 'Łukasz']);
  });

  test('renaming an item updates its loans and their search text', () async {
    final id = await addItem('Jigsaw');
    final loanId = await loans.create(LoanDraft.lentOut(itemId: id, person: 'Mark', lentAt: may10));
    await items.update(id, name: 'Wyrzynarka', homePlace: 'Garage', note: '');
    final loan = await loans.watchById(loanId).first;
    expect(loan!.itemName, 'Wyrzynarka');
    expect(loan.searchText, 'wyrzynarka mark');
  });

  group('loan status', () {
    Loan loanWith({DateTime? dueAt, DateTime? returnedAt}) => Loan(
      id: 1,
      direction: LoanDirection.lentOut,
      itemId: 1,
      itemName: 'Jigsaw',
      person: 'Mark',
      lentAt: may10,
      dueAt: dueAt,
      returnedAt: returnedAt,
      note: '',
      searchText: '',
    );

    test('is overdue only after the due day has passed', () {
      final loan = loanWith(dueAt: DateTime(2026, 5, 12, 18));
      expect(loan.isOverdueOn(DateTime(2026, 5, 12, 23, 59)), isFalse);
      expect(loan.isOverdueOn(DateTime(2026, 5, 13, 0, 1)), isTrue);
    });

    test('returned or undated loans are never overdue', () {
      expect(loanWith().isOverdueOn(DateTime(2030)), isFalse);
      expect(loanWith(dueAt: may10, returnedAt: may10).isOverdueOn(DateTime(2030)), isFalse);
    });
  });

  test('editing a borrowed loan changes its name, person, dates, note and search text', () async {
    final id = await loans.create(LoanDraft.borrowed(itemName: 'Ladder', owner: 'Neighbour', lentAt: may10));
    await loans.update(
      id,
      LoanEdit(
        itemName: ' Długa drabina ',
        person: 'Zofia',
        lentAt: DateTime(2026, 5, 8),
        dueAt: DateTime(2026, 6, 1),
        note: ' Oddać czystą ',
      ),
    );
    final loan = (await loans.watchById(id).first)!;
    expect(loan.itemName, 'Długa drabina');
    expect(loan.person, 'Zofia');
    expect(loan.lentAt, DateTime(2026, 5, 8));
    expect(loan.dueAt, DateTime(2026, 6, 1));
    expect(loan.note, 'Oddać czystą');
    expect(loan.searchText, 'dluga drabina zofia oddac czysta');
  });

  test('editing a lent-out loan keeps the item name', () async {
    final jigsaw = await addItem('Jigsaw');
    final id = await loans.create(LoanDraft.lentOut(itemId: jigsaw, person: 'Mark', lentAt: may10));
    await loans.update(id, LoanEdit(itemName: 'Other', person: 'Anna', lentAt: may10));
    final loan = (await loans.watchById(id).first)!;
    expect(loan.itemName, 'Jigsaw');
    expect(loan.person, 'Anna');
    expect(loan.itemId, jigsaw);
  });

  test('editing rejects a loan date after the return, missing loans and invalid edits', () async {
    final id = await loans.create(LoanDraft.borrowed(itemName: 'Ladder', owner: 'Neighbour', lentAt: may10));
    await loans.markReturned(id, DateTime(2026, 5, 12, 18));
    await expectLater(
      () => loans.update(id, LoanEdit(person: 'Neighbour', lentAt: DateTime(2026, 5, 13))),
      throwsA(isA<LentAfterReturnException>()),
    );
    await loans.update(id, LoanEdit(person: 'Neighbour', lentAt: DateTime(2026, 5, 12)));
    await expectLater(
      () => loans.update(999, LoanEdit(person: 'Neighbour', lentAt: may10)),
      throwsA(isA<LoanNotFoundException>()),
    );
    await expectLater(() => loans.update(id, LoanEdit(person: ' ', lentAt: may10)), throwsArgumentError);
    await expectLater(
      () => loans.update(id, LoanEdit(person: 'N', lentAt: may10, dueAt: DateTime(2026, 5, 1))),
      throwsArgumentError,
    );
  });
}

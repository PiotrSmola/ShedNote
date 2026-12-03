// Schema-level guarantees: one active loan per item, borrowed loans without item ids, foreign key actions
// and marker coordinate bounds.

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart' show SqliteException;
import 'package:flutter_test/flutter_test.dart';
import 'package:shednote/src/core/database/app_database.dart';

import '../helpers/test_app.dart';

void main() {
  late AppDatabase db;
  final now = DateTime(2026, 5, 10);

  setUp(() => db = createTestDatabase());
  tearDown(() => db.close());

  Future<int> insertItem(String name) => db
      .into(db.items)
      .insert(
        ItemsCompanion.insert(
          name: name,
          homePlace: 'Garage',
          searchText: name,
          createdAt: now,
          updatedAt: now,
        ),
      );

  Future<int> insertLoan({
    required LoanDirection direction,
    int? itemId,
    DateTime? returnedAt,
    DateTime? dueAt,
  }) => db
      .into(db.loans)
      .insert(
        LoansCompanion.insert(
          direction: direction,
          itemId: Value(itemId),
          itemName: 'Jigsaw',
          person: 'Mark',
          lentAt: now,
          dueAt: Value(dueAt),
          returnedAt: Value(returnedAt),
          searchText: 'jigsaw mark',
        ),
      );

  test('allows only one active loan per item', () async {
    final itemId = await insertItem('Jigsaw');
    await insertLoan(direction: LoanDirection.lentOut, itemId: itemId);
    await expectLater(
      () => insertLoan(direction: LoanDirection.lentOut, itemId: itemId),
      throwsA(isA<SqliteException>()),
    );
  });

  test('allows a new loan after the previous one is returned', () async {
    final itemId = await insertItem('Jigsaw');
    await insertLoan(direction: LoanDirection.lentOut, itemId: itemId, returnedAt: now);
    await insertLoan(direction: LoanDirection.lentOut, itemId: itemId);
    expect(await db.select(db.loans).get(), hasLength(2));
  });

  test('rejects a borrowed loan that points to an own item', () async {
    final itemId = await insertItem('Ladder');
    await expectLater(
      () => insertLoan(direction: LoanDirection.borrowed, itemId: itemId),
      throwsA(isA<SqliteException>()),
    );
  });

  test('rejects a lent-out loan without an item', () async {
    await expectLater(() => insertLoan(direction: LoanDirection.lentOut), throwsA(isA<SqliteException>()));
  });

  test('rejects a due date before the loan date', () async {
    final itemId = await insertItem('Jigsaw');
    await expectLater(
      () => insertLoan(
        direction: LoanDirection.lentOut,
        itemId: itemId,
        dueAt: now.subtract(const Duration(days: 1)),
      ),
      throwsA(isA<SqliteException>()),
    );
  });

  test('deleting an item keeps its closed loans without the reference', () async {
    final itemId = await insertItem('Jigsaw');
    final loanId = await insertLoan(direction: LoanDirection.lentOut, itemId: itemId, returnedAt: now);
    await (db.delete(db.items)..where((t) => t.id.equals(itemId))).go();
    final loan = await (db.select(db.loans)..where((t) => t.id.equals(loanId))).getSingle();
    expect(loan.itemId, isNull);
    expect(loan.itemName, 'Jigsaw');
  });

  test('deleting a board deletes its circuits', () async {
    final boardId = await db
        .into(db.boards)
        .insert(BoardsCompanion.insert(name: 'House', searchText: 'house', createdAt: now));
    await db
        .into(db.circuits)
        .insert(
          CircuitsCompanion.insert(boardId: boardId, number: 1, name: 'Sockets', searchText: 'sockets'),
        );
    await (db.delete(db.boards)..where((t) => t.id.equals(boardId))).go();
    expect(await db.select(db.circuits).get(), isEmpty);
  });

  test('rejects marker coordinates outside the image', () async {
    final boardId = await db
        .into(db.boards)
        .insert(BoardsCompanion.insert(name: 'House', searchText: 'house', createdAt: now));
    await expectLater(
      () => db
          .into(db.circuits)
          .insert(
            CircuitsCompanion.insert(
              boardId: boardId,
              number: 1,
              name: 'Sockets',
              searchText: 'sockets',
              x: const Value(1.2),
              y: const Value(0.5),
            ),
          ),
      throwsA(isA<SqliteException>()),
    );
  });
}

// Database access for loans: lists per direction, per-item history, people suggestions,
// lending with the one-active-loan rule, editing, returns and deletion.

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/search/fold_for_search.dart';
import '../../../core/time/dates.dart';
import '../domain/loan_draft.dart';
import '../domain/loan_errors.dart';
import '../domain/loan_status.dart';

class LoansRepository {
  LoansRepository(this._db);

  final AppDatabase _db;

  Stream<List<Loan>> watchByDirection(LoanDirection direction) {
    final query = _db.select(_db.loans)..where((t) => t.direction.equalsValue(direction));
    return query.watch().map((loans) => loans..sort(compareLoansForList));
  }

  Stream<List<Loan>> watchForItem(int itemId) {
    final query = _db.select(_db.loans)
      ..where((t) => t.itemId.equals(itemId))
      ..orderBy([(t) => OrderingTerm.desc(t.lentAt), (t) => OrderingTerm.desc(t.id)]);
    return query.watch();
  }

  Stream<Loan?> watchById(int id) {
    return (_db.select(_db.loans)..where((t) => t.id.equals(id))).watchSingleOrNull();
  }

  Stream<List<String>> watchPeople() {
    final query = _db.selectOnly(_db.loans, distinct: true)..addColumns([_db.loans.person]);
    return query.watch().map(
      (rows) => rows.map((row) => row.read(_db.loans.person)!).toList()..sort(compareForSorting),
    );
  }

  Stream<List<Item>> watchLendableItems() {
    final activeItemIds = _db.selectOnly(_db.loans)
      ..addColumns([_db.loans.itemId])
      ..where(_db.loans.returnedAt.isNull() & _db.loans.itemId.isNotNull());
    final query = _db.select(_db.items)..where((t) => t.id.isNotInQuery(activeItemIds));
    return query.watch().map((items) => items..sort((a, b) => compareForSorting(a.name, b.name)));
  }

  Future<int> create(LoanDraft draft) {
    if (!draft.isValid) {
      throw ArgumentError.value(draft, 'draft', 'Incomplete loan');
    }
    return _db.transaction(() async {
      final itemName = await _resolveItemName(draft);
      final itemId = draft.itemId;
      if (itemId != null && await _hasActiveLoan(itemId)) {
        throw ItemAlreadyLentException(itemId);
      }
      return _db
          .into(_db.loans)
          .insert(
            LoansCompanion.insert(
              direction: draft.direction,
              itemId: Value(draft.itemId),
              itemName: itemName,
              person: draft.person,
              lentAt: draft.lentAt,
              dueAt: Value(draft.dueAt),
              note: Value(draft.note),
              searchText: buildSearchText([itemName, draft.person, draft.note]),
            ),
          );
    });
  }

  Future<void> update(int id, LoanEdit edit) {
    if (!edit.isValid) {
      throw ArgumentError.value(edit, 'edit', 'Incomplete loan');
    }
    return _db.transaction(() async {
      final loan = await (_db.select(_db.loans)..where((t) => t.id.equals(id))).getSingleOrNull();
      if (loan == null) throw LoanNotFoundException(id);
      final returnedAt = loan.returnedAt;
      if (returnedAt != null && dateOnly(edit.lentAt).isAfter(dateOnly(returnedAt))) {
        throw LentAfterReturnException(id);
      }
      final itemName = loan.direction == LoanDirection.borrowed
          ? edit.itemName ?? loan.itemName
          : loan.itemName;
      await (_db.update(_db.loans)..where((t) => t.id.equals(id))).write(
        LoansCompanion(
          itemName: Value(itemName),
          person: Value(edit.person),
          lentAt: Value(edit.lentAt),
          dueAt: Value(edit.dueAt),
          note: Value(edit.note),
          searchText: Value(buildSearchText([itemName, edit.person, edit.note])),
        ),
      );
    });
  }

  Future<bool> _hasActiveLoan(int itemId) async {
    final active =
        await (_db.select(_db.loans)
              ..where((t) => t.itemId.equals(itemId) & t.returnedAt.isNull())
              ..limit(1))
            .getSingleOrNull();
    return active != null;
  }

  Future<String> _resolveItemName(LoanDraft draft) async {
    final itemId = draft.itemId;
    if (itemId == null) return draft.itemName;
    final item = await (_db.select(_db.items)..where((t) => t.id.equals(itemId))).getSingleOrNull();
    if (item == null) throw ItemNotFoundException(itemId);
    return item.name;
  }

  Future<void> markReturned(int id, DateTime at) async {
    final loan = await (_db.select(_db.loans)..where((t) => t.id.equals(id))).getSingleOrNull();
    if (loan == null || !loan.isActive) return;
    final returnedAt = at.isBefore(loan.lentAt) ? loan.lentAt : at;
    await (_db.update(_db.loans)..where((t) => t.id.equals(id) & t.returnedAt.isNull())).write(
      LoansCompanion(returnedAt: Value(returnedAt)),
    );
  }

  Future<void> markItemReturned(int itemId, DateTime at) async {
    final active =
        await (_db.select(_db.loans)
              ..where((t) => t.itemId.equals(itemId) & t.returnedAt.isNull())
              ..limit(1))
            .getSingleOrNull();
    if (active != null) await markReturned(active.id, at);
  }

  Future<void> delete(int id) async {
    await (_db.delete(_db.loans)..where((t) => t.id.equals(id))).go();
  }
}

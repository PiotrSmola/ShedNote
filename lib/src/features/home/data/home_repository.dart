// Read-only queries for the Start tab: counts, loans and upkeep that need attention and recently added items.

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../items/domain/item_overview.dart';
import '../domain/home_summary.dart';

class HomeRepository {
  HomeRepository(this._db);

  final AppDatabase _db;

  Stream<HomeCounts> watchCounts(DateTime upkeepSoonBy) {
    return _db
        .customSelect(
          'SELECT '
          '(SELECT COUNT(*) FROM items) AS items, '
          "(SELECT COUNT(*) FROM loans WHERE returned_at IS NULL AND direction = 'lentOut') AS lent_out, "
          "(SELECT COUNT(*) FROM loans WHERE returned_at IS NULL AND direction = 'borrowed') AS borrowed, "
          '(SELECT COUNT(*) FROM boards) AS boards, '
          '(SELECT COUNT(*) FROM upkeep_tasks) AS upkeep, '
          '(SELECT COUNT(*) FROM upkeep_tasks WHERE next_due_at <= ?) AS upkeep_soon',
          variables: [Variable<DateTime>(upkeepSoonBy)],
          readsFrom: {_db.items, _db.loans, _db.boards, _db.upkeepTasks},
        )
        .watchSingle()
        .map(
          (row) => HomeCounts(
            items: row.read<int>('items'),
            lentOut: row.read<int>('lent_out'),
            borrowed: row.read<int>('borrowed'),
            boards: row.read<int>('boards'),
            upkeep: row.read<int>('upkeep'),
            upkeepSoon: row.read<int>('upkeep_soon'),
          ),
        );
  }

  Stream<List<Loan>> watchLoansDueBy(DateTime lastDay) {
    final query = _db.select(_db.loans)
      ..where((t) => t.returnedAt.isNull() & t.dueAt.isSmallerOrEqualValue(lastDay))
      ..orderBy([(t) => OrderingTerm.asc(t.dueAt), (t) => OrderingTerm.asc(t.id)]);
    return query.watch();
  }

  Stream<List<UpkeepTask>> watchUpkeepDueBy(DateTime lastDay) {
    final query = _db.select(_db.upkeepTasks)
      ..where((t) => t.nextDueAt.isSmallerOrEqualValue(lastDay))
      ..orderBy([(t) => OrderingTerm.asc(t.nextDueAt), (t) => OrderingTerm.asc(t.id)]);
    return query.watch();
  }

  Stream<List<ItemOverview>> watchRecentItems(int limit) {
    final loans = _db.loans;
    final query =
        _db.select(_db.items).join([
            leftOuterJoin(loans, loans.itemId.equalsExp(_db.items.id) & loans.returnedAt.isNull()),
          ])
          ..orderBy([OrderingTerm.desc(_db.items.createdAt), OrderingTerm.desc(_db.items.id)])
          ..limit(limit);
    return query.watch().map(
      (rows) => rows
          .map((row) => ItemOverview(item: row.readTable(_db.items), activeLoan: row.readTableOrNull(loans)))
          .toList(),
    );
  }
}

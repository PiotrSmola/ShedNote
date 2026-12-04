// Global search over folded `search_text` columns: items (also by the person holding them), loans, upkeep
// schedules, switchboards by name and circuits by name or what they power.

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/search/fold_for_search.dart';
import '../../items/domain/item_overview.dart';
import '../../loans/domain/loan_status.dart';
import '../../upkeep/domain/upkeep_schedule.dart';
import '../domain/circuit_hit.dart';

class SearchRepository {
  SearchRepository(this._db);

  static const int resultLimit = 50;

  final AppDatabase _db;

  Stream<List<ItemOverview>> watchItems(String query) {
    final pattern = containsPattern(query);
    final loans = _db.loans;
    final items = _db.items;
    final select =
        _db.select(items).join([
            leftOuterJoin(loans, loans.itemId.equalsExp(items.id) & loans.returnedAt.isNull()),
          ])
          ..where(
            items.searchText.like(pattern, escapeChar: likeEscapeChar) |
                loans.searchText.like(pattern, escapeChar: likeEscapeChar),
          )
          ..orderBy([OrderingTerm.asc(items.searchText), OrderingTerm.asc(items.id)])
          ..limit(resultLimit);
    return select.watch().map(
      (rows) =>
          rows
              .map((row) => ItemOverview(item: row.readTable(items), activeLoan: row.readTableOrNull(loans)))
              .toList()
            ..sort((a, b) => compareForSorting(a.item.name, b.item.name)),
    );
  }

  Stream<List<Loan>> watchLoans(String query) {
    final pattern = containsPattern(query);
    final select = _db.select(_db.loans)
      ..where((t) => t.searchText.like(pattern, escapeChar: likeEscapeChar))
      ..orderBy([
        (t) => OrderingTerm.desc(t.returnedAt.isNull()),
        (t) => OrderingTerm.desc(t.returnedAt),
        (t) => OrderingTerm.desc(t.lentAt),
        (t) => OrderingTerm.desc(t.id),
      ])
      ..limit(resultLimit);
    return select.watch().map((loans) => loans..sort(compareLoansForList));
  }

  Stream<List<UpkeepTask>> watchUpkeep(String query) {
    final select = _db.select(_db.upkeepTasks)
      ..where((t) => t.searchText.like(containsPattern(query), escapeChar: likeEscapeChar))
      ..orderBy([
        (t) => OrderingTerm.asc(t.nextDueAt.isNull()),
        (t) => OrderingTerm.asc(t.nextDueAt),
        (t) => OrderingTerm.asc(t.id),
      ])
      ..limit(resultLimit);
    return select.watch().map(
      (tasks) => tasks..sort((a, b) => compareByDue(a.nextDueAt, a.id, b.nextDueAt, b.id)),
    );
  }

  Stream<List<CircuitHit>> watchCircuits(String query) {
    final pattern = containsPattern(query);
    final circuits = _db.circuits;
    final boards = _db.boards;
    final select = _db.select(circuits).join([innerJoin(boards, boards.id.equalsExp(circuits.boardId))])
      ..where(circuits.searchText.like(pattern, escapeChar: likeEscapeChar))
      ..orderBy([
        OrderingTerm.asc(boards.searchText),
        OrderingTerm.asc(circuits.number),
        OrderingTerm.asc(circuits.id),
      ])
      ..limit(resultLimit);
    return select.watch().map(
      (rows) => rows
          .map((row) => CircuitHit(circuit: row.readTable(circuits), board: row.readTable(boards)))
          .toList(),
    );
  }

  Stream<List<Board>> watchBoards(String query) {
    final select = _db.select(_db.boards)
      ..where((t) => t.searchText.like(containsPattern(query), escapeChar: likeEscapeChar))
      ..orderBy([(t) => OrderingTerm.asc(t.searchText), (t) => OrderingTerm.asc(t.id)])
      ..limit(resultLimit);
    return select.watch();
  }
}

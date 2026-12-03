// Global search over folded `search_text` columns: items (also by the person holding them) and loans.

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/search/fold_for_search.dart';
import '../../items/domain/item_overview.dart';
import '../../loans/domain/loan_status.dart';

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
}

// Database access for items: watching the list with current loan status, place suggestions and writes.

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/search/fold_for_search.dart';
import '../domain/item_errors.dart';
import '../domain/item_overview.dart';

export '../domain/item_errors.dart';

class ItemsRepository {
  ItemsRepository(this._db, {required this._clock});

  final AppDatabase _db;
  final DateTime Function() _clock;

  JoinedSelectStatement<HasResultSet, dynamic> _overviewQuery() {
    return _db.select(_db.items).join([
      leftOuterJoin(_db.loans, _db.loans.itemId.equalsExp(_db.items.id) & _db.loans.returnedAt.isNull()),
    ]);
  }

  ItemOverview _toOverview(TypedResult row) {
    return ItemOverview(item: row.readTable(_db.items), activeLoan: row.readTableOrNull(_db.loans));
  }

  Stream<List<ItemOverview>> watchAll() {
    return _overviewQuery().watch().map(
      (rows) => rows.map(_toOverview).toList()..sort((a, b) => compareForSorting(a.item.name, b.item.name)),
    );
  }

  Stream<ItemOverview?> watchById(int id) {
    final query = _overviewQuery()..where(_db.items.id.equals(id));
    return query.watchSingleOrNull().map((row) => row == null ? null : _toOverview(row));
  }

  Stream<List<String>> watchPlaces() {
    final query = _db.selectOnly(_db.items, distinct: true)..addColumns([_db.items.homePlace]);
    return query.watch().map(
      (rows) => rows.map((row) => row.read(_db.items.homePlace)!).toList()..sort(compareForSorting),
    );
  }

  Future<Item?> findById(int id) {
    return (_db.select(_db.items)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<int> insert({
    required String name,
    required String homePlace,
    required String note,
    String? photoPath,
    String? icon,
  }) {
    final now = _clock();
    return _db
        .into(_db.items)
        .insert(
          ItemsCompanion.insert(
            name: name,
            homePlace: homePlace,
            note: Value(note),
            photoPath: Value(photoPath),
            icon: Value(icon),
            searchText: buildSearchText([name, homePlace, note]),
            createdAt: now,
            updatedAt: now,
          ),
        );
  }

  Future<void> update(
    int id, {
    required String name,
    required String homePlace,
    required String note,
    String? photoPath,
    String? icon,
  }) async {
    await _db.transaction(() async {
      await _writeItem(id, name: name, homePlace: homePlace, note: note, photoPath: photoPath, icon: icon);
      await _renameInLoans(id, name);
    });
  }

  Future<void> _writeItem(
    int id, {
    required String name,
    required String homePlace,
    required String note,
    String? photoPath,
    String? icon,
  }) async {
    await (_db.update(_db.items)..where((t) => t.id.equals(id))).write(
      ItemsCompanion(
        name: Value(name),
        homePlace: Value(homePlace),
        note: Value(note),
        photoPath: Value(photoPath),
        icon: Value(icon),
        searchText: Value(buildSearchText([name, homePlace, note])),
        updatedAt: Value(_clock()),
      ),
    );
  }

  Future<void> _renameInLoans(int itemId, String name) async {
    final loans = await (_db.select(_db.loans)..where((t) => t.itemId.equals(itemId))).get();
    for (final loan in loans.where((loan) => loan.itemName != name)) {
      await (_db.update(_db.loans)..where((t) => t.id.equals(loan.id))).write(
        LoansCompanion(
          itemName: Value(name),
          searchText: Value(buildSearchText([name, loan.person, loan.note])),
        ),
      );
    }
  }

  Future<void> delete(int id) {
    return _db.transaction(() async {
      final activeLoan =
          await (_db.select(_db.loans)
                ..where((t) => t.itemId.equals(id) & t.returnedAt.isNull())
                ..limit(1))
              .getSingleOrNull();
      if (activeLoan != null) {
        throw ItemHasActiveLoanException(id);
      }
      await (_db.delete(_db.items)..where((t) => t.id.equals(id))).go();
    });
  }
}

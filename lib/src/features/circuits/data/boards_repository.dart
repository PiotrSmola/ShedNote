// Database access for switchboards and their circuits: lists, details, writes and marker positions.

import 'dart:ui';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/search/fold_for_search.dart';
import '../domain/board_overview.dart';
import '../domain/circuit_drafts.dart';

class BoardsRepository {
  BoardsRepository(this._db, {required this._clock});

  final AppDatabase _db;
  final DateTime Function() _clock;

  Stream<List<BoardOverview>> watchAll() {
    final count = _db.circuits.id.count();
    final query =
        _db.select(_db.boards).join([
            leftOuterJoin(_db.circuits, _db.circuits.boardId.equalsExp(_db.boards.id), useColumns: false),
          ])
          ..addColumns([count])
          ..groupBy([_db.boards.id]);
    return query.watch().map(
      (rows) =>
          rows
              .map(
                (row) => BoardOverview(board: row.readTable(_db.boards), circuitCount: row.read(count) ?? 0),
              )
              .toList()
            ..sort((a, b) => compareForSorting(a.board.name, b.board.name)),
    );
  }

  Stream<Board?> watchBoard(int id) =>
      (_db.select(_db.boards)..where((t) => t.id.equals(id))).watchSingleOrNull();

  Future<Board?> findBoard(int id) =>
      (_db.select(_db.boards)..where((t) => t.id.equals(id))).getSingleOrNull();

  Stream<List<Circuit>> watchCircuits(int boardId) {
    final query = _db.select(_db.circuits)
      ..where((t) => t.boardId.equals(boardId))
      ..orderBy([(t) => OrderingTerm.asc(t.number), (t) => OrderingTerm.asc(t.id)]);
    return query.watch();
  }

  Future<Circuit?> findCircuit(int id) =>
      (_db.select(_db.circuits)..where((t) => t.id.equals(id))).getSingleOrNull();

  Stream<List<String>> watchAreas() {
    final query = _db.selectOnly(_db.circuits, distinct: true)
      ..addColumns([_db.circuits.area])
      ..where(_db.circuits.area.equals('').not());
    return query.watch().map(
      (rows) => rows.map((row) => row.read(_db.circuits.area)!).toList()..sort(compareForSorting),
    );
  }

  Future<int> nextCircuitNumber(int boardId) async {
    final max = _db.circuits.number.max();
    final row =
        await (_db.selectOnly(_db.circuits)
              ..addColumns([max])
              ..where(_db.circuits.boardId.equals(boardId)))
            .getSingle();
    return (row.read(max) ?? 0) + 1;
  }

  Future<int> insertBoard({required String name, String? photoPath, Size? photoSize}) {
    return _db
        .into(_db.boards)
        .insert(
          BoardsCompanion.insert(
            name: name,
            photoPath: Value(photoPath),
            photoWidth: Value(photoSize?.width.round()),
            photoHeight: Value(photoSize?.height.round()),
            searchText: buildSearchText([name]),
            createdAt: _clock(),
          ),
        );
  }

  Future<void> updateBoard(
    int id, {
    required String name,
    required String? photoPath,
    required Size? photoSize,
    required bool photoChanged,
  }) {
    return _db.transaction(() async {
      await (_db.update(_db.boards)..where((t) => t.id.equals(id))).write(
        BoardsCompanion(
          name: Value(name),
          photoPath: Value(photoPath),
          photoWidth: Value(photoSize?.width.round()),
          photoHeight: Value(photoSize?.height.round()),
          searchText: Value(buildSearchText([name])),
        ),
      );
      if (photoChanged) {
        await (_db.update(
          _db.circuits,
        )..where((t) => t.boardId.equals(id))).write(const CircuitsCompanion(x: Value(null), y: Value(null)));
      }
    });
  }

  Future<void> deleteBoard(int id) async {
    await (_db.delete(_db.boards)..where((t) => t.id.equals(id))).go();
  }

  Future<int> insertCircuit(int boardId, CircuitDraft draft) async {
    _requireValid(draft);
    return _db
        .into(_db.circuits)
        .insert(
          CircuitsCompanion.insert(
            boardId: boardId,
            number: draft.number,
            name: draft.name,
            area: Value(draft.area),
            feeds: Value(draft.feeds),
            x: Value(draft.position?.dx),
            y: Value(draft.position?.dy),
            searchText: _circuitSearchText(draft),
          ),
        );
  }

  Future<void> updateCircuit(int id, CircuitDraft draft) async {
    _requireValid(draft);
    await (_db.update(_db.circuits)..where((t) => t.id.equals(id))).write(
      CircuitsCompanion(
        number: Value(draft.number),
        name: Value(draft.name),
        area: Value(draft.area),
        feeds: Value(draft.feeds),
        x: Value(draft.position?.dx),
        y: Value(draft.position?.dy),
        searchText: Value(_circuitSearchText(draft)),
      ),
    );
  }

  Future<void> placeCircuit(int id, Offset position) async {
    await (_db.update(_db.circuits)..where((t) => t.id.equals(id))).write(
      CircuitsCompanion(x: Value(position.dx.clamp(0.0, 1.0)), y: Value(position.dy.clamp(0.0, 1.0))),
    );
  }

  Future<void> deleteCircuit(int id) async {
    await (_db.delete(_db.circuits)..where((t) => t.id.equals(id))).go();
  }

  void _requireValid(CircuitDraft draft) {
    if (!draft.isValid) throw ArgumentError.value(draft, 'draft', 'Incomplete circuit');
  }

  String _circuitSearchText(CircuitDraft draft) => buildSearchText([draft.name, draft.area, draft.feeds]);
}

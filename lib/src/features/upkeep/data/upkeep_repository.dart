// Database access for upkeep schedules: the list in due order, one schedule with its history, subject
// suggestions, writes that keep search text current, and "mark as done" that logs and moves the next date.

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/search/fold_for_search.dart';
import '../../../core/time/dates.dart';
import '../domain/upkeep_draft.dart';
import '../domain/upkeep_schedule.dart';

class UpkeepRepository {
  UpkeepRepository(this._db, {required this._clock});

  final AppDatabase _db;
  final DateTime Function() _clock;

  Stream<List<UpkeepTask>> watchAll() => _db
      .select(_db.upkeepTasks)
      .watch()
      .map((tasks) => tasks..sort((a, b) => compareByDue(a.nextDueAt, a.id, b.nextDueAt, b.id)));

  Stream<UpkeepTask?> watchById(int id) =>
      (_db.select(_db.upkeepTasks)..where((t) => t.id.equals(id))).watchSingleOrNull();

  Stream<List<UpkeepLogEntry>> watchLog(int taskId) {
    final query = _db.select(_db.upkeepLog)
      ..where((t) => t.taskId.equals(taskId))
      ..orderBy([(t) => OrderingTerm.desc(t.doneAt), (t) => OrderingTerm.desc(t.id)]);
    return query.watch();
  }

  Stream<List<String>> watchSubjects() {
    final query = _db.selectOnly(_db.upkeepTasks, distinct: true)
      ..addColumns([_db.upkeepTasks.subject])
      ..where(_db.upkeepTasks.subject.equals('').not());
    return query.watch().map(
      (rows) => rows.map((row) => row.read(_db.upkeepTasks.subject)!).toList()..sort(compareForSorting),
    );
  }

  Future<int> insert(UpkeepDraft draft) async {
    _check(draft);
    return _db.transaction(() async {
      final id = await _db
          .into(_db.upkeepTasks)
          .insert(
            UpkeepTasksCompanion.insert(
              name: draft.name,
              kind: Value(draft.kind.key),
              subject: Value(draft.subject),
              intervalMonths: Value(draft.intervalMonths),
              nextDueAt: Value(draft.nextDueAt),
              note: Value(draft.note),
              searchText: _searchText(draft),
              createdAt: _clock(),
            ),
          );
      final lastDone = draft.lastDoneAt;
      if (lastDone != null) {
        await _db.into(_db.upkeepLog).insert(UpkeepLogCompanion.insert(taskId: id, doneAt: lastDone));
      }
      return id;
    });
  }

  Future<void> update(int id, UpkeepDraft draft) async {
    _check(draft);
    await (_db.update(_db.upkeepTasks)..where((t) => t.id.equals(id))).write(
      UpkeepTasksCompanion(
        name: Value(draft.name),
        kind: Value(draft.kind.key),
        subject: Value(draft.subject),
        intervalMonths: Value(draft.intervalMonths),
        nextDueAt: Value(draft.nextDueAt),
        note: Value(draft.note),
        searchText: Value(_searchText(draft)),
      ),
    );
  }

  Future<void> markDone(int id, DateTime doneAt, {String note = ''}) {
    return _db.transaction(() async {
      final task = await (_db.select(_db.upkeepTasks)..where((t) => t.id.equals(id))).getSingleOrNull();
      if (task == null) return;
      final day = dateOnly(doneAt);
      await _db
          .into(_db.upkeepLog)
          .insert(UpkeepLogCompanion.insert(taskId: id, doneAt: day, note: Value(note.trim())));
      await (_db.update(_db.upkeepTasks)..where((t) => t.id.equals(id))).write(
        UpkeepTasksCompanion(nextDueAt: Value(nextDueAfter(day, task.intervalMonths))),
      );
    });
  }

  Future<void> deleteLogEntry(int entryId) async {
    await (_db.delete(_db.upkeepLog)..where((t) => t.id.equals(entryId))).go();
  }

  Future<void> delete(int id) async {
    await (_db.delete(_db.upkeepTasks)..where((t) => t.id.equals(id))).go();
  }

  void _check(UpkeepDraft draft) {
    if (!draft.isValid) throw ArgumentError.value(draft, 'draft', 'Incomplete upkeep schedule');
  }

  String _searchText(UpkeepDraft draft) => buildSearchText([draft.name, draft.subject, draft.note]);
}

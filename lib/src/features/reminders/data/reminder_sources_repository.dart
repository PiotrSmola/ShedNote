// Reads everything that can have a reminder in one watched query: active loans with a due date and upkeep
// schedules with a next date. Re-emits whenever either table changes.

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/reminder_plan.dart';

class ReminderSourcesRepository {
  ReminderSourcesRepository(this._db);

  final AppDatabase _db;

  static const String _query =
      "SELECT 'loan' AS src, id, direction, item_name AS name, person AS detail, due_at AS due FROM loans "
      'WHERE returned_at IS NULL AND due_at IS NOT NULL '
      "UNION ALL SELECT 'upkeep' AS src, id, NULL AS direction, name, subject AS detail, next_due_at AS due "
      'FROM upkeep_tasks WHERE next_due_at IS NOT NULL';

  Stream<List<ReminderSource>> watchSources() {
    return _db
        .customSelect(_query, readsFrom: {_db.loans, _db.upkeepTasks})
        .watch()
        .map((rows) => [for (final row in rows) _toSource(row)]);
  }

  ReminderSource _toSource(QueryRow row) {
    final kind = switch ((row.read<String>('src'), row.readNullable<String>('direction'))) {
      ('upkeep', _) => ReminderSourceKind.upkeep,
      (_, 'borrowed') => ReminderSourceKind.borrowed,
      _ => ReminderSourceKind.lentOut,
    };
    return ReminderSource(
      kind: kind,
      id: row.read<int>('id'),
      name: row.read<String>('name'),
      detail: row.read<String>('detail'),
      due: row.read<DateTime>('due'),
    );
  }
}

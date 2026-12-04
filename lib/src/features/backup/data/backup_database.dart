// Database side of backup: a consistent copy of the live database (`VACUUM INTO`) and restoring every table
// from a checked copy in one transaction, so a failed restore leaves the current data untouched. Columns are
// matched by name because migrated and freshly created databases order them differently.

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';

class BackupDatabase {
  BackupDatabase(this._db);

  static const String _alias = 'restore_source';

  final AppDatabase _db;

  List<TableInfo<Table, Object?>> get _parentsFirst => [
    _db.items,
    _db.boards,
    _db.upkeepTasks,
    _db.loans,
    _db.circuits,
    _db.upkeepLog,
  ];

  Future<void> snapshotTo(String path) => _db.customStatement('VACUUM INTO ?', [path]);

  Future<void> restoreFrom(String path) async {
    final tables = _parentsFirst;
    await _db.customStatement('ATTACH DATABASE ? AS $_alias', [path]);
    try {
      await _db.transaction(() async {
        for (final table in tables.reversed) {
          await _db.customStatement('DELETE FROM main."${table.actualTableName}"');
        }
        for (final table in tables) {
          final columns = table.$columns.map((column) => '"${column.name}"').join(', ');
          final name = table.actualTableName;
          await _db.customStatement(
            'INSERT INTO main."$name" ($columns) SELECT $columns FROM $_alias."$name"',
          );
        }
      });
    } finally {
      await _db.customStatement('DETACH DATABASE $_alias');
    }
    _db.markTablesUpdated(tables);
  }
}

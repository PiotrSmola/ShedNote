// Database side of backup: a consistent copy of the live database (`VACUUM INTO`) and restoring every table
// from a checked copy in one transaction, so a failed restore leaves the current data untouched. Columns are
// matched by name because migrated and freshly created databases order them differently. Photo paths from
// the copy are kept only when they name a photo that was restored; anything else is cleared.

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/backup_rules.dart';

class BackupDatabase {
  BackupDatabase(this._db);

  static const String _alias = 'restore_source';
  static const String _lentOutTrigger = 'loans_lent_out_requires_item';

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

  Future<void> restoreFrom(String path, {required Set<String> availablePhotos}) async {
    final tables = _parentsFirst;
    await _db.customStatement('PRAGMA trusted_schema = OFF');
    await _db.customStatement('ATTACH DATABASE ? AS $_alias', [path]);
    try {
      await _db.transaction(() async {
        await _db.customStatement('DROP TRIGGER IF EXISTS $_lentOutTrigger');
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
        await _clearUnknownPhotos(availablePhotos);
        await _db.customStatement(AppDatabase.lentOutRequiresItemTrigger);
      });
    } finally {
      await _db.customStatement('DETACH DATABASE $_alias');
    }
    _db.markTablesUpdated(tables);
  }

  bool _isRestoredPhoto(String path, Set<String> availablePhotos) =>
      classifyBackupEntry(path) == BackupEntryKind.photo && availablePhotos.contains(path);

  Future<void> _clearUnknownPhotos(Set<String> availablePhotos) async {
    final items =
        await (_db.selectOnly(_db.items)
              ..addColumns([_db.items.id, _db.items.photoPath])
              ..where(_db.items.photoPath.isNotNull()))
            .get();
    for (final row in items) {
      if (_isRestoredPhoto(row.read(_db.items.photoPath)!, availablePhotos)) continue;
      await (_db.update(_db.items)..where((item) => item.id.equals(row.read(_db.items.id)!))).write(
        const ItemsCompanion(photoPath: Value(null)),
      );
    }
    final boards =
        await (_db.selectOnly(_db.boards)
              ..addColumns([_db.boards.id, _db.boards.photoPath])
              ..where(_db.boards.photoPath.isNotNull()))
            .get();
    for (final row in boards) {
      if (_isRestoredPhoto(row.read(_db.boards.photoPath)!, availablePhotos)) continue;
      await (_db.update(_db.boards)..where((board) => board.id.equals(row.read(_db.boards.id)!))).write(
        const BoardsCompanion(photoPath: Value(null), photoWidth: Value(null), photoHeight: Value(null)),
      );
    }
  }
}

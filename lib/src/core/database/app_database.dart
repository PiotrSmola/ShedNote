// The single drift database of the app: schema version, migrations and connection setup.

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'loan_direction.dart';
import 'tables.dart';

export 'loan_direction.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [Items, Loans, Boards, Circuits, UpkeepTasks, UpkeepLog])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  factory AppDatabase.atPath(String path) {
    return AppDatabase(
      driftDatabase(
        name: 'shednote',
        native: DriftNativeOptions(databasePath: () async => path),
      ),
    );
  }

  static const String lentOutRequiresItemTrigger = '''
CREATE TRIGGER loans_lent_out_requires_item BEFORE INSERT ON loans
WHEN NEW.direction = 'lentOut' AND NEW.item_id IS NULL
BEGIN
  SELECT RAISE(ABORT, 'a lent-out loan must reference an item');
END''';

  @override
  int get schemaVersion => 3;

  Future<Set<String>> referencedPhotoPaths() async {
    final itemPaths =
        await (selectOnly(items)
              ..addColumns([items.photoPath])
              ..where(items.photoPath.isNotNull()))
            .map((row) => row.read(items.photoPath)!)
            .get();
    final boardPaths =
        await (selectOnly(boards)
              ..addColumns([boards.photoPath])
              ..where(boards.photoPath.isNotNull()))
            .map((row) => row.read(boards.photoPath)!)
            .get();
    return {...itemPaths, ...boardPaths};
  }

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await customStatement(lentOutRequiresItemTrigger);
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.addColumn(items, items.icon);
        await m.addColumn(circuits, circuits.area);
      }
      if (from < 3) {
        await m.createTable(upkeepTasks);
        await m.createTable(upkeepLog);
        await m.createIndex(upkeepTasksNextDue);
        await m.createIndex(upkeepLogTask);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}

// Migration tests: databases created with the v1 and v2 schemas (fixtures) open with the current schema, keep
// their rows and constraints, and gain the new columns, tables, indexes and checks.

import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shednote/src/core/database/app_database.dart';

void main() {
  late Directory directory;

  setUp(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    directory = Directory.systemTemp.createTempSync('shednote_migration_');
    addTearDown(() => directory.deleteSync(recursive: true));
  });

  AppDatabase openV1Database() {
    final file = File('${directory.path}/v1.sqlite');
    return AppDatabase(
      NativeDatabase(
        file,
        setup: (raw) {
          raw.execute(File('test/core/fixtures/schema_v1.sql').readAsStringSync());
          final now = DateTime(2026, 5, 10).millisecondsSinceEpoch ~/ 1000;
          raw.execute(
            'INSERT INTO items (name, home_place, note, search_text, created_at, updated_at) '
            "VALUES ('Wyrzynarka', 'Garaż', '', 'wyrzynarka garaz', $now, $now)",
          );
          raw.execute(
            'INSERT INTO loans (direction, item_id, item_name, person, lent_at, search_text) '
            "VALUES ('lentOut', 1, 'Wyrzynarka', 'Marek', $now, 'wyrzynarka marek')",
          );
          raw.execute("INSERT INTO boards (name, search_text, created_at) VALUES ('Dom', 'dom', $now)");
          raw.execute(
            'INSERT INTO circuits (board_id, number, name, feeds, search_text) '
            "VALUES (1, 3, 'Ogród', 'Pompa', 'ogrod pompa')",
          );
          raw.execute('PRAGMA user_version = 1');
        },
      ),
    );
  }

  AppDatabase openV2Database() {
    final file = File('${directory.path}/v2.sqlite');
    return AppDatabase(
      NativeDatabase(
        file,
        setup: (raw) {
          raw.execute(File('test/core/fixtures/schema_v2.sql').readAsStringSync());
          final now = DateTime(2026, 11, 1).millisecondsSinceEpoch ~/ 1000;
          raw.execute(
            'INSERT INTO items (name, home_place, note, icon, search_text, created_at, updated_at) '
            "VALUES ('Wiertarka', 'Garaż', '', 'drill', 'wiertarka garaz', $now, $now)",
          );
          raw.execute('PRAGMA user_version = 2');
        },
      ),
    );
  }

  test('upgrades v2 to v3 with upkeep tables, indexes, checks and cascades', () async {
    final db = openV2Database();
    addTearDown(db.close);

    expect((await db.select(db.items).getSingle()).icon, 'drill');
    final indexes = await db.customSelect("PRAGMA index_list('upkeep_tasks')").get();
    expect(indexes.map((row) => row.read<String>('name')), contains('upkeep_tasks_next_due'));
    final logIndexes = await db.customSelect("PRAGMA index_list('upkeep_log')").get();
    expect(logIndexes.map((row) => row.read<String>('name')), contains('upkeep_log_task'));

    await expectLater(
      db.customStatement(
        'INSERT INTO upkeep_tasks (name, interval_months, search_text, created_at) '
        "VALUES ('Zero', 0, 'zero', 0)",
      ),
      throwsA(isA<SqliteException>()),
    );
    final taskId = await db
        .into(db.upkeepTasks)
        .insert(UpkeepTasksCompanion.insert(name: 'Kocioł', searchText: 'kociol', createdAt: DateTime(2026)));
    await db.into(db.upkeepLog).insert(UpkeepLogCompanion.insert(taskId: taskId, doneAt: DateTime(2026)));
    await (db.delete(db.upkeepTasks)..where((t) => t.id.equals(taskId))).go();
    expect(await db.select(db.upkeepLog).get(), isEmpty);

    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 3);
  });

  test('upgrades v1 to the current schema keeping data', () async {
    final db = openV1Database();
    addTearDown(db.close);

    expect(db.schemaVersion, greaterThanOrEqualTo(3));
    final item = await db.select(db.items).getSingle();
    expect((item.name, item.icon), ('Wyrzynarka', null));
    final circuit = await db.select(db.circuits).getSingle();
    expect((circuit.name, circuit.area, circuit.feeds), ('Ogród', '', 'Pompa'));
    expect((await db.select(db.loans).getSingle()).person, 'Marek');
    expect(await db.select(db.upkeepTasks).get(), isEmpty);
    final upkeepId = await db
        .into(db.upkeepTasks)
        .insert(
          UpkeepTasksCompanion.insert(name: 'Kominiarz', searchText: 'kominiarz', createdAt: DateTime(2026)),
        );
    await db.into(db.upkeepLog).insert(UpkeepLogCompanion.insert(taskId: upkeepId, doneAt: DateTime(2026)));
    expect((await db.select(db.upkeepTasks).getSingle()).kind, 'other');

    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), db.schemaVersion);
  });

  test('constraints from v1 still hold after the upgrade', () async {
    final db = openV1Database();
    addTearDown(db.close);

    await expectLater(
      db.customStatement(
        'INSERT INTO loans (direction, item_id, item_name, person, lent_at, search_text) '
        "VALUES ('lentOut', 1, 'Wyrzynarka', 'Ola', 0, '')",
      ),
      throwsA(isA<SqliteException>()),
    );
    await expectLater(
      db.customStatement(
        'INSERT INTO loans (direction, item_name, person, lent_at, search_text) '
        "VALUES ('lentOut', 'X', 'Ola', 0, '')",
      ),
      throwsA(isA<SqliteException>()),
    );
  });
}

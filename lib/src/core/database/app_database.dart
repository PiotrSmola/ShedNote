// The single drift database of the app: schema version, migrations and connection setup.

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'loan_direction.dart';
import 'tables.dart';

export 'loan_direction.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [Items, Loans, Boards, Circuits])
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

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}

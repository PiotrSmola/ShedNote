// Drift table definitions (schema v3): items with an optional symbol, loans, switchboards, circuits with
// the area they cover, upkeep schedules and their history (see docs/PLAN.md §4).

import 'package:drift/drift.dart';

import 'field_limits.dart';
import 'loan_direction.dart';

class Items extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: FieldLimits.shortText)();
  TextColumn get homePlace => text().withLength(min: 1, max: FieldLimits.shortText)();
  TextColumn get note => text().withLength(max: FieldLimits.longText).withDefault(const Constant(''))();
  TextColumn get photoPath => text().nullable()();
  TextColumn get icon => text().nullable()();
  TextColumn get searchText => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

@TableIndex.sql('CREATE UNIQUE INDEX loans_one_active_per_item ON loans (item_id) WHERE returned_at IS NULL')
@TableIndex(name: 'loans_returned_at', columns: {#returnedAt})
class Loans extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get direction => textEnum<LoanDirection>()();
  IntColumn get itemId => integer().nullable().references(Items, #id, onDelete: KeyAction.setNull)();
  TextColumn get itemName => text().withLength(min: 1, max: FieldLimits.shortText)();
  TextColumn get person => text().withLength(min: 1, max: FieldLimits.shortText)();
  DateTimeColumn get lentAt => dateTime()();
  DateTimeColumn get dueAt => dateTime().nullable()();
  DateTimeColumn get returnedAt => dateTime().nullable()();
  TextColumn get note => text().withDefault(const Constant(''))();
  TextColumn get searchText => text()();

  @override
  List<String> get customConstraints => [
    "CHECK (direction = 'lentOut' OR item_id IS NULL)",
    'CHECK (due_at IS NULL OR due_at >= lent_at)',
    'CHECK (returned_at IS NULL OR returned_at >= lent_at)',
  ];
}

class Boards extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: FieldLimits.shortText)();
  TextColumn get photoPath => text().nullable()();
  IntColumn get photoWidth => integer().nullable()();
  IntColumn get photoHeight => integer().nullable()();
  TextColumn get searchText => text()();
  DateTimeColumn get createdAt => dateTime()();
}

@TableIndex(name: 'circuits_board', columns: {#boardId})
class Circuits extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get boardId => integer().references(Boards, #id, onDelete: KeyAction.cascade)();
  IntColumn get number => integer()();
  TextColumn get name => text().withLength(min: 1, max: FieldLimits.shortText)();
  TextColumn get area => text().withLength(max: FieldLimits.shortText).withDefault(const Constant(''))();
  TextColumn get feeds => text().withDefault(const Constant(''))();
  RealColumn get x => real().nullable()();
  RealColumn get y => real().nullable()();
  TextColumn get searchText => text()();

  @override
  List<String> get customConstraints => [
    'CHECK ((x IS NULL AND y IS NULL) OR (x BETWEEN 0 AND 1 AND y BETWEEN 0 AND 1))',
  ];
}

@TableIndex(name: 'upkeep_tasks_next_due', columns: {#nextDueAt})
class UpkeepTasks extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: FieldLimits.shortText)();
  TextColumn get kind => text().withDefault(const Constant('other'))();
  TextColumn get subject => text().withLength(max: FieldLimits.shortText).withDefault(const Constant(''))();
  IntColumn get intervalMonths => integer().nullable()();
  DateTimeColumn get nextDueAt => dateTime().nullable()();
  TextColumn get note => text().withLength(max: FieldLimits.longText).withDefault(const Constant(''))();
  TextColumn get searchText => text()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  List<String> get customConstraints => ['CHECK (interval_months IS NULL OR interval_months > 0)'];
}

@DataClassName('UpkeepLogEntry')
@TableIndex(name: 'upkeep_log_task', columns: {#taskId})
class UpkeepLog extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get taskId => integer().references(UpkeepTasks, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get doneAt => dateTime()();
  TextColumn get note => text().withLength(max: FieldLimits.longText).withDefault(const Constant(''))();
}

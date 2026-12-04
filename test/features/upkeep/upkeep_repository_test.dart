// Unit tests for upkeep storage: creating with a last-done date, marking done, one-offs, search text,
// subjects, ordering and cascading deletes.

import 'package:flutter_test/flutter_test.dart';
import 'package:shednote/src/core/database/app_database.dart';
import 'package:shednote/src/features/upkeep/data/upkeep_repository.dart';
import 'package:shednote/src/features/upkeep/domain/upkeep_draft.dart';
import 'package:shednote/src/features/upkeep/domain/upkeep_kind.dart';

import '../../helpers/test_app.dart';

void main() {
  late AppDatabase db;
  late UpkeepRepository repository;
  final now = DateTime(2026, 5, 10, 12);

  setUp(() {
    db = createTestDatabase();
    repository = UpkeepRepository(db, clock: () => now);
  });
  tearDown(() => db.close());

  UpkeepDraft draft({
    String name = 'Przegląd kotła',
    String subject = 'Kotłownia',
    int? interval = 12,
    DateTime? due,
    DateTime? lastDone,
    String note = '',
  }) => UpkeepDraft(
    name: name,
    kind: UpkeepKind.boilerService,
    subject: subject,
    intervalMonths: interval,
    nextDueAt: due ?? DateTime(2026, 9, 1),
    lastDoneAt: lastDone,
    note: note,
  );

  test('insert stores the schedule and records the last completion in the history', () async {
    final id = await repository.insert(draft(lastDone: DateTime(2025, 9, 1, 14)));
    final task = await repository.watchById(id).first;
    expect(
      (task!.name, task.kind, task.intervalMonths, task.nextDueAt),
      ('Przegląd kotła', 'boiler_service', 12, DateTime(2026, 9, 1)),
    );
    final log = await repository.watchLog(id).first;
    expect(log.map((e) => e.doneAt), [DateTime(2025, 9, 1)]);
  });

  test('search text is folded from the name, subject and note on insert and update', () async {
    final id = await repository.insert(draft(note: 'Serwisant Łukasz'));
    var task = await repository.watchById(id).first;
    expect(task!.searchText, contains('kotlownia'));
    expect(task.searchText, contains('lukasz'));

    await repository.update(id, draft(name: 'Piec gazowy', subject: 'Piwnica'));
    task = await repository.watchById(id).first;
    expect(task!.searchText, contains('piwnica'));
    expect(task.searchText, isNot(contains('lukasz')));
  });

  test('marking done logs the day and moves the next date by the interval', () async {
    final id = await repository.insert(draft());
    await repository.markDone(id, DateTime(2026, 8, 20, 17), note: ' Wymiana uszczelki ');

    final task = await repository.watchById(id).first;
    expect(task!.nextDueAt, DateTime(2027, 8, 20));
    final log = await repository.watchLog(id).first;
    expect((log.single.doneAt, log.single.note), (DateTime(2026, 8, 20), 'Wymiana uszczelki'));
  });

  test('a one-off has no next date once done', () async {
    final id = await repository.insert(draft(interval: null));
    await repository.markDone(id, now);
    expect((await repository.watchById(id).first)!.nextDueAt, isNull);
  });

  test('editing a finished one-off keeps it finished', () async {
    final id = await repository.insert(draft(interval: null));
    await repository.markDone(id, now);
    await repository.update(
      id,
      UpkeepDraft(
        name: 'Przegląd kotła',
        kind: UpkeepKind.boilerService,
        intervalMonths: null,
        nextDueAt: null,
        note: 'Faktura w segregatorze',
      ),
    );
    final task = await repository.watchById(id).first;
    expect((task!.nextDueAt, task.note), (null, 'Faktura w segregatorze'));
  });

  test('lists schedules by due date with finished ones last', () async {
    final done = await repository.insert(draft(name: 'Jednorazowe', interval: null));
    await repository.markDone(done, now);
    await repository.insert(draft(name: 'Później', due: DateTime(2026, 12, 1)));
    await repository.insert(draft(name: 'Wcześniej', due: DateTime(2026, 6, 1)));

    final tasks = await repository.watchAll().first;
    expect(tasks.map((t) => t.name), ['Wcześniej', 'Później', 'Jednorazowe']);
  });

  test('subjects are distinct, non-empty and sorted', () async {
    await repository.insert(draft(subject: 'Skoda'));
    await repository.insert(draft(subject: 'Dom'));
    await repository.insert(draft(subject: 'Skoda'));
    await repository.insert(draft(subject: ''));
    expect(await repository.watchSubjects().first, ['Dom', 'Skoda']);
  });

  test('deleting a schedule removes its history; a single entry can be removed too', () async {
    final id = await repository.insert(draft(lastDone: DateTime(2025, 9, 1)));
    await repository.markDone(id, now);
    var log = await repository.watchLog(id).first;
    expect(log, hasLength(2));

    await repository.deleteLogEntry(log.first.id);
    log = await repository.watchLog(id).first;
    expect(log, hasLength(1));

    await repository.delete(id);
    expect(await db.select(db.upkeepLog).get(), isEmpty);
  });

  test('rejects drafts without a name', () async {
    await expectLater(repository.insert(draft(name: '  ')), throwsArgumentError);
  });
}

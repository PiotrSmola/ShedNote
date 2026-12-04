// Unit tests for the reminder sources query: active loans with a due date and upcoming upkeep, by kind.

import 'package:flutter_test/flutter_test.dart';
import 'package:shednote/src/core/database/app_database.dart';
import 'package:shednote/src/features/items/data/items_repository.dart';
import 'package:shednote/src/features/loans/data/loans_repository.dart';
import 'package:shednote/src/features/loans/domain/loan_draft.dart';
import 'package:shednote/src/features/reminders/data/reminder_sources_repository.dart';
import 'package:shednote/src/features/reminders/domain/reminder_plan.dart';
import 'package:shednote/src/features/upkeep/data/upkeep_repository.dart';
import 'package:shednote/src/features/upkeep/domain/upkeep_draft.dart';
import 'package:shednote/src/features/upkeep/domain/upkeep_kind.dart';

import '../../helpers/test_app.dart';

void main() {
  late AppDatabase db;
  final now = DateTime(2026, 5, 10);

  setUp(() => db = createTestDatabase());
  tearDown(() => db.close());

  test('returns active loans with a due date and upkeep with a next date', () async {
    final loans = LoansRepository(db);
    final upkeep = UpkeepRepository(db, clock: () => now);
    final jigsaw = await ItemsRepository(
      db,
      clock: () => now,
    ).insert(name: 'Wyrzynarka', homePlace: 'Garaż', note: '');
    await loans.create(
      LoanDraft.lentOut(itemId: jigsaw, person: 'Marek', lentAt: now, dueAt: DateTime(2026, 5, 20)),
    );
    await loans.create(
      LoanDraft.borrowed(itemName: 'Drabina', owner: 'Sąsiad', lentAt: now, dueAt: DateTime(2026, 6, 1)),
    );
    await loans.create(LoanDraft.borrowed(itemName: 'Bez terminu', owner: 'Ola', lentAt: now));
    final returned = await loans.create(
      LoanDraft.borrowed(itemName: 'Oddane', owner: 'Ola', lentAt: now, dueAt: DateTime(2026, 6, 2)),
    );
    await loans.markReturned(returned, now);
    await upkeep.insert(
      UpkeepDraft(
        name: 'Kominiarz',
        kind: UpkeepKind.chimneySweep,
        subject: 'Dom',
        intervalMonths: 12,
        nextDueAt: DateTime(2026, 7, 1),
      ),
    );
    final oneOff = await upkeep.insert(
      UpkeepDraft(name: 'Jednorazowe', kind: UpkeepKind.other, intervalMonths: null, nextDueAt: now),
    );
    await upkeep.markDone(oneOff, now);

    final sources = await ReminderSourcesRepository(db).watchSources().first;
    final summary = {for (final s in sources) s.name: (s.kind, s.detail, s.due)};
    expect(summary, {
      'Wyrzynarka': (ReminderSourceKind.lentOut, 'Marek', DateTime(2026, 5, 20)),
      'Drabina': (ReminderSourceKind.borrowed, 'Sąsiad', DateTime(2026, 6, 1)),
      'Kominiarz': (ReminderSourceKind.upkeep, 'Dom', DateTime(2026, 7, 1)),
    });
  });
}

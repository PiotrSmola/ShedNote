// Unit tests for Start tab queries: counts, loans and upkeep due within the horizon and recently added items.

import 'package:flutter_test/flutter_test.dart';
import 'package:shednote/src/core/database/app_database.dart';
import 'package:shednote/src/features/circuits/data/boards_repository.dart';
import 'package:shednote/src/features/home/data/home_repository.dart';
import 'package:shednote/src/features/items/data/items_repository.dart';
import 'package:shednote/src/features/loans/data/loans_repository.dart';
import 'package:shednote/src/features/loans/domain/loan_draft.dart';
import 'package:shednote/src/features/upkeep/data/upkeep_repository.dart';
import 'package:shednote/src/features/upkeep/domain/upkeep_draft.dart';
import 'package:shednote/src/features/upkeep/domain/upkeep_kind.dart';

import '../../helpers/test_app.dart';

void main() {
  late AppDatabase db;
  late HomeRepository home;
  late LoansRepository loans;
  var now = DateTime(2026, 5, 10);

  setUp(() {
    db = createTestDatabase();
    home = HomeRepository(db);
    loans = LoansRepository(db);
  });
  tearDown(() => db.close());

  Future<int> addItem(String name) {
    now = now.add(const Duration(minutes: 1));
    return ItemsRepository(db, clock: () => now).insert(name: name, homePlace: 'Garaż', note: '');
  }

  Future<int> addUpkeep(String name, DateTime due) => UpkeepRepository(
    db,
    clock: () => now,
  ).insert(UpkeepDraft(name: name, kind: UpkeepKind.other, intervalMonths: 12, nextDueAt: due));

  test('counts items, active loans in both directions, switchboards and upkeep', () async {
    final jigsaw = await addItem('Wyrzynarka');
    await addItem('Łopata');
    final loan = await loans.create(LoanDraft.lentOut(itemId: jigsaw, person: 'Marek', lentAt: now));
    await loans.create(LoanDraft.borrowed(itemName: 'Drabina', owner: 'Sąsiad', lentAt: now));
    await BoardsRepository(db, clock: () => now).insertBoard(name: 'Dom');

    await addUpkeep('Przegląd auta', DateTime(2026, 6, 1));
    await addUpkeep('Kominiarz', DateTime(2026, 9, 1));
    final soonBy = DateTime(2026, 6, 9);

    var counts = await home.watchCounts(soonBy).first;
    expect(
      (counts.items, counts.lentOut, counts.borrowed, counts.boards, counts.upkeep, counts.upkeepSoon),
      (2, 1, 1, 1, 2, 1),
    );

    await loans.markReturned(loan, now);
    counts = await home.watchCounts(soonBy).first;
    expect(counts.lentOut, 0);
  });

  test('lists active loans due by the given day, earliest first', () async {
    final day = DateTime(2026, 5, 10);
    await loans.create(
      LoanDraft.borrowed(itemName: 'Później', owner: 'A', lentAt: day, dueAt: DateTime(2026, 5, 30)),
    );
    await loans.create(
      LoanDraft.borrowed(itemName: 'W tym tygodniu', owner: 'B', lentAt: day, dueAt: DateTime(2026, 5, 15)),
    );
    await loans.create(
      LoanDraft.borrowed(
        itemName: 'Po terminie',
        owner: 'C',
        lentAt: DateTime(2026, 4, 1),
        dueAt: DateTime(2026, 5, 1),
      ),
    );
    await loans.create(LoanDraft.borrowed(itemName: 'Bez terminu', owner: 'D', lentAt: day));

    final due = await home.watchLoansDueBy(DateTime(2026, 5, 17)).first;
    expect(due.map((l) => l.itemName), ['Po terminie', 'W tym tygodniu']);
  });

  test('lists upkeep due by the given day, earliest first, skipping finished one-offs', () async {
    await addUpkeep('Później', DateTime(2026, 6, 30));
    await addUpkeep('W tym tygodniu', DateTime(2026, 5, 14));
    await addUpkeep('Po terminie', DateTime(2026, 5, 2));
    final oneOff = await UpkeepRepository(
      db,
      clock: () => now,
    ).insert(UpkeepDraft(name: 'Jednorazowe', kind: UpkeepKind.other, intervalMonths: null, nextDueAt: now));
    await UpkeepRepository(db, clock: () => now).markDone(oneOff, now);

    final due = await home.watchUpkeepDueBy(DateTime(2026, 5, 17)).first;
    expect(due.map((t) => t.name), ['Po terminie', 'W tym tygodniu']);
  });

  test('recent items are newest first and limited', () async {
    for (final name in ['A', 'B', 'C', 'D']) {
      await addItem(name);
    }
    final recent = await home.watchRecentItems(3).first;
    expect(recent.map((o) => o.item.name), ['D', 'C', 'B']);
  });
}

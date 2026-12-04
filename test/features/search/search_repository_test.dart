// Unit tests for global search: diacritic folding, matching by holder, loans, upkeep, circuits and escaping.

import 'package:flutter_test/flutter_test.dart';
import 'package:shednote/src/core/database/app_database.dart';
import 'package:shednote/src/features/circuits/data/boards_repository.dart';
import 'package:shednote/src/features/circuits/domain/circuit_drafts.dart';
import 'package:shednote/src/features/items/data/items_repository.dart';
import 'package:shednote/src/features/loans/data/loans_repository.dart';
import 'package:shednote/src/features/loans/domain/loan_draft.dart';
import 'package:shednote/src/features/search/data/search_repository.dart';
import 'package:shednote/src/features/upkeep/data/upkeep_repository.dart';
import 'package:shednote/src/features/upkeep/domain/upkeep_draft.dart';
import 'package:shednote/src/features/upkeep/domain/upkeep_kind.dart';

import '../../helpers/test_app.dart';

void main() {
  late AppDatabase db;
  late ItemsRepository items;
  late LoansRepository loans;
  late SearchRepository search;
  final now = DateTime(2026, 5, 10);

  setUp(() {
    db = createTestDatabase();
    items = ItemsRepository(db, clock: () => now);
    loans = LoansRepository(db);
    search = SearchRepository(db);
  });
  tearDown(() => db.close());

  Future<List<String>> itemNames(String query) async =>
      (await search.watchItems(query).first).map((o) => o.item.name).toList();

  test('finds items by name and place without Polish letters', () async {
    await items.insert(name: 'Łopata', homePlace: 'Szopa', note: '');
    await items.insert(name: 'Wiertła do drewna', homePlace: 'Garaż, szuflada 2', note: '');
    expect(await itemNames('lopata'), ['Łopata']);
    expect(await itemNames('GARAZ'), ['Wiertła do drewna']);
    expect(await itemNames('wiertla'), ['Wiertła do drewna']);
  });

  test('finds a lent item by the person holding it, but not after return', () async {
    final id = await items.insert(name: 'Wyrzynarka', homePlace: 'Garaż', note: '');
    final loanId = await loans.create(LoanDraft.lentOut(itemId: id, person: 'Marek', lentAt: now));
    final hits = await search.watchItems('marek').first;
    expect(hits.single.activeLoan!.person, 'Marek');

    await loans.markReturned(loanId, now);
    expect(await itemNames('marek'), isEmpty);
    expect((await search.watchLoans('marek').first).single.itemName, 'Wyrzynarka');
  });

  test('finds borrowed loans by item and owner', () async {
    await loans.create(LoanDraft.borrowed(itemName: 'Drabina', owner: 'Sąsiad', lentAt: now));
    expect((await search.watchLoans('sasiad').first).single.itemName, 'Drabina');
    expect(await search.watchLoans('drabina').first, hasLength(1));
  });

  test('treats LIKE wildcards literally', () async {
    await items.insert(name: 'Farba 100%', homePlace: 'Garaż', note: '');
    await items.insert(name: 'Farba 1000', homePlace: 'Garaż', note: '');
    expect(await itemNames('100%'), ['Farba 100%']);
    expect(await itemNames('_'), isEmpty);
  });

  test('finds circuits by what they power and boards by name, even without circuits', () async {
    final boards = BoardsRepository(db, clock: () => now);
    final garage = await boards.insertBoard(name: 'Garaż');
    final house = await boards.insertBoard(name: 'Dom');
    await boards.insertBoard(name: 'Altana');
    await boards.insertCircuit(garage, CircuitDraft(number: 3, name: 'Ogród', feeds: 'Pompa, oświetlenie'));
    await boards.insertCircuit(
      house,
      CircuitDraft(number: 1, name: 'Gniazdka', area: 'Cała kuchnia', feeds: 'Lodówka'),
    );

    final byFeed = await search.watchCircuits('oswietlenie').first;
    expect(byFeed.map((h) => (h.circuit.name, h.board.name)), [('Ogród', 'Garaż')]);
    expect(await search.watchCircuits('garaz').first, isEmpty);
    expect((await search.watchBoards('garaz').first).map((b) => b.name), ['Garaż']);
    expect(await search.watchCircuits('pralka').first, isEmpty);
    expect((await search.watchCircuits('cala kuchnia').first).map((h) => h.circuit.area), ['Cała kuchnia']);
    expect((await search.watchBoards('altana').first).map((b) => b.name), ['Altana']);
  });

  test('finds upkeep by name, subject or note, soonest first', () async {
    final upkeep = UpkeepRepository(db, clock: () => now);
    Future<void> add(String name, String subject, DateTime due) => upkeep.insert(
      UpkeepDraft(name: name, kind: UpkeepKind.other, subject: subject, intervalMonths: 12, nextDueAt: due),
    );
    await add('Przegląd techniczny', 'Skoda Fabia', DateTime(2026, 9, 1));
    await add('Ubezpieczenie OC', 'Skoda Fabia', DateTime(2026, 7, 1));
    await add('Kominiarz', 'Dom', DateTime(2026, 6, 1));

    expect((await search.watchUpkeep('skoda').first).map((t) => t.name), [
      'Ubezpieczenie OC',
      'Przegląd techniczny',
    ]);
    expect((await search.watchUpkeep('przeglad').first).map((t) => t.name), ['Przegląd techniczny']);
    expect(await search.watchUpkeep('kociol').first, isEmpty);
  });
}

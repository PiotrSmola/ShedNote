// Unit tests for switchboards and circuits: counts, ordering, numbering, markers and cascading deletes.

import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:shednote/src/core/database/app_database.dart';
import 'package:shednote/src/features/circuits/data/boards_repository.dart';
import 'package:shednote/src/features/circuits/domain/circuit_drafts.dart';

import '../../helpers/test_app.dart';

void main() {
  late AppDatabase db;
  late BoardsRepository boards;

  setUp(() {
    db = createTestDatabase();
    boards = BoardsRepository(db, clock: () => DateTime(2026, 5, 10));
  });
  tearDown(() => db.close());

  test('lists boards alphabetically with their circuit counts', () async {
    final garage = await boards.insertBoard(name: 'Garaż');
    await boards.insertBoard(name: 'Dom');
    await boards.insertCircuit(garage, CircuitDraft(number: 1, name: 'Światło'));
    await boards.insertCircuit(garage, CircuitDraft(number: 2, name: 'Gniazdka'));

    final list = await boards.watchAll().first;
    expect(list.map((o) => (o.board.name, o.circuitCount)), [('Dom', 0), ('Garaż', 2)]);
  });

  test('suggests the next breaker number and orders circuits by number', () async {
    final id = await boards.insertBoard(name: 'Dom');
    expect(await boards.nextCircuitNumber(id), 1);
    await boards.insertCircuit(id, CircuitDraft(number: 7, name: 'Pompa'));
    await boards.insertCircuit(id, CircuitDraft(number: 2, name: 'Kuchnia'));
    expect(await boards.nextCircuitNumber(id), 8);
    expect((await boards.watchCircuits(id).first).map((c) => c.number), [2, 7]);
  });

  test('placing a marker clamps it to the photo', () async {
    final id = await boards.insertBoard(
      name: 'Dom',
      photoPath: 'photos/a.jpg',
      photoSize: const Size(40, 30),
    );
    final circuit = await boards.insertCircuit(id, CircuitDraft(number: 1, name: 'Pompa'));
    await boards.placeCircuit(circuit, const Offset(1.4, 0.25));
    final placed = await boards.findCircuit(circuit);
    expect((placed!.x, placed.y), (1.0, 0.25));
  });

  test('a new photo clears marker positions, a rename keeps them', () async {
    final id = await boards.insertBoard(
      name: 'Dom',
      photoPath: 'photos/a.jpg',
      photoSize: const Size(40, 30),
    );
    final circuit = await boards.insertCircuit(
      id,
      CircuitDraft(number: 1, name: 'Pompa', position: const Offset(0.5, 0.5)),
    );

    await boards.updateBoard(
      id,
      name: 'Dom – parter',
      photoPath: 'photos/a.jpg',
      photoSize: const Size(40, 30),
      photoChanged: false,
    );
    expect((await boards.findCircuit(circuit))!.x, 0.5);

    await boards.updateBoard(
      id,
      name: 'Dom – parter',
      photoPath: 'photos/b.jpg',
      photoSize: const Size(30, 40),
      photoChanged: true,
    );
    final reset = await boards.findCircuit(circuit);
    expect((reset!.x, reset.y), (null, null));
    expect((await boards.findBoard(id))!.searchText, 'dom – parter');
  });

  test('deleting a board removes its circuits', () async {
    final id = await boards.insertBoard(name: 'Dom');
    await boards.insertCircuit(id, CircuitDraft(number: 1, name: 'Pompa'));
    await boards.deleteBoard(id);
    expect(await db.select(db.circuits).get(), isEmpty);
  });

  test('rejects incomplete circuits', () async {
    final id = await boards.insertBoard(name: 'Dom');
    await expectLater(boards.insertCircuit(id, CircuitDraft(number: 0, name: 'X')), throwsArgumentError);
    await expectLater(boards.insertCircuit(id, CircuitDraft(number: 1, name: ' ')), throwsArgumentError);
  });
}

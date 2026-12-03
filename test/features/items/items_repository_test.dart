// Unit tests for the items repository and editor: ordering, loan status, places, deletion rules and photos.

import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shednote/src/core/database/app_database.dart';
import 'package:shednote/src/core/photos/photo_change.dart';
import 'package:shednote/src/core/photos/photo_storage.dart';
import 'package:shednote/src/features/items/application/item_editor.dart';
import 'package:shednote/src/features/items/data/items_repository.dart';
import 'package:shednote/src/features/items/domain/item_draft.dart';

import '../../helpers/test_app.dart';

void main() {
  late AppDatabase db;
  late ItemsRepository repository;
  final now = DateTime(2026, 5, 10);

  setUp(() {
    db = createTestDatabase();
    repository = ItemsRepository(db, clock: () => now);
  });
  tearDown(() => db.close());

  Future<int> add(String name, [String place = 'Garage']) =>
      repository.insert(name: name, homePlace: place, note: '');

  test('watchAll sorts by name ignoring case and diacritics', () async {
    await add('żarówka');
    await add('Łopata');
    await add('drabina');
    final names = (await repository.watchAll().first).map((o) => o.item.name);
    expect(names, ['drabina', 'Łopata', 'żarówka']);
  });

  test('insert fills folded search text', () async {
    final id = await repository.insert(name: 'Łopata', homePlace: 'Szopa', note: 'Zielona');
    expect((await repository.findById(id))!.searchText, 'lopata szopa zielona');
  });

  test('overview carries the active loan only', () async {
    final id = await add('Jigsaw');
    await db
        .into(db.loans)
        .insert(
          LoansCompanion.insert(
            direction: LoanDirection.lentOut,
            itemId: Value(id),
            itemName: 'Jigsaw',
            person: 'Anna',
            lentAt: now,
            returnedAt: Value(now),
            searchText: '',
          ),
        );
    expect((await repository.watchById(id).first)!.isLent, isFalse);

    await db
        .into(db.loans)
        .insert(
          LoansCompanion.insert(
            direction: LoanDirection.lentOut,
            itemId: Value(id),
            itemName: 'Jigsaw',
            person: 'Mark',
            lentAt: now,
            searchText: '',
          ),
        );
    final overview = await repository.watchById(id).first;
    expect(overview!.activeLoan!.person, 'Mark');
    expect(await repository.watchAll().first, hasLength(1));
  });

  test('watchPlaces returns distinct sorted places', () async {
    await add('Jigsaw', 'Garaż');
    await add('Drill', 'Garaż');
    await add('Seeds', 'Altana');
    expect(await repository.watchPlaces().first, ['Altana', 'Garaż']);
  });

  test('delete is blocked while the item is lent out', () async {
    final id = await add('Jigsaw');
    await db
        .into(db.loans)
        .insert(
          LoansCompanion.insert(
            direction: LoanDirection.lentOut,
            itemId: Value(id),
            itemName: 'Jigsaw',
            person: 'Mark',
            lentAt: now,
            searchText: '',
          ),
        );
    await expectLater(() => repository.delete(id), throwsA(isA<ItemHasActiveLoanException>()));
    expect(await repository.findById(id), isNotNull);
  });

  group('ItemEditor', () {
    late PhotoStorage photos;
    late ItemEditor editor;
    late File picked;

    setUp(() async {
      final storage = createTestStorage();
      photos = PhotoStorage(storage);
      editor = ItemEditor(repository, photos);
      picked = File(p.join(storage.rootDirectory.path, 'picked.jpg'))..writeAsBytesSync([7]);
    });

    test('rejects an invalid draft', () async {
      await expectLater(() => editor.save(ItemDraft(name: ' ', homePlace: 'Garage')), throwsArgumentError);
    });

    test('saves trimmed values and imports the photo', () async {
      final id = await editor.save(
        ItemDraft(name: '  Jigsaw ', homePlace: ' Garage ', photo: ReplacePhoto(picked.path)),
      );
      final item = (await repository.findById(id))!;
      expect(item.name, 'Jigsaw');
      expect(item.homePlace, 'Garage');
      expect(photos.resolve(item.photoPath!).existsSync(), isTrue);
    });

    test('replacing a photo deletes the previous file', () async {
      final id = await editor.save(
        ItemDraft(name: 'Jigsaw', homePlace: 'Garage', photo: ReplacePhoto(picked.path)),
      );
      final first = (await repository.findById(id))!.photoPath!;
      await editor.save(
        ItemDraft(name: 'Jigsaw', homePlace: 'Garage', photo: ReplacePhoto(picked.path)),
        id: id,
      );
      final second = (await repository.findById(id))!.photoPath!;
      expect(second, isNot(first));
      expect(photos.resolve(first).existsSync(), isFalse);
      expect(photos.resolve(second).existsSync(), isTrue);
    });

    test('keeping the photo leaves it untouched and removing deletes it', () async {
      final id = await editor.save(
        ItemDraft(name: 'Jigsaw', homePlace: 'Garage', photo: ReplacePhoto(picked.path)),
      );
      final path = (await repository.findById(id))!.photoPath!;
      await editor.save(
        ItemDraft(name: 'Jigsaw 2', homePlace: 'Garage'),
        id: id,
      );
      expect((await repository.findById(id))!.photoPath, path);

      await editor.save(
        ItemDraft(name: 'Jigsaw 2', homePlace: 'Garage', photo: const RemovePhoto()),
        id: id,
      );
      expect((await repository.findById(id))!.photoPath, isNull);
      expect(photos.resolve(path).existsSync(), isFalse);
    });

    test('failed photo import leaves the database unchanged', () async {
      await expectLater(
        () => editor.save(
          ItemDraft(name: 'Jigsaw', homePlace: 'Garage', photo: const ReplacePhoto('/missing.jpg')),
        ),
        throwsA(isA<PhotoImportException>()),
      );
      expect(await repository.watchAll().first, isEmpty);
    });

    test('delete removes the item and its photo', () async {
      final id = await editor.save(
        ItemDraft(name: 'Jigsaw', homePlace: 'Garage', photo: ReplacePhoto(picked.path)),
      );
      final path = (await repository.findById(id))!.photoPath!;
      await editor.delete(id);
      expect(await repository.findById(id), isNull);
      expect(photos.resolve(path).existsSync(), isFalse);
    });
  });
}

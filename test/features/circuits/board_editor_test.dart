// Unit tests for saving switchboards with photos: stored size, replaced photos and cleanup of files.

import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:shednote/src/core/database/app_database.dart';
import 'package:shednote/src/core/photos/image_size_reader.dart';
import 'package:shednote/src/core/photos/photo_change.dart';
import 'package:shednote/src/core/photos/photo_storage.dart';
import 'package:shednote/src/core/storage/app_storage.dart';
import 'package:shednote/src/features/circuits/application/board_editor.dart';
import 'package:shednote/src/features/circuits/data/boards_repository.dart';
import 'package:shednote/src/features/circuits/domain/circuit_drafts.dart';

import '../../helpers/test_app.dart';

class _FixedSizeReader implements ImageSizeReader {
  Size size = const Size(1600, 1200);

  @override
  Future<Size?> read(File file) async => size;
}

class _FailingBoardsRepository extends BoardsRepository {
  _FailingBoardsRepository(super.db) : super(clock: DateTime.now);

  @override
  Future<void> updateBoard(
    int id, {
    required String name,
    required String? photoPath,
    required Size? photoSize,
    required bool photoChanged,
  }) => Future.error(StateError('write failed'));
}

void main() {
  late AppDatabase db;
  late BoardsRepository boards;
  late AppStorage storage;
  late PhotoStorage photos;
  late BoardEditor editor;
  late _FixedSizeReader sizes;
  late Directory sources;

  setUp(() {
    db = createTestDatabase();
    boards = BoardsRepository(db, clock: () => DateTime(2026, 5, 10));
    storage = createTestStorage();
    photos = PhotoStorage(storage);
    sizes = _FixedSizeReader();
    editor = BoardEditor(boards, photos, sizes);
    sources = Directory.systemTemp.createTempSync('shednote_sources_');
    addTearDown(() => sources.deleteSync(recursive: true));
  });
  tearDown(() => db.close());

  String source(String name) => (File('${sources.path}/$name')..writeAsBytesSync([1, 2, 3])).path;

  test('stores the imported photo with its pixel size', () async {
    final id = await editor.save(BoardDraft(name: 'Dom', photo: ReplacePhoto(source('a.jpg'))));
    final board = await boards.findBoard(id);
    expect(board!.photoPath, startsWith('photos/'));
    expect((board.photoWidth, board.photoHeight), (1600, 1200));
    expect(photos.resolve(board.photoPath!).existsSync(), isTrue);
  });

  test('replacing the photo deletes the old file and resets markers', () async {
    final id = await editor.save(BoardDraft(name: 'Dom', photo: ReplacePhoto(source('a.jpg'))));
    final first = (await boards.findBoard(id))!.photoPath!;
    final circuit = await boards.insertCircuit(
      id,
      CircuitDraft(number: 1, name: 'Pompa', position: const Offset(0.2, 0.3)),
    );

    sizes.size = const Size(1200, 1600);
    await editor.save(
      BoardDraft(name: 'Dom', photo: ReplacePhoto(source('b.jpg'))),
      id: id,
    );

    final board = await boards.findBoard(id);
    expect(board!.photoPath, isNot(first));
    expect((board.photoWidth, board.photoHeight), (1200, 1600));
    expect(photos.resolve(first).existsSync(), isFalse);
    expect((await boards.findCircuit(circuit))!.x, isNull);
  });

  test('keeping the photo keeps its size and markers', () async {
    final id = await editor.save(BoardDraft(name: 'Dom', photo: ReplacePhoto(source('a.jpg'))));
    final circuit = await boards.insertCircuit(
      id,
      CircuitDraft(number: 1, name: 'Pompa', position: const Offset(0.2, 0.3)),
    );
    await editor.save(BoardDraft(name: 'Dom 2'), id: id);
    final board = await boards.findBoard(id);
    expect((board!.photoWidth, board.photoHeight), (1600, 1200));
    expect((await boards.findCircuit(circuit))!.x, 0.2);
  });

  test('deleting a board removes its photo file', () async {
    final id = await editor.save(BoardDraft(name: 'Dom', photo: ReplacePhoto(source('a.jpg'))));
    final path = (await boards.findBoard(id))!.photoPath!;
    await editor.delete(id);
    expect(await boards.findBoard(id), isNull);
    expect(photos.resolve(path).existsSync(), isFalse);
  });

  test('a failed update removes the new file and keeps the old photo', () async {
    final id = await editor.save(BoardDraft(name: 'Dom', photo: ReplacePhoto(source('a.jpg'))));
    final first = (await boards.findBoard(id))!.photoPath!;
    final failing = BoardEditor(_FailingBoardsRepository(db), photos, sizes);

    await expectLater(
      failing.save(
        BoardDraft(name: 'Dom', photo: ReplacePhoto(source('b.jpg'))),
        id: id,
      ),
      throwsStateError,
    );
    expect(photos.resolve(first).existsSync(), isTrue);
    expect(storage.photosDirectory.listSync().map((f) => f.uri.pathSegments.last), [first.split('/').last]);
  });
}

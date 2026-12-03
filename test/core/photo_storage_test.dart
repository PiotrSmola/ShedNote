// Unit tests for copying photos into app storage and cleaning up unreferenced files.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shednote/src/core/photos/photo_storage.dart';

import '../helpers/test_app.dart';

void main() {
  test('importPhoto copies the file and returns a relative path', () async {
    final storage = createTestStorage();
    final photos = PhotoStorage(storage);
    final source = File(p.join(storage.rootDirectory.path, 'picked.JPG'))..writeAsBytesSync([1, 2, 3]);

    final relative = await photos.importPhoto(source.path);

    expect(p.isRelative(relative), isTrue);
    expect(relative, startsWith('photos${p.separator}'));
    expect(relative, endsWith('.jpg'));
    expect(photos.resolve(relative).readAsBytesSync(), [1, 2, 3]);
  });

  test('importPhoto reports a missing source as PhotoImportException', () async {
    final photos = PhotoStorage(createTestStorage());
    await expectLater(() => photos.importPhoto('/does/not/exist.jpg'), throwsA(isA<PhotoImportException>()));
  });

  test('deleteUnreferenced keeps referenced files only', () async {
    final storage = createTestStorage();
    final photos = PhotoStorage(storage);
    final source = File(p.join(storage.rootDirectory.path, 'a.jpg'))..writeAsBytesSync([1]);
    final kept = await photos.importPhoto(source.path);
    final dropped = await photos.importPhoto(source.path);

    final removed = await photos.deleteUnreferenced({kept});

    expect(removed, 1);
    expect(photos.resolve(kept).existsSync(), isTrue);
    expect(photos.resolve(dropped).existsSync(), isFalse);
  });

  test('deleteUnreferenced keeps files younger than minAge', () async {
    final storage = createTestStorage();
    final photos = PhotoStorage(storage);
    final source = File(p.join(storage.rootDirectory.path, 'a.jpg'))..writeAsBytesSync([1]);
    final fresh = await photos.importPhoto(source.path);

    final removed = await photos.deleteUnreferenced({}, minAge: const Duration(hours: 1));

    expect(removed, 0);
    expect(photos.resolve(fresh).existsSync(), isTrue);
  });
}

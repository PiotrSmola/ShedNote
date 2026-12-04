// Copies picked photos into app storage, resolves stored relative paths and removes files that are no
// longer referenced by any record. Paths that point outside the photos folder are never read or deleted.

import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../storage/app_storage.dart';

class PhotoImportException implements Exception {
  PhotoImportException(this.cause);

  final Object cause;

  @override
  String toString() => 'PhotoImportException: $cause';
}

class PhotoStorage {
  PhotoStorage(this._storage, {this._uuid = const Uuid()});

  final AppStorage _storage;
  final Uuid _uuid;

  Future<String> importPhoto(String sourcePath) async {
    final extension = p.extension(sourcePath).toLowerCase();
    final fileName = '${_uuid.v4()}${extension.isEmpty ? '.jpg' : extension}';
    final relativePath = p.join(AppStorage.photosDirectoryName, fileName);
    try {
      await _storage.photosDirectory.create(recursive: true);
      await File(sourcePath).copy(_storage.resolve(relativePath).path);
    } on FileSystemException catch (error) {
      throw PhotoImportException(error);
    }
    return relativePath;
  }

  static const String _missingName = '.missing';

  bool isInsidePhotos(String relativePath) {
    if (p.isAbsolute(relativePath)) return false;
    final full = p.normalize(p.join(_storage.rootDirectory.path, relativePath));
    return p.isWithin(_storage.photosDirectory.path, full);
  }

  File resolve(String relativePath) => isInsidePhotos(relativePath)
      ? _storage.resolve(relativePath)
      : File(p.join(_storage.photosDirectory.path, _missingName));

  Future<void> delete(String? relativePath) async {
    if (relativePath == null || !isInsidePhotos(relativePath)) return;
    final file = _storage.resolve(relativePath);
    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<int> deleteUnreferenced(
    Set<String> referencedPaths, {
    Duration minAge = Duration.zero,
    DateTime? now,
  }) async {
    final cutoff = (now ?? DateTime.now()).subtract(minAge);
    final directory = _storage.photosDirectory;
    if (!await directory.exists()) return 0;
    final referenced = referencedPaths.map(p.normalize).toSet();
    var removed = 0;
    await for (final entity in directory.list()) {
      if (entity is! File) continue;
      final relative = p.normalize(p.relative(entity.path, from: _storage.rootDirectory.path));
      if (!referenced.contains(relative) && !(await entity.lastModified()).isAfter(cutoff)) {
        await entity.delete();
        removed++;
      }
    }
    return removed;
  }
}

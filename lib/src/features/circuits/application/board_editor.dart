// Saves and deletes switchboards while keeping the photo file, its stored size and marker positions
// consistent: a replaced photo clears markers, and old files are removed only after a successful write.

import 'dart:io';
import 'dart:ui';

import '../../../core/photos/image_size_reader.dart';
import '../../../core/photos/photo_change.dart';
import '../../../core/photos/photo_storage.dart';
import '../data/boards_repository.dart';
import '../domain/circuit_drafts.dart';

class BoardEditor {
  BoardEditor(this._repository, this._photos, this._sizes);

  final BoardsRepository _repository;
  final PhotoStorage _photos;
  final ImageSizeReader _sizes;

  Future<int> save(BoardDraft draft, {int? id}) async {
    if (!draft.isValid) throw ArgumentError.value(draft, 'draft', 'Name is required');
    final existing = id == null ? null : await _repository.findBoard(id);
    if (id != null && existing == null) throw StateError('Board $id does not exist');

    final change = draft.photo;
    final imported = change is ReplacePhoto ? await _photos.importPhoto(change.sourcePath) : null;
    final Size? importedSize = imported == null ? null : await _sizes.read(_photos.resolve(imported));

    final (String? photoPath, Size? photoSize) = switch (change) {
      KeepPhoto() => (existing?.photoPath, _storedSize(existing?.photoWidth, existing?.photoHeight)),
      ReplacePhoto() => (imported, importedSize),
      RemovePhoto() => (null, null),
    };

    final int savedId;
    try {
      if (id == null) {
        savedId = await _repository.insertBoard(name: draft.name, photoPath: photoPath, photoSize: photoSize);
      } else {
        await _repository.updateBoard(
          id,
          name: draft.name,
          photoPath: photoPath,
          photoSize: photoSize,
          photoChanged: change is! KeepPhoto && existing?.photoPath != null,
        );
        savedId = id;
      }
    } catch (_) {
      await _photos.delete(imported);
      rethrow;
    }

    final previous = existing?.photoPath;
    if (previous != null && previous != photoPath) await _deleteQuietly(previous);
    return savedId;
  }

  Future<void> delete(int id) async {
    final board = await _repository.findBoard(id);
    if (board == null) return;
    await _repository.deleteBoard(id);
    await _deleteQuietly(board.photoPath);
  }

  Size? _storedSize(int? width, int? height) =>
      width == null || height == null ? null : Size(width.toDouble(), height.toDouble());

  Future<void> _deleteQuietly(String? relativePath) async {
    try {
      await _photos.delete(relativePath);
    } on FileSystemException {
      return;
    }
  }
}

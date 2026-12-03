// Saves and deletes items while keeping photo files consistent with the database:
// a new photo is copied before the write and the old file is removed only after the write succeeds.

import 'dart:io';

import '../../../core/photos/photo_change.dart';
import '../../../core/photos/photo_storage.dart';
import '../data/items_repository.dart';
import '../domain/item_draft.dart';

class ItemEditor {
  ItemEditor(this._repository, this._photos);

  final ItemsRepository _repository;
  final PhotoStorage _photos;

  Future<int> save(ItemDraft draft, {int? id}) async {
    if (!draft.isValid) {
      throw ArgumentError.value(draft, 'draft', 'Name and home place are required');
    }
    final existing = id == null ? null : await _repository.findById(id);
    if (id != null && existing == null) {
      throw StateError('Item $id does not exist');
    }

    final change = draft.photo;
    final importedPhoto = change is ReplacePhoto ? await _photos.importPhoto(change.sourcePath) : null;
    final photoPath = switch (change) {
      KeepPhoto() => existing?.photoPath,
      ReplacePhoto() => importedPhoto,
      RemovePhoto() => null,
    };

    final int savedId;
    try {
      if (id == null) {
        savedId = await _repository.insert(
          name: draft.name,
          homePlace: draft.homePlace,
          note: draft.note,
          photoPath: photoPath,
          icon: draft.symbol?.name,
        );
      } else {
        await _repository.update(
          id,
          name: draft.name,
          homePlace: draft.homePlace,
          note: draft.note,
          photoPath: photoPath,
          icon: draft.symbol?.name,
        );
        savedId = id;
      }
    } catch (_) {
      await _deleteQuietly(importedPhoto);
      rethrow;
    }

    final previousPhoto = existing?.photoPath;
    if (previousPhoto != null && previousPhoto != photoPath) {
      await _deleteQuietly(previousPhoto);
    }
    return savedId;
  }

  Future<void> delete(int id) async {
    final item = await _repository.findById(id);
    if (item == null) return;
    await _repository.delete(id);
    await _deleteQuietly(item.photoPath);
  }

  Future<void> _deleteQuietly(String? relativePath) async {
    try {
      await _photos.delete(relativePath);
    } on FileSystemException {
      return;
    }
  }
}

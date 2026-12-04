// Backup use cases. Export packs a consistent database copy, the photos and a manifest into a ZIP and hands
// it to the share sheet. Import treats the picked ZIP as untrusted: it checks every entry and the manifest,
// extracts into a staging folder, opens and migrates the staged database, and only then replaces the data in
// one transaction and swaps the photo folder. Until that point the current data stays as it was.

import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../../core/database/app_database.dart';
import '../../../core/files/document_picker.dart';
import '../../../core/providers.dart';
import '../../../core/storage/app_storage.dart';
import '../data/backup_database.dart';
import '../domain/backup_rules.dart';
import 'backup_status.dart';

class PendingRestore {
  const PendingRestore({required this.manifest, required this.archive, required this.workDirectory});

  final BackupManifest manifest;
  final File archive;
  final Directory workDirectory;
}

class BackupService {
  BackupService(this._ref);

  static const String zipMimeType = 'application/zip';
  static const String _stagingName = '.restore';
  static const String _oldPhotosName = '.photos_old';

  final Ref _ref;

  AppDatabase get _db => _ref.read(databaseProvider);

  Future<bool> export() async {
    final storage = _ref.read(appStorageProvider);
    final now = _ref.read(clockProvider)();
    final temp = await Directory.systemTemp.createTemp('shednote_backup_');
    try {
      final snapshot = File(p.join(temp.path, backupDatabaseName));
      await BackupDatabase(_db).snapshotTo(snapshot.path);
      final manifest = BackupManifest(
        appVersion: await _appVersion(),
        schemaVersion: _db.schemaVersion,
        createdAt: now,
      );
      final name = backupFileName(now);
      final zipPath = p.join(temp.path, name);
      final encoder = ZipFileEncoder()..create(zipPath);
      encoder.addArchiveFile(ArchiveFile.string(backupManifestName, manifest.encode()));
      await encoder.addFile(snapshot, backupDatabaseName);
      if (await storage.photosDirectory.exists()) {
        await for (final entity in storage.photosDirectory.list()) {
          final entryName = '$backupPhotosPrefix${p.basename(entity.path)}';
          if (entity is File && classifyBackupEntry(entryName) == BackupEntryKind.photo) {
            await encoder.addFile(entity, entryName);
          }
        }
      }
      await encoder.close();
      final shared = await _ref
          .read(fileSharerProvider)
          .shareFile(zipPath, name: name, mimeType: zipMimeType);
      if (shared) await _ref.read(lastBackupProvider.notifier).record(now);
      return shared;
    } finally {
      await temp.delete(recursive: true);
    }
  }

  Future<String> _appVersion() async {
    try {
      return await _ref.read(appVersionProvider.future);
    } on Object {
      return '';
    }
  }

  Future<PendingRestore?> pick() async {
    final work = await Directory.systemTemp.createTemp('shednote_restore_');
    final archive = File(p.join(work.path, 'backup.zip'));
    try {
      final picked = await _ref
          .read(documentPickerProvider)
          .pickInto(archive, extensions: const ['zip'], maxBytes: maxBackupBytes);
      if (!picked) {
        await work.delete(recursive: true);
        return null;
      }
      final manifest = await _withArchive(archive, (entries) async => _inspect(entries));
      return PendingRestore(manifest: manifest, archive: archive, workDirectory: work);
    } on DocumentTooLargeException {
      await work.delete(recursive: true);
      throw const BackupException(BackupProblem.tooLarge);
    } catch (_) {
      await work.delete(recursive: true);
      rethrow;
    }
  }

  Future<void> discard(PendingRestore pending) async {
    if (await pending.workDirectory.exists()) await pending.workDirectory.delete(recursive: true);
  }

  Future<void> restore(PendingRestore pending) async {
    final storage = _ref.read(appStorageProvider);
    final staging = Directory(p.join(storage.rootDirectory.path, _stagingName));
    try {
      if (await staging.exists()) await staging.delete(recursive: true);
      final stagedPhotos = Directory(p.join(staging.path, AppStorage.photosDirectoryName));
      await stagedPhotos.create(recursive: true);
      final stagedDatabase = File(p.join(staging.path, backupDatabaseName));
      await _withArchive(pending.archive, (entries) async {
        _inspect(entries);
        await _extract(entries, stagedDatabase, stagedPhotos);
      });
      await _checkStagedDatabase(stagedDatabase);
      await BackupDatabase(_db).restoreFrom(stagedDatabase.path);
      await _swapPhotos(storage, stagedPhotos);
    } finally {
      if (await staging.exists()) await staging.delete(recursive: true);
      await discard(pending);
    }
  }

  Future<T> _withArchive<T>(File file, Future<T> Function(List<ArchiveFile> entries) use) async {
    final input = InputFileStream(file.path);
    try {
      final Archive archive;
      try {
        archive = ZipDecoder().decodeStream(input);
      } on Object {
        throw const BackupException(BackupProblem.notABackup);
      }
      return await use(archive.files);
    } finally {
      await input.close();
    }
  }

  BackupManifest _inspect(List<ArchiveFile> entries) {
    if (entries.length > maxBackupEntries) throw const BackupException(BackupProblem.tooLarge);
    ArchiveFile? manifestEntry;
    var hasDatabase = false;
    var total = 0;
    for (final entry in entries) {
      if (entry.isSymbolicLink) throw const BackupException(BackupProblem.unsafeEntry);
      if (!entry.isFile) {
        if (isIgnorableDirectoryEntry(entry.name)) continue;
        throw const BackupException(BackupProblem.unsafeEntry);
      }
      final kind = classifyBackupEntry(entry.name);
      if (kind == null) throw const BackupException(BackupProblem.unsafeEntry);
      total += entry.size;
      if (total > maxBackupBytes) throw const BackupException(BackupProblem.tooLarge);
      switch (kind) {
        case BackupEntryKind.manifest:
          manifestEntry = entry;
        case BackupEntryKind.database:
          hasDatabase = true;
        case BackupEntryKind.photo:
          break;
      }
    }
    if (manifestEntry == null || !hasDatabase || manifestEntry.size > maxManifestBytes) {
      throw const BackupException(BackupProblem.notABackup);
    }
    final String text;
    try {
      text = utf8.decode(manifestEntry.readBytes() ?? const []);
    } on FormatException {
      throw const BackupException(BackupProblem.notABackup);
    }
    return BackupManifest.decode(text, currentSchemaVersion: _db.schemaVersion);
  }

  Future<void> _extract(List<ArchiveFile> entries, File database, Directory photos) async {
    var written = 0;
    for (final entry in entries) {
      if (!entry.isFile) continue;
      final File target;
      switch (classifyBackupEntry(entry.name)) {
        case BackupEntryKind.database:
          target = database;
        case BackupEntryKind.photo:
          target = File(p.join(photos.path, entry.name.substring(backupPhotosPrefix.length)));
        case BackupEntryKind.manifest || null:
          continue;
      }
      final output = OutputFileStream(target.path);
      try {
        entry.writeContent(output);
      } on Object {
        throw const BackupException(BackupProblem.damaged);
      } finally {
        await output.close();
      }
      written += await target.length();
      if (written > maxBackupBytes) throw const BackupException(BackupProblem.tooLarge);
    }
  }

  Future<void> _checkStagedDatabase(File file) async {
    final current = _db.schemaVersion;
    final staged = AppDatabase(
      NativeDatabase(
        file,
        setup: (raw) {
          final version = raw.select('PRAGMA user_version').first.values.first;
          if (version is! int || version < 1) throw const BackupException(BackupProblem.damaged);
          if (version > current) throw const BackupException(BackupProblem.newerVersion);
        },
      ),
    );
    try {
      final check = await staged.customSelect('PRAGMA integrity_check').getSingle();
      if (check.data.values.first != 'ok') throw const BackupException(BackupProblem.damaged);
      await staged.select(staged.items).get();
      await staged.select(staged.upkeepLog).get();
    } on BackupException {
      rethrow;
    } on Object {
      throw const BackupException(BackupProblem.damaged);
    } finally {
      await staged.close();
    }
  }

  Future<void> _swapPhotos(AppStorage storage, Directory stagedPhotos) async {
    final live = storage.photosDirectory;
    final old = Directory(p.join(storage.rootDirectory.path, _oldPhotosName));
    if (await old.exists()) await old.delete(recursive: true);
    if (await live.exists()) await live.rename(old.path);
    try {
      await stagedPhotos.rename(live.path);
    } on Object {
      if (await old.exists() && !await live.exists()) await old.rename(live.path);
      rethrow;
    }
    if (await old.exists()) await old.delete(recursive: true);
  }
}

final backupServiceProvider = Provider<BackupService>(BackupService.new);

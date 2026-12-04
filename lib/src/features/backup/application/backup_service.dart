// Backup use cases. Export packs a consistent database copy, the photos and a manifest into a ZIP and hands
// it to the share sheet. Import treats the picked ZIP as untrusted: it checks every entry and the manifest,
// extracts into a staging folder and checks and migrates the staged database off the UI isolate. Photos are
// then added next to the current ones (names are unique), the tables are replaced in one transaction, and
// only after the commit are the photos nobody references removed. A crash at any point leaves either the old
// or the new data, and leftover files are cleaned on the next start.

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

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
  static const String stagingName = '.restore';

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
      await _packInBackground(zipPath, manifest.encode(), snapshot.path, storage.photosDirectory.path);
      final shared = await _ref
          .read(fileSharerProvider)
          .shareFile(zipPath, name: name, mimeType: zipMimeType);
      if (shared) await _ref.read(lastBackupProvider.notifier).record(now);
      return shared;
    } finally {
      await _quietly(() => temp.delete(recursive: true));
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
        await _quietly(() => work.delete(recursive: true));
        return null;
      }
      final manifest = await _inspectInBackground(archive.path, _db.schemaVersion);
      return PendingRestore(manifest: manifest, archive: archive, workDirectory: work);
    } on DocumentTooLargeException {
      await _quietly(() => work.delete(recursive: true));
      throw const BackupException(BackupProblem.tooLarge);
    } catch (_) {
      await _quietly(() => work.delete(recursive: true));
      rethrow;
    }
  }

  Future<void> discard(PendingRestore pending) => _quietly(() async {
    if (await pending.workDirectory.exists()) await pending.workDirectory.delete(recursive: true);
  });

  Future<void> restore(PendingRestore pending) async {
    final storage = _ref.read(appStorageProvider);
    final staging = Directory(p.join(storage.rootDirectory.path, stagingName));
    final added = <File>[];
    try {
      if (await staging.exists()) await staging.delete(recursive: true);
      await staging.create(recursive: true);
      final current = _db.schemaVersion;
      final stagingPath = staging.path;
      final photoNames = await _unpackInBackground(pending.archive.path, stagingPath, current);
      final stagedDatabase = p.join(stagingPath, backupDatabaseName);
      await _checkInBackground(stagedDatabase, current);

      await storage.photosDirectory.create(recursive: true);
      final available = <String>{};
      for (final name in photoNames) {
        final target = File(p.join(storage.photosDirectory.path, name));
        if (!await target.exists()) {
          await File(p.join(stagingPath, AppStorage.photosDirectoryName, name)).rename(target.path);
          added.add(target);
        }
        available.add('$backupPhotosPrefix$name');
      }
      await BackupDatabase(_db).restoreFrom(stagedDatabase, availablePhotos: available);
      added.clear();
      await _quietly(() async {
        final referenced = await _db.referencedPhotoPaths();
        await _ref.read(photoStorageProvider).deleteUnreferenced(referenced);
      });
    } finally {
      for (final file in added) {
        await _quietly(() => file.delete());
      }
      await _quietly(() async {
        if (await staging.exists()) await staging.delete(recursive: true);
      });
      await discard(pending);
    }
  }
}

Future<void> _packInBackground(String zipPath, String manifest, String database, String photos) =>
    Isolate.run(() => _pack(zipPath, manifest, database, photos));

Future<BackupManifest> _inspectInBackground(String path, int currentSchemaVersion) =>
    Isolate.run(() => _inspectArchive(path, currentSchemaVersion));

Future<List<String>> _unpackInBackground(String archivePath, String stagingPath, int currentSchemaVersion) =>
    Isolate.run(() => _unpackArchive(archivePath, stagingPath, currentSchemaVersion));

Future<void> _checkInBackground(String path, int currentSchemaVersion) =>
    Isolate.run(() => _checkStagedDatabase(path, currentSchemaVersion));

Future<void> _quietly(Future<void> Function() action) async {
  try {
    await action();
  } on Object {
    return;
  }
}

Future<void> _pack(String zipPath, String manifest, String database, String photos) async {
  final encoder = ZipFileEncoder()..create(zipPath);
  encoder.addArchiveFile(ArchiveFile.string(backupManifestName, manifest));
  await encoder.addFile(File(database), backupDatabaseName);
  final directory = Directory(photos);
  if (directory.existsSync()) {
    for (final entity in directory.listSync()) {
      final entryName = '$backupPhotosPrefix${p.basename(entity.path)}';
      if (entity is File && classifyBackupEntry(entryName) == BackupEntryKind.photo) {
        await encoder.addFile(entity, entryName);
      }
    }
  }
  await encoder.close();
}

T _withArchive<T>(String path, T Function(List<ArchiveFile> entries) use) {
  final input = InputFileStream(path);
  try {
    final Archive archive;
    try {
      archive = ZipDecoder().decodeStream(input, verify: true);
    } on Object {
      throw const BackupException(BackupProblem.notABackup);
    }
    return use(archive.files);
  } finally {
    input.closeSync();
  }
}

BackupManifest _inspectArchive(String path, int currentSchemaVersion) =>
    _withArchive(path, (entries) => _inspect(entries, currentSchemaVersion));

BackupManifest _inspect(List<ArchiveFile> entries, int currentSchemaVersion) {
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
    if (entry.size < 0) throw const BackupException(BackupProblem.damaged);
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
  } on Object {
    throw const BackupException(BackupProblem.notABackup);
  }
  return BackupManifest.decode(text, currentSchemaVersion: currentSchemaVersion);
}

List<String> _unpackArchive(String archivePath, String stagingPath, int currentSchemaVersion) =>
    _withArchive(archivePath, (entries) {
      _inspect(entries, currentSchemaVersion);
      final photos = Directory(p.join(stagingPath, AppStorage.photosDirectoryName))
        ..createSync(recursive: true);
      final names = <String>[];
      var written = 0;
      for (final entry in entries) {
        if (!entry.isFile) continue;
        final String target;
        switch (classifyBackupEntry(entry.name)) {
          case BackupEntryKind.database:
            target = p.join(stagingPath, backupDatabaseName);
          case BackupEntryKind.photo:
            final name = entry.name.substring(backupPhotosPrefix.length);
            target = p.join(photos.path, name);
            names.add(name);
          case BackupEntryKind.manifest || null:
            continue;
        }
        if (written + entry.size > maxBackupBytes) throw const BackupException(BackupProblem.tooLarge);
        final output = OutputFileStream(target);
        try {
          entry.writeContent(output);
        } on Object {
          throw const BackupException(BackupProblem.damaged);
        } finally {
          output.closeSync();
        }
        final length = File(target).lengthSync();
        if (length != entry.size) throw const BackupException(BackupProblem.damaged);
        written += length;
      }
      return names;
    });

Future<void> _checkStagedDatabase(String path, int currentSchemaVersion) async {
  final staged = AppDatabase(
    NativeDatabase(
      File(path),
      setup: (raw) {
        final version = raw.select('PRAGMA user_version').first.values.first;
        if (version is! int || version < 1) throw const BackupException(BackupProblem.damaged);
        if (version > currentSchemaVersion) throw const BackupException(BackupProblem.newerVersion);
        final check = raw.select('PRAGMA integrity_check').first.values.first;
        if (check != 'ok') throw const BackupException(BackupProblem.damaged);
      },
    ),
  );
  try {
    await staged.select(staged.items).get();
    await staged.select(staged.upkeepLog).get();
    final views = await staged
        .customSelect("SELECT name FROM sqlite_master WHERE type <> 'table' AND type <> 'index'")
        .get();
    final tables = {for (final table in staged.allTables) table.actualTableName};
    if (views.any((row) => tables.contains(row.read<String>('name')))) {
      throw const BackupException(BackupProblem.damaged);
    }
  } on BackupException {
    rethrow;
  } on Object {
    throw const BackupException(BackupProblem.damaged);
  } finally {
    await staged.close();
  }
}

final backupServiceProvider = Provider<BackupService>(BackupService.new);

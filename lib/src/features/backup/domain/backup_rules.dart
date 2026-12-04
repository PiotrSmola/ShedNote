// Pure rules for backup archives: the manifest written next to the data, which archive entries are allowed
// (only the database, the manifest and flat photo files; never absolute paths, `..` or links), size limits,
// and the problems an import can report.

import 'dart:convert';

enum BackupProblem { notABackup, unsafeEntry, tooLarge, newerVersion, damaged }

class BackupException implements Exception {
  const BackupException(this.problem);

  final BackupProblem problem;

  @override
  String toString() => 'BackupException(${problem.name})';
}

enum BackupEntryKind { manifest, database, photo }

const String backupManifestName = 'manifest.json';
const String backupDatabaseName = 'shednote.sqlite';
const String backupPhotosPrefix = 'photos/';
const int backupFormat = 1;
const int maxBackupBytes = 1024 * 1024 * 1024;
const int maxBackupEntries = 20000;
const int maxManifestBytes = 64 * 1024;

final RegExp _photoName = RegExp(
  r'^[A-Za-z0-9][A-Za-z0-9._-]{0,127}\.(jpg|jpeg|png|webp|heic|heif|gif)$',
  caseSensitive: false,
);

BackupEntryKind? classifyBackupEntry(String name) {
  if (name == backupManifestName) return BackupEntryKind.manifest;
  if (name == backupDatabaseName) return BackupEntryKind.database;
  if (name.startsWith(backupPhotosPrefix)) {
    final file = name.substring(backupPhotosPrefix.length);
    if (_photoName.hasMatch(file) && !file.contains('..')) return BackupEntryKind.photo;
  }
  return null;
}

bool isIgnorableDirectoryEntry(String name) => name == backupPhotosPrefix;

class BackupManifest {
  const BackupManifest({required this.appVersion, required this.schemaVersion, required this.createdAt});

  static const String _app = 'ShedNote';

  final String appVersion;
  final int schemaVersion;
  final DateTime createdAt;

  String encode() => jsonEncode({
    'app': _app,
    'format': backupFormat,
    'appVersion': appVersion,
    'schemaVersion': schemaVersion,
    'createdAt': createdAt.toUtc().toIso8601String(),
  });

  static BackupManifest decode(String source, {required int currentSchemaVersion}) {
    final Object? json;
    try {
      json = jsonDecode(source);
    } on FormatException {
      throw const BackupException(BackupProblem.notABackup);
    }
    if (json is! Map<String, Object?> || json['app'] != _app || json['format'] != backupFormat) {
      throw const BackupException(BackupProblem.notABackup);
    }
    final schema = json['schemaVersion'];
    final created = DateTime.tryParse(json['createdAt'] is String ? json['createdAt']! as String : '');
    final version = json['appVersion'];
    if (schema is! int || schema < 1 || created == null || version is! String) {
      throw const BackupException(BackupProblem.notABackup);
    }
    if (schema > currentSchemaVersion) throw const BackupException(BackupProblem.newerVersion);
    return BackupManifest(appVersion: version, schemaVersion: schema, createdAt: created.toLocal());
  }
}

String backupFileName(DateTime now) {
  String two(int value) => value.toString().padLeft(2, '0');
  return 'shednote-backup-${now.year}-${two(now.month)}-${two(now.day)}.zip';
}

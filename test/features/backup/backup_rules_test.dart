// Unit tests for the backup archive rules: allowed entry names, the manifest round trip and its rejection of
// foreign, malformed and newer backups, the file name and when Start should remind about a backup.

import 'package:flutter_test/flutter_test.dart';
import 'package:shednote/src/features/backup/application/backup_status.dart';
import 'package:shednote/src/features/backup/domain/backup_rules.dart';

void main() {
  test('only the manifest, the database and flat photo files are allowed', () {
    expect(classifyBackupEntry('manifest.json'), BackupEntryKind.manifest);
    expect(classifyBackupEntry('shednote.sqlite'), BackupEntryKind.database);
    expect(classifyBackupEntry('photos/item_12_1715.jpg'), BackupEntryKind.photo);
    expect(classifyBackupEntry('photos/BOARD.PNG'), BackupEntryKind.photo);
    for (final name in [
      '../shednote.sqlite',
      '/etc/passwd',
      'photos/../shednote.sqlite',
      'photos/..jpg',
      'photos/a..jpg',
      'photos/sub/a.jpg',
      'photos/.hidden.jpg',
      'photos/a.jpg.sh',
      'photos/a.exe',
      'photos\\a.jpg',
      'shared_prefs.xml',
      'photos/',
    ]) {
      expect(classifyBackupEntry(name), isNull, reason: name);
    }
    expect(isIgnorableDirectoryEntry('photos/'), isTrue);
    expect(isIgnorableDirectoryEntry('other/'), isFalse);
  });

  test('the manifest round-trips and rejects foreign, malformed and newer backups', () {
    final created = DateTime(2026, 11, 3, 18, 30);
    final manifest = BackupManifest(appVersion: '0.9.0', schemaVersion: 3, createdAt: created);
    final decoded = BackupManifest.decode(manifest.encode(), currentSchemaVersion: 3);
    expect(decoded.appVersion, '0.9.0');
    expect(decoded.schemaVersion, 3);
    expect(decoded.createdAt, created);

    Matcher problem(BackupProblem expected) =>
        throwsA(isA<BackupException>().having((error) => error.problem, 'problem', expected));
    expect(
      () => BackupManifest.decode(manifest.encode(), currentSchemaVersion: 2),
      problem(BackupProblem.newerVersion),
    );
    for (final source in [
      'not json',
      '[]',
      '{"app":"Other","format":1,"appVersion":"1","schemaVersion":1,"createdAt":"2026-01-01T00:00:00Z"}',
      '{"app":"ShedNote","format":2,"appVersion":"1","schemaVersion":1,"createdAt":"2026-01-01T00:00:00Z"}',
      '{"app":"ShedNote","format":1,"appVersion":"1","schemaVersion":0,"createdAt":"2026-01-01T00:00:00Z"}',
      '{"app":"ShedNote","format":1,"appVersion":"1","schemaVersion":1,"createdAt":"yesterday"}',
      '{"app":"ShedNote","format":1,"schemaVersion":1,"createdAt":"2026-01-01T00:00:00Z"}',
    ]) {
      expect(() => BackupManifest.decode(source, currentSchemaVersion: 3), problem(BackupProblem.notABackup));
    }
  });

  test('file name carries the date and Start reminds after a month or when there is none', () {
    expect(backupFileName(DateTime(2026, 3, 7, 22)), 'shednote-backup-2026-03-07.zip');
    final today = DateTime(2026, 5, 31);
    expect(backupIsDue(null, today), isTrue);
    expect(backupIsDue(DateTime(2026, 5, 1, 9), today), isFalse);
    expect(backupIsDue(DateTime(2026, 4, 30, 9), today), isTrue);
  });
}

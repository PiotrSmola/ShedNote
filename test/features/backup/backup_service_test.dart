// Tests for backup export and restore: a full round trip brings back every table and the photos (also a
// returned loan of a deleted item), photo paths that point anywhere but a restored photo are cleared, and
// archives that are not backups, unsafe, too large, newer or damaged are rejected without touching the data.

import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shednote/src/core/database/app_database.dart';
import 'package:shednote/src/core/providers.dart';
import 'package:shednote/src/features/backup/application/backup_service.dart';
import 'package:shednote/src/features/backup/application/backup_status.dart';
import 'package:shednote/src/features/backup/domain/backup_rules.dart';
import 'package:shednote/src/features/circuits/data/boards_repository.dart';
import 'package:shednote/src/features/circuits/domain/circuit_drafts.dart';
import 'package:shednote/src/features/items/data/items_repository.dart';
import 'package:shednote/src/features/loans/data/loans_repository.dart';
import 'package:shednote/src/features/loans/domain/loan_draft.dart';
import 'package:shednote/src/features/upkeep/data/upkeep_repository.dart';
import 'package:shednote/src/features/upkeep/domain/upkeep_draft.dart';
import 'package:shednote/src/features/upkeep/domain/upkeep_kind.dart';

import '../../helpers/test_app.dart';
import 'raw_zip.dart';

void main() {
  late TestHarness harness;
  late ProviderContainer container;
  late AppDatabase db;
  late BackupService service;
  late Directory scratch;

  setUp(() async {
    harness = await TestHarness.create();
    container = harness.container();
    db = harness.database;
    service = container.read(backupServiceProvider);
    scratch = createTestStorage().rootDirectory;
  });

  Matcher problem(BackupProblem expected) =>
      throwsA(isA<BackupException>().having((error) => error.problem, 'problem', expected));

  Future<void> seed() async {
    final now = harness.now;
    final items = ItemsRepository(db, clock: () => now);
    File('${harness.storage.photosDirectory.path}/item_1.jpg').writeAsBytesSync([1, 2, 3]);
    final drill = await items.insert(
      name: 'Wiertarka',
      homePlace: 'Garaż',
      note: 'Udarowa',
      photoPath: 'photos/item_1.jpg',
    );
    await items.insert(name: 'Łopata', homePlace: 'Szopa', note: '');
    await LoansRepository(db).create(LoanDraft.lentOut(itemId: drill, person: 'Marek', lentAt: now));
    final boards = BoardsRepository(db, clock: () => now);
    final board = await boards.insertBoard(name: 'Rozdzielnica');
    await boards.insertCircuit(board, CircuitDraft(number: 1, name: 'Kuchnia', feeds: 'Lodówka'));
    final upkeep = UpkeepRepository(db, clock: () => now);
    final task = await upkeep.insert(
      UpkeepDraft(
        name: 'Kominiarz',
        kind: UpkeepKind.chimneySweep,
        subject: 'Dom',
        intervalMonths: 12,
        nextDueAt: now,
      ),
    );
    await upkeep.markDone(task, now, note: 'OK');
  }

  Future<Map<String, int>> counts() async => {
    'items': (await db.select(db.items).get()).length,
    'loans': (await db.select(db.loans).get()).length,
    'boards': (await db.select(db.boards).get()).length,
    'circuits': (await db.select(db.circuits).get()).length,
    'upkeep': (await db.select(db.upkeepTasks).get()).length,
    'log': (await db.select(db.upkeepLog).get()).length,
  };

  Future<File> exportOne() async {
    expect(await service.export(), isTrue);
    return harness.files.shared.last;
  }

  File zip(Map<String, List<int>> entries, {List<ArchiveFile> extra = const []}) {
    final archive = Archive();
    entries.forEach((name, bytes) => archive.addFile(ArchiveFile.bytes(name, bytes)));
    extra.forEach(archive.addFile);
    final file = File('${scratch.path}/custom-${entries.length}-${extra.length}.zip');
    file.writeAsBytesSync(ZipEncoder().encodeBytes(archive));
    return file;
  }

  Map<String, List<int>> entriesOf(File backup) => {
    for (final entry in ZipDecoder().decodeBytes(backup.readAsBytesSync()).files)
      if (entry.isFile) entry.name: entry.readBytes()!,
  };

  Future<void> restoreFile(File file) async {
    harness.documents.next = file;
    final pending = await service.pick();
    await service.restore(pending!);
  }

  test('export, wipe and restore brings back every table and the photos', () async {
    await seed();
    final before = await counts();
    final backup = await exportOne();
    expect(backup.path, endsWith('shednote-backup-2026-05-10.zip'));
    expect(entriesOf(backup).keys, containsAll(['manifest.json', 'shednote.sqlite', 'photos/item_1.jpg']));
    expect(container.read(lastBackupProvider), harness.now);

    await db.delete(db.upkeepLog).go();
    await db.delete(db.circuits).go();
    await db.delete(db.loans).go();
    await db.delete(db.upkeepTasks).go();
    await db.delete(db.boards).go();
    await db.delete(db.items).go();
    harness.storage.photosDirectory.deleteSync(recursive: true);
    harness.storage.photosDirectory.createSync();
    File('${harness.storage.photosDirectory.path}/stray.jpg').writeAsBytesSync([9]);

    harness.documents.next = backup;
    final pending = await service.pick();
    expect(pending!.manifest.createdAt, harness.now);
    expect(pending.manifest.appVersion, '0.1.0');
    await service.restore(pending);

    expect(await counts(), before);
    final drill = await (db.select(db.items)..where((item) => item.name.equals('Wiertarka'))).getSingle();
    expect(drill.photoPath, 'photos/item_1.jpg');
    expect(drill.searchText, contains('wiertarka'));
    expect(File('${harness.storage.photosDirectory.path}/item_1.jpg').readAsBytesSync(), [1, 2, 3]);
    expect(File('${harness.storage.photosDirectory.path}/stray.jpg').existsSync(), isFalse);
    expect(pending.workDirectory.existsSync(), isFalse);
    expect(Directory('${harness.storage.rootDirectory.path}/.restore').existsSync(), isFalse);
  });

  test('a dismissed share sheet does not count as a backup', () async {
    harness.files.accept = false;
    expect(await service.export(), isFalse);
    expect(container.read(lastBackupProvider), isNull);
  });

  test('a cancelled pick returns nothing', () async {
    expect(await service.pick(), isNull);
  });

  test('broken or foreign archives are rejected and the data stays as it was', () async {
    await seed();
    final good = entriesOf(await exportOne());
    final before = await counts();

    final notZip = File('${scratch.path}/notes.zip')..writeAsStringSync('hello');
    final manifest = utf8.decode(good['manifest.json']!);
    final newer = manifest.replaceFirst(RegExp(r'"schemaVersion":\d+'), '"schemaVersion":99');
    final cases = <File, BackupProblem>{
      notZip: BackupProblem.notABackup,
      zip({'shednote.sqlite': good['shednote.sqlite']!}): BackupProblem.notABackup,
      zip({
        ...good,
        '../evil.jpg': [1],
      }): BackupProblem.unsafeEntry,
      zip({
        ...good,
        'photos/../../evil.jpg': [1],
      }): BackupProblem.unsafeEntry,
      zip(good, extra: [ArchiveFile.symlink('photos/link.jpg', '/etc/passwd')]): BackupProblem.unsafeEntry,
      zip({...good, 'manifest.json': utf8.encode(newer)}): BackupProblem.newerVersion,
    };
    for (final MapEntry(key: file, value: expected) in cases.entries) {
      harness.documents.next = file;
      await expectLater(service.pick(), problem(expected), reason: file.path);
    }

    final damaged = zip({...good, 'shednote.sqlite': utf8.encode('definitely not sqlite' * 100)});
    await expectLater(restoreFile(damaged), problem(BackupProblem.damaged));

    expect(await counts(), before);
    expect(File('${harness.storage.photosDirectory.path}/item_1.jpg').existsSync(), isTrue);
  });

  test('a backup over the size limit is refused before it is read', () async {
    harness.documents
      ..next = File('${scratch.path}/big.zip')
      ..tooLarge = true;
    harness.documents.next!.writeAsBytesSync(List.filled(16, 0));
    await expectLater(service.pick(), problem(BackupProblem.tooLarge));
  });

  test('a returned loan of an item deleted later survives the round trip', () async {
    final items = ItemsRepository(db, clock: () => harness.now);
    final loans = LoansRepository(db);
    final drill = await items.insert(name: 'Wiertarka', homePlace: 'Garaż', note: '');
    final loan = await loans.create(LoanDraft.lentOut(itemId: drill, person: 'Marek', lentAt: harness.now));
    await loans.markReturned(loan, harness.now);
    await (db.delete(db.items)..where((item) => item.id.equals(drill))).go();
    final backup = await exportOne();
    await db.delete(db.loans).go();

    await restoreFile(backup);

    final restored = await db.select(db.loans).getSingle();
    expect(restored.person, 'Marek');
    expect(restored.itemId, isNull);
    await expectLater(
      db
          .into(db.loans)
          .insert(
            LoansCompanion.insert(
              direction: LoanDirection.lentOut,
              itemName: 'X',
              person: 'Y',
              lentAt: harness.now,
              searchText: 'x',
            ),
          ),
      throwsA(anything),
    );
  });

  test('photo paths that do not name a restored photo are cleared', () async {
    final items = ItemsRepository(db, clock: () => harness.now);
    File('${harness.storage.photosDirectory.path}/good.jpg').writeAsBytesSync([7]);
    final canary = File('${harness.storage.rootDirectory.path}/canary.txt')..writeAsStringSync('keep');
    final good = await items.insert(name: 'Good', homePlace: 'A', note: '', photoPath: 'photos/good.jpg');
    final paths = ['shednote.sqlite', 'canary.txt', '/etc/hosts', 'photos/../canary.txt', 'photos/gone.jpg'];
    final bad = [
      for (final path in paths) await items.insert(name: path, homePlace: 'A', note: '', photoPath: path),
    ];
    final backup = await exportOne();

    await restoreFile(backup);

    expect(
      (await (db.select(db.items)..where((i) => i.id.equals(good))).getSingle()).photoPath,
      'photos/good.jpg',
    );
    for (final id in bad) {
      expect((await (db.select(db.items)..where((i) => i.id.equals(id))).getSingle()).photoPath, isNull);
    }
    final photos = container.read(photoStorageProvider);
    await photos.delete('canary.txt');
    await photos.delete('../canary.txt');
    expect(canary.existsSync(), isTrue);
    expect(photos.resolve('/etc/hosts').path, isNot('/etc/hosts'));
  });

  test('a database newer than the app is refused even with an older manifest', () async {
    await seed();
    final good = entriesOf(await exportOne());
    final staged = File('${scratch.path}/newer.sqlite')..writeAsBytesSync(good['shednote.sqlite']!);
    final raw = AppDatabase(NativeDatabase(staged));
    await raw.customStatement('PRAGMA user_version = 99');
    await raw.close();
    final before = await counts();

    await expectLater(
      restoreFile(zip({...good, 'shednote.sqlite': staged.readAsBytesSync()})),
      problem(BackupProblem.newerVersion),
    );
    expect(await counts(), before);
  });

  test('an entry whose zip64 size is negative is refused', () async {
    final good = entriesOf(await exportOne());
    final file = File('${scratch.path}/zip64.zip')
      ..writeAsBytesSync(
        rawZip([
          RawZipEntry('manifest.json', good['manifest.json']!),
          RawZipEntry('shednote.sqlite', good['shednote.sqlite']!),
          RawZipEntry('photos/bomb.jpg', List.filled(4 * 1024 * 1024, 0), zip64Size: -1),
        ]),
      );
    harness.documents.next = file;
    await expectLater(service.pick(), throwsA(isA<BackupException>()));
    expect(File('${harness.storage.photosDirectory.path}/bomb.jpg').existsSync(), isFalse);
  });
}

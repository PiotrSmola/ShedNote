// Widget tests for backup: Start reminds about a missing backup once there is data and the reminder goes
// away after exporting; Settings shows the last backup date, asks before restoring and explains rejected
// files. The service is faked here; the real export and restore are covered by backup_service_test.

import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shednote/src/app/app.dart';
import 'package:shednote/src/core/providers.dart';
import 'package:shednote/src/features/backup/application/backup_service.dart';
import 'package:shednote/src/features/backup/application/backup_status.dart';
import 'package:shednote/src/features/backup/domain/backup_rules.dart';
import 'package:shednote/src/features/items/data/items_repository.dart';

import '../../helpers/test_app.dart';

class FakeBackupService extends BackupService {
  FakeBackupService(this.ref, {this.pickProblem}) : super(ref);

  final Ref ref;
  final BackupProblem? pickProblem;
  int exports = 0;
  int restores = 0;
  int discards = 0;

  @override
  Future<bool> export() async {
    exports++;
    await ref.read(lastBackupProvider.notifier).record(ref.read(clockProvider)());
    return true;
  }

  @override
  Future<PendingRestore?> pick() async {
    final problem = pickProblem;
    if (problem != null) throw BackupException(problem);
    return PendingRestore(
      manifest: BackupManifest(appVersion: '0.1.0', schemaVersion: 1, createdAt: DateTime(2026, 4, 2, 18)),
      archive: File('unused.zip'),
      workDirectory: Directory('unused'),
    );
  }

  @override
  Future<void> discard(PendingRestore pending) async => discards++;

  @override
  Future<void> restore(PendingRestore pending) async => restores++;
}

void main() {
  late TestHarness harness;
  late FakeBackupService service;

  Future<void> start(WidgetTester tester, {bool withData = true, BackupProblem? pickProblem}) async {
    harness = await TestHarness.create(preferences: {'language': 'english'});
    if (withData) {
      await tester.runAsync(
        () => ItemsRepository(
          harness.database,
          clock: () => harness.now,
        ).insert(name: 'Drill', homePlace: 'Garage', note: ''),
      );
    }
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...harness.overrides,
          backupServiceProvider.overrideWith(
            (ref) => service = FakeBackupService(ref, pickProblem: pickProblem),
          ),
        ],
        child: const ShedNoteApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openSettings(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Restore from backup'), 200);
  }

  testWidgets('Start reminds about a backup until one is exported', (tester) async {
    await start(tester);
    expect(find.text('No backup yet'), findsOneWidget);

    await tester.tap(find.text('Back up now'));
    await tester.pumpAndSettle();

    expect(service.exports, 1);
    expect(find.text('No backup yet'), findsNothing);
    expect(harness.preferences.getString('lastBackupAt'), isNotNull);
  });

  testWidgets('an empty notebook shows no backup reminder', (tester) async {
    await start(tester, withData: false);
    expect(find.text('No backup yet'), findsNothing);
  });

  testWidgets('Settings exports, then restores only after confirming', (tester) async {
    await start(tester);
    await openSettings(tester);
    expect(find.text('Last backup: never'), findsOneWidget);

    await tester.tap(find.text('Export backup'));
    await tester.pumpAndSettle();
    expect(find.text('Last backup: May 10, 2026'), findsOneWidget);

    await tester.tap(find.text('Restore from backup'));
    await tester.pumpAndSettle();
    expect(find.text('Restore this backup?'), findsOneWidget);
    expect(find.textContaining('backup from April 2, 2026'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(service.restores, 0);
    expect(service.discards, 1);

    await tester.tap(find.text('Restore from backup'));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Restore')));
    await tester.pumpAndSettle();
    expect(service.restores, 1);
    expect(find.text('Backup restored.'), findsOneWidget);
  });

  testWidgets('a backup from a newer version is explained', (tester) async {
    await start(tester, pickProblem: BackupProblem.newerVersion);
    await openSettings(tester);

    await tester.tap(find.text('Restore from backup'));
    await tester.pumpAndSettle();

    expect(find.text('Restore this backup?'), findsNothing);
    expect(
      find.text('This backup comes from a newer version of ShedNote. Update the app first.'),
      findsOneWidget,
    );
  });
}

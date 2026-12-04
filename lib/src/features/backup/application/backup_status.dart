// Remembers when the last backup was shared, so Settings can show it and Start can remind about an old or
// missing backup once there is data worth keeping.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/time/dates.dart';
import '../../../core/time/today.dart';

const int backupReminderDays = 30;

class LastBackupController extends Notifier<DateTime?> {
  static const String preferenceKey = 'lastBackupAt';

  @override
  DateTime? build() {
    final stored = ref.watch(sharedPreferencesProvider).getString(preferenceKey);
    return stored == null ? null : DateTime.tryParse(stored)?.toLocal();
  }

  Future<void> record(DateTime at) async {
    state = at;
    await ref.read(sharedPreferencesProvider).setString(preferenceKey, at.toUtc().toIso8601String());
  }
}

final lastBackupProvider = NotifierProvider<LastBackupController, DateTime?>(LastBackupController.new);

bool backupIsDue(DateTime? lastBackup, DateTime today) =>
    lastBackup == null || daysUntil(today, lastBackup) > backupReminderDays;

final backupDueProvider = Provider<bool>(
  (ref) => backupIsDue(ref.watch(lastBackupProvider), ref.watch(todayProvider)),
);

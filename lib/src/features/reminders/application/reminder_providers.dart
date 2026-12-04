// Turns loans and upkeep schedules with due dates into the localised reminder set the app should have
// scheduled right now; empty when reminders are switched off, null until the data has loaded.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/notifications/reminder_scheduler.dart';
import '../../../core/providers.dart';
import '../../../core/time/dates.dart';
import '../../../core/time/today.dart';
import '../../settings/application/language_controller.dart';
import '../../settings/application/reminders_controller.dart';
import '../data/reminder_sources_repository.dart';
import '../domain/reminder_plan.dart';

class ReminderBatch {
  const ReminderBatch({required this.reminders, required this.channel});

  final List<ScheduledReminder> reminders;
  final ReminderChannel channel;
}

final reminderSourcesRepositoryProvider = Provider<ReminderSourcesRepository>(
  (ref) => ReminderSourcesRepository(ref.watch(databaseProvider)),
);

final reminderSourcesProvider = StreamProvider<List<ReminderSource>>(
  (ref) => ref.watch(reminderSourcesRepositoryProvider).watchSources(),
);

ScheduledReminder buildReminder(AppLocalizations l10n, PlannedReminder planned) {
  final source = planned.source;
  final date = formatDay(source.due, l10n.localeName);
  final body = switch (source.kind) {
    ReminderSourceKind.upkeep =>
      source.detail.isEmpty
          ? l10n.reminderUpkeepBody(date)
          : l10n.reminderUpkeepBodySubject(source.detail, date),
    ReminderSourceKind.lentOut => l10n.reminderLentOutBody(source.detail, date),
    ReminderSourceKind.borrowed => l10n.reminderBorrowedBody(source.detail, date),
  };
  return ScheduledReminder(
    id: planned.id,
    at: planned.at,
    title: l10n.reminderTitle(planned.daysBefore, source.name),
    body: body,
  );
}

final reminderBatchProvider = Provider<ReminderBatch?>((ref) {
  ref.watch(todayProvider);
  final l10n = lookupAppLocalizations(ref.watch(appLocaleProvider));
  final channel = ReminderChannel(
    name: l10n.reminderChannelName,
    description: l10n.reminderChannelDescription,
  );
  if (!ref.watch(remindersEnabledProvider)) return ReminderBatch(reminders: const [], channel: channel);
  final sources = ref.watch(reminderSourcesProvider).value;
  if (sources == null) return null;
  final now = ref.read(clockProvider)();
  return ReminderBatch(
    reminders: [for (final planned in planReminders(sources, now)) buildReminder(l10n, planned)],
    channel: channel,
  );
});

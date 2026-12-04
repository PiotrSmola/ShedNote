// Keeps the scheduled notifications in step with the data: whenever the planned reminder set changes, it is
// handed to the scheduler, one update at a time. The notification permission is asked once, the first time
// there is something to remind about (and again after reminders are switched back on). A failed permission
// request never stops the reminders from being scheduled.

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';
import '../../settings/application/reminders_controller.dart';
import '../application/reminder_providers.dart';

class ReminderSyncer extends ConsumerStatefulWidget {
  const ReminderSyncer({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<ReminderSyncer> createState() => _ReminderSyncerState();
}

class _ReminderSyncerState extends ConsumerState<ReminderSyncer> {
  Future<void> _queue = Future.value();

  @override
  void initState() {
    super.initState();
    ref.listenManual<ReminderBatch?>(reminderBatchProvider, (previous, next) {
      if (next == null) return;
      if (previous != null && listEquals(previous.reminders, next.reminders)) return;
      _queue = _queue.then((_) => _apply(next));
    }, fireImmediately: true);
  }

  Future<void> _apply(ReminderBatch batch) async {
    final scheduler = ref.read(reminderSchedulerProvider);
    final settings = ref.read(remindersEnabledProvider.notifier);
    if (batch.reminders.isNotEmpty && !settings.permissionAsked) {
      await settings.markPermissionAsked().catchError((Object _) {});
      await scheduler.requestPermission().catchError((Object _) => false);
    }
    try {
      await scheduler.replaceAll(batch.reminders, batch.channel);
    } on Object {
      return;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

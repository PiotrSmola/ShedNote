// Stores whether due-date reminder notifications are switched on (on by default) and whether the system has
// already been asked for the notification permission. Switching reminders on asks for the permission again.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';

class RemindersController extends Notifier<bool> {
  static const String preferenceKey = 'reminders';
  static const String permissionAskedKey = 'notificationPermissionAsked';

  @override
  bool build() => ref.watch(sharedPreferencesProvider).getBool(preferenceKey) ?? true;

  Future<void> select(bool enabled) async {
    state = enabled;
    await ref.read(sharedPreferencesProvider).setBool(preferenceKey, enabled);
    if (!enabled) return;
    await markPermissionAsked();
    try {
      await ref.read(reminderSchedulerProvider).requestPermission();
    } on Object {
      return;
    }
  }

  bool get permissionAsked => ref.read(sharedPreferencesProvider).getBool(permissionAskedKey) ?? false;

  Future<void> markPermissionAsked() => ref.read(sharedPreferencesProvider).setBool(permissionAskedKey, true);
}

final remindersEnabledProvider = NotifierProvider<RemindersController, bool>(RemindersController.new);

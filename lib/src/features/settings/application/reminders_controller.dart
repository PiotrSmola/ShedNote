// Stores whether due-date reminder notifications are switched on (on by default) and whether the system has
// already been asked for the notification permission. Switching reminders back on lets the permission be
// asked again the next time there is something to remind about.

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
    if (enabled) await ref.read(sharedPreferencesProvider).remove(permissionAskedKey);
  }

  bool get permissionAsked => ref.read(sharedPreferencesProvider).getBool(permissionAskedKey) ?? false;

  Future<void> markPermissionAsked() => ref.read(sharedPreferencesProvider).setBool(permissionAskedKey, true);
}

final remindersEnabledProvider = NotifierProvider<RemindersController, bool>(RemindersController.new);

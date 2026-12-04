// App-wide Riverpod providers for infrastructure: storage, database, photos, reminders, paper output, file
// sharing and picking, app version and preferences. Values that need async setup are created in main() and
// injected through overrides.

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'database/app_database.dart';
import 'files/document_picker.dart';
import 'files/file_sharer.dart';
import 'notifications/reminder_scheduler.dart';
import 'paper/paper_output.dart';
import 'photos/photo_cleanup.dart';
import 'photos/photo_cropper.dart';
import 'photos/photo_picker.dart';
import 'photos/photo_storage.dart';
import 'storage/app_storage.dart';
import 'theme/paper_style.dart';

final appStorageProvider = Provider<AppStorage>(
  (ref) => throw UnimplementedError('appStorageProvider must be overridden'),
);

final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPreferencesProvider must be overridden'),
);

final databaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase.atPath(ref.watch(appStorageProvider).databasePath);
  ref.onDispose(database.close);
  return database;
});

final photoStorageProvider = Provider<PhotoStorage>((ref) => PhotoStorage(ref.watch(appStorageProvider)));

final photoPickerProvider = Provider<PhotoPicker>((ref) => ImagePickerPhotoPicker());

final photoCropperProvider = Provider<PhotoCropper>((ref) => ImageCropperPhotoCropper());

final reminderSchedulerProvider = Provider<ReminderScheduler>((ref) => LocalNotificationsScheduler());

final paperOutputProvider = Provider<PaperOutput>((ref) => SystemPaperOutput());

final paperStyleProvider = FutureProvider<PaperStyle>((ref) => PaperStyle.load(rootBundle));

final fileSharerProvider = Provider<FileSharer>((ref) => SystemFileSharer());

final documentPickerProvider = Provider<DocumentPicker>((ref) => SystemDocumentPicker());

final appVersionProvider = FutureProvider<String>((ref) async => (await PackageInfo.fromPlatform()).version);

final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final photoCleanupProvider = Provider<PhotoCleanup>(
  (ref) => PhotoCleanup(
    ref.watch(databaseProvider),
    ref.watch(photoStorageProvider),
    clock: ref.watch(clockProvider),
  ),
);

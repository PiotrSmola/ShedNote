// Test helpers: an in-memory database, a temporary storage root, fakes for the photo picker, notifications,
// paper output, file sharing and document picking, and a ready-made widget harness wired with the same providers and localisations as the
// real app.

import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shednote/src/app/app.dart';
import 'package:shednote/src/app/feature_overrides.dart';
import 'package:shednote/src/core/database/app_database.dart';
import 'package:shednote/src/core/files/document_picker.dart';
import 'package:shednote/src/core/files/file_sharer.dart';
import 'package:shednote/src/core/notifications/reminder_scheduler.dart';
import 'package:shednote/src/core/paper/paper_output.dart';
import 'package:shednote/src/core/photos/photo_cropper.dart';
import 'package:shednote/src/core/photos/photo_picker.dart';
import 'package:shednote/src/core/providers.dart';
import 'package:shednote/src/core/sharing/text_sharer.dart';
import 'package:shednote/src/core/storage/app_storage.dart';
import 'package:shednote/src/core/theme/app_colors.dart';
import 'package:shednote/src/core/theme/app_theme.dart';
import 'package:shednote/src/features/loans/application/loans_providers.dart';

AppDatabase createTestDatabase() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
}

AppStorage createTestStorage() {
  final directory = Directory.systemTemp.createTempSync('shednote_test_');
  addTearDown(() {
    if (directory.existsSync()) directory.deleteSync(recursive: true);
  });
  final storage = AppStorage(directory);
  storage.photosDirectory.createSync(recursive: true);
  return storage;
}

class FakePhotoPicker implements PhotoPicker {
  String? nextPath;
  Object? error;

  @override
  Future<String?> pick(PhotoSource source) async {
    if (error case final error?) throw error;
    return nextPath;
  }
}

class FakePhotoCropper implements PhotoCropper {
  final List<String> requests = [];
  String? Function(String sourcePath) result = (sourcePath) => sourcePath;

  @override
  Future<String?> crop(String sourcePath, CropAppearance style) async {
    requests.add(sourcePath);
    return result(sourcePath);
  }
}

class FakeReminderScheduler implements ReminderScheduler {
  final List<List<ScheduledReminder>> batches = [];
  int permissionRequests = 0;
  Object? permissionError;

  List<ScheduledReminder> get current => batches.isEmpty ? const [] : batches.last;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    final error = permissionError;
    if (error != null) throw error;
    return true;
  }

  @override
  Future<void> replaceAll(List<ScheduledReminder> reminders, ReminderChannel channel) async =>
      batches.add(List.of(reminders));
}

class FakePaperOutput implements PaperOutput {
  final List<(String, Uint8List)> printed = [];
  final List<(List<PaperFile>, String?)> shared = [];
  final List<double> rasterized = [];

  static final Uint8List png = Uint8List.fromList([0x89, 0x50, 0x4e, 0x47]);

  @override
  Future<void> printPdf(Uint8List pdf, {required String jobName}) async => printed.add((jobName, pdf));

  @override
  Future<void> share(List<PaperFile> files, {String? text}) async => shared.add((files, text));

  @override
  Future<List<Uint8List>> rasterize(Uint8List pdf, {required double dpi}) async {
    rasterized.add(dpi);
    return [png];
  }
}

Future<void> waitUntil(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 200 && !done(); i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 20));
  }
  await tester.pumpAndSettle();
}

class FakeTextSharer implements TextSharer {
  final List<String> shared = [];

  @override
  Future<void> share(String text) async => shared.add(text);
}

class FakeFileSharer implements FileSharer {
  FakeFileSharer(this.keepDirectory);

  final Directory keepDirectory;
  final List<File> shared = [];
  bool accept = true;

  @override
  Future<bool> shareFile(String path, {required String name, required String mimeType}) async {
    if (!accept) return false;
    shared.add(await File(path).copy('${keepDirectory.path}/${shared.length}-$name'));
    return true;
  }
}

class FakeDocumentPicker implements DocumentPicker {
  File? next;
  bool tooLarge = false;

  @override
  Future<bool> pickInto(File destination, {required List<String> extensions, required int maxBytes}) async {
    final source = next;
    if (source == null) return false;
    if (tooLarge || await source.length() > maxBytes) throw const DocumentTooLargeException();
    await source.copy(destination.path);
    return true;
  }
}

class TestHarness {
  TestHarness({required this.database, required this.storage, required this.preferences});

  final AppDatabase database;
  final AppStorage storage;
  final SharedPreferences preferences;
  final FakePhotoPicker picker = FakePhotoPicker();
  final FakePhotoCropper cropper = FakePhotoCropper();
  final FakeTextSharer sharer = FakeTextSharer();
  final FakeReminderScheduler reminders = FakeReminderScheduler();
  final FakePaperOutput paper = FakePaperOutput();
  late final FakeFileSharer files = FakeFileSharer(createTestStorage().rootDirectory);
  final FakeDocumentPicker documents = FakeDocumentPicker();
  DateTime now = DateTime(2026, 5, 10, 12);

  static Future<TestHarness> create({Map<String, Object> preferences = const {}}) async {
    SharedPreferences.setMockInitialValues(preferences);
    final harness = TestHarness(
      database: createTestDatabase(),
      storage: createTestStorage(),
      preferences: await SharedPreferences.getInstance(),
    );
    addTearDown(harness.database.close);
    return harness;
  }

  List<Override> get overrides => [
    databaseProvider.overrideWithValue(database),
    appStorageProvider.overrideWithValue(storage),
    sharedPreferencesProvider.overrideWithValue(preferences),
    photoPickerProvider.overrideWithValue(picker),
    photoCropperProvider.overrideWithValue(cropper),
    reminderSchedulerProvider.overrideWithValue(reminders),
    paperOutputProvider.overrideWithValue(paper),
    clockProvider.overrideWithValue(() => now),
    textSharerProvider.overrideWithValue(sharer),
    fileSharerProvider.overrideWithValue(files),
    documentPickerProvider.overrideWithValue(documents),
    appVersionProvider.overrideWith((ref) async => '0.1.0'),
    ...featureOverrides,
  ];

  ProviderContainer container() {
    final container = ProviderContainer(overrides: overrides);
    addTearDown(container.dispose);
    return container;
  }

  Widget app() => ProviderScope(overrides: overrides, child: const ShedNoteApp());

  Widget screen(Widget child, {Locale locale = const Locale('en')}) => ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      theme: buildAppTheme(AppPalette.light),
      locale: locale,
      supportedLocales: const [Locale('en'), Locale('pl')],
      localizationsDelegates: ShedNoteApp.localizationsDelegates,
      home: child,
    ),
  );
}

Future<void> openTab(WidgetTester tester, String label) async {
  final navigation = find.byWidgetPredicate((widget) => widget is NavigationBar || widget is NavigationRail);
  await tester.tap(find.descendant(of: navigation, matching: find.text(label)));
  await tester.pumpAndSettle();
}

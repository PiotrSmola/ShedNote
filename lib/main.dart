// Entry point: prepares storage and preferences, registers font licences and starts the app.

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'src/app/app.dart';
import 'src/core/licenses/font_licenses.dart';
import 'src/core/providers.dart';
import 'src/core/storage/app_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicenses();
  final preferences = await SharedPreferences.getInstance();
  final storage = await AppStorage.open();
  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        appStorageProvider.overrideWithValue(storage),
      ],
      child: const ShedNoteApp(),
    ),
  );
}

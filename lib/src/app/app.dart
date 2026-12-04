// Root widget: light/dark theme (system or chosen, plain or festive), localisation (system / Polish /
// English), today's date refresh, reminder scheduling and the home shell.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/l10n/l10n.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../core/time/today.dart';
import '../features/reminders/ui/reminder_syncer.dart';
import '../features/settings/application/language_controller.dart';
import '../features/settings/application/theme_controller.dart';
import 'home_shell.dart';

class ShedNoteApp extends ConsumerWidget {
  const ShedNoteApp({super.key});

  static const List<LocalizationsDelegate<Object?>> localizationsDelegates = [
    AppLocalizations.delegate,
    ...GlobalMaterialLocalizations.delegates,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(languageProvider);
    final festive = ref.watch(festiveProvider);
    return MaterialApp(
      onGenerateTitle: (context) => context.l10n.appTitle,
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(festive ? AppPalette.festiveLight : AppPalette.light),
      darkTheme: buildAppTheme(festive ? AppPalette.festiveDark : AppPalette.dark),
      themeMode: themeModeFor(ref.watch(themeChoiceProvider)),
      locale: localeFor(language),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: localizationsDelegates,
      localeListResolutionCallback: (locales, supported) =>
          resolveAppLocale(locales == null || locales.isEmpty ? null : locales.first),
      home: const TodayRefresher(child: ReminderSyncer(child: HomeShell())),
    );
  }
}

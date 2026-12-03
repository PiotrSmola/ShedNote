// Root widget: theme, localisation (system / Polish / English) and the home shell.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/l10n/l10n.dart';
import '../core/theme/app_theme.dart';
import '../features/settings/application/language_controller.dart';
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
    return MaterialApp(
      onGenerateTitle: (context) => context.l10n.appTitle,
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      locale: localeFor(language),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: localizationsDelegates,
      localeListResolutionCallback: (locales, supported) =>
          resolveAppLocale(locales == null || locales.isEmpty ? null : locales.first),
      home: const HomeShell(),
    );
  }
}

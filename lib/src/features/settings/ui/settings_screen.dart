// Settings: language and theme choice, due-date reminders, where data is stored with backup export and
// restore, app version and open-source licences.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/readable_width.dart';
import '../../backup/ui/backup_actions.dart';
import '../application/language_controller.dart';
import '../application/reminders_controller.dart';
import '../application/theme_controller.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static Route<void> route() => MaterialPageRoute(builder: (_) => const SettingsScreen());

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final language = ref.watch(languageProvider);
    final themeChoice = ref.watch(themeChoiceProvider);
    final festive = ref.watch(festiveProvider);
    final reminders = ref.watch(remindersEnabledProvider);
    final version = ref.watch(appVersionProvider).value ?? '';

    Widget header(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.lg, AppSpacing.md, AppSpacing.sm),
      child: Text(text, style: theme.textTheme.titleLarge),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ReadableWidth(
        child: ListView(
          children: [
            header(l10n.settingsLanguage),
            RadioGroup<AppLanguage>(
              groupValue: language,
              onChanged: (value) {
                if (value != null) ref.read(languageProvider.notifier).select(value);
              },
              child: Column(
                children: [
                  RadioListTile(value: AppLanguage.system, title: Text(l10n.languageSystem)),
                  RadioListTile(value: AppLanguage.polish, title: Text(l10n.languagePolish)),
                  RadioListTile(value: AppLanguage.english, title: Text(l10n.languageEnglish)),
                ],
              ),
            ),
            const Divider(),
            header(l10n.settingsTheme),
            RadioGroup<AppThemeChoice>(
              groupValue: themeChoice,
              onChanged: (value) {
                if (value != null) ref.read(themeChoiceProvider.notifier).select(value);
              },
              child: Column(
                children: [
                  RadioListTile(
                    value: AppThemeChoice.system,
                    title: Text(l10n.themeSystem),
                    secondary: const Icon(Icons.brightness_auto_outlined),
                  ),
                  RadioListTile(
                    value: AppThemeChoice.light,
                    title: Text(l10n.themeLight),
                    secondary: const Icon(Icons.light_mode_outlined),
                  ),
                  RadioListTile(
                    value: AppThemeChoice.dark,
                    title: Text(l10n.themeDark),
                    secondary: const Icon(Icons.dark_mode_outlined),
                  ),
                ],
              ),
            ),
            SwitchListTile(
              value: festive,
              onChanged: (value) => ref.read(festiveProvider.notifier).select(value),
              title: Text(l10n.themeFestive),
              subtitle: Text(l10n.themeFestiveHint),
              secondary: const Icon(Icons.park_outlined),
            ),
            const Divider(),
            header(l10n.settingsReminders),
            SwitchListTile(
              value: reminders,
              onChanged: (value) => ref.read(remindersEnabledProvider.notifier).select(value),
              title: Text(l10n.remindersSwitch),
              subtitle: Text(l10n.remindersHint),
              secondary: const Icon(Icons.notifications_outlined),
            ),
            const Divider(),
            header(l10n.settingsData),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Text(l10n.settingsDataNote, style: theme.textTheme.bodyMedium),
            ),
            const SizedBox(height: AppSpacing.sm),
            const BackupSection(),
            const SizedBox(height: AppSpacing.md),
            const Divider(),
            header(l10n.settingsAbout),
            ListTile(
              title: Text(l10n.appTitle),
              subtitle: version.isEmpty ? null : Text(l10n.settingsVersion(version)),
            ),
            ListTile(
              title: Text(l10n.settingsLicenses),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => showLicensePage(
                context: context,
                applicationName: l10n.appTitle,
                applicationVersion: version,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}

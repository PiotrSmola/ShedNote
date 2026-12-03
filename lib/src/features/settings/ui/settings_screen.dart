// Settings: language choice, a note on where data is stored, app version and open-source licences.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_spacing.dart';
import '../application/language_controller.dart';

final _packageInfoProvider = FutureProvider<PackageInfo>((ref) => PackageInfo.fromPlatform());

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static Route<void> route() => MaterialPageRoute(builder: (_) => const SettingsScreen());

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final language = ref.watch(languageProvider);
    final version = ref.watch(_packageInfoProvider).value?.version ?? '';

    Widget header(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.lg, AppSpacing.md, AppSpacing.sm),
      child: Text(text, style: theme.textTheme.titleLarge),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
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
          header(l10n.settingsData),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Text(l10n.settingsDataNote, style: theme.textTheme.bodyMedium),
          ),
          const SizedBox(height: AppSpacing.md),
          const Divider(),
          header(l10n.settingsAbout),
          ListTile(title: Text(l10n.appTitle), subtitle: Text(l10n.settingsVersion(version))),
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
    );
  }
}

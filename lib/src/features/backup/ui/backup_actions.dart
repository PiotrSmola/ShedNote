// Backup in the UI: the Settings section (export, restore, last backup date), the Start reminder card when
// the last backup is missing or old, and the shared flows with a progress dialog, a restore confirmation and
// a clear message for every problem.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/time/dates.dart';
import '../../../core/time/today.dart';
import '../application/backup_service.dart';
import '../application/backup_status.dart';
import '../domain/backup_rules.dart';

String backupProblemText(AppLocalizations l10n, BackupProblem problem) => switch (problem) {
  BackupProblem.notABackup => l10n.backupErrorNotBackup,
  BackupProblem.unsafeEntry => l10n.backupErrorUnsafe,
  BackupProblem.tooLarge => l10n.backupErrorTooLarge,
  BackupProblem.newerVersion => l10n.backupErrorNewer,
  BackupProblem.damaged => l10n.backupErrorDamaged,
};

Future<T> _withProgress<T>(BuildContext context, Future<T> Function() run) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  final l10n = context.l10n;
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => PopScope(
      canPop: false,
      child: AlertDialog(
        content: Row(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: Text(l10n.backupWorking)),
          ],
        ),
      ),
    ),
  );
  try {
    return await run();
  } finally {
    navigator.pop();
  }
}

Future<void> exportBackup(BuildContext context, WidgetRef ref) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  try {
    await _withProgress(context, () => ref.read(backupServiceProvider).export());
  } catch (_) {
    messenger.showSnackBar(SnackBar(content: Text(l10n.backupExportFailed)));
  }
}

Future<void> restoreBackup(BuildContext context, WidgetRef ref) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final service = ref.read(backupServiceProvider);
  final PendingRestore? pending;
  try {
    pending = await service.pick();
  } on BackupException catch (error) {
    messenger.showSnackBar(SnackBar(content: Text(backupProblemText(l10n, error.problem))));
    return;
  } catch (_) {
    messenger.showSnackBar(SnackBar(content: Text(l10n.backupErrorDamaged)));
    return;
  }
  if (pending == null) return;
  if (!context.mounted) {
    await service.discard(pending);
    return;
  }
  final bool? confirmed;
  try {
    confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.backupConfirmTitle),
        content: Text(l10n.backupConfirmBody(formatDay(pending!.manifest.createdAt, l10n.localeName))),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.actionCancel)),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.backupConfirmAction),
          ),
        ],
      ),
    );
  } catch (_) {
    await service.discard(pending);
    rethrow;
  }

  if (confirmed != true || !context.mounted) {
    await service.discard(pending);
    return;
  }
  try {
    await _withProgress(context, () => service.restore(pending!));
    messenger.showSnackBar(SnackBar(content: Text(l10n.backupRestored)));
  } on BackupException catch (error) {
    messenger.showSnackBar(SnackBar(content: Text(backupProblemText(l10n, error.problem))));
  } catch (_) {
    messenger.showSnackBar(SnackBar(content: Text(l10n.backupErrorDamaged)));
  }
}

class BackupSection extends ConsumerWidget {
  const BackupSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final last = ref.watch(lastBackupProvider);
    return Column(
      children: [
        ListTile(
          leading: const Icon(Icons.archive_outlined),
          title: Text(l10n.backupExport),
          subtitle: Text(last == null ? l10n.backupNever : l10n.backupLast(formatDay(last, l10n.localeName))),
          onTap: () => exportBackup(context, ref),
        ),
        ListTile(
          leading: const Icon(Icons.unarchive_outlined),
          title: Text(l10n.backupImport),
          subtitle: Text(l10n.backupImportHint),
          onTap: () => restoreBackup(context, ref),
        ),
      ],
    );
  }
}

class BackupReminderCard extends ConsumerWidget {
  const BackupReminderCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final last = ref.watch(lastBackupProvider);
    final today = ref.watch(todayProvider);
    if (!ref.watch(backupDueProvider)) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.archive_outlined, color: theme.colorScheme.primary),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    last == null ? l10n.homeBackupNever : l10n.homeBackupOld(daysUntil(today, last)),
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(l10n.homeBackupHint, style: theme.textTheme.bodyMedium),
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => exportBackup(context, ref),
                child: Text(l10n.homeBackupAction),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Upkeep details: what, where, how often and when next, with "Mark as done" (records the date in the history
// and moves the next date), the history itself, edit and delete.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/field_limits.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/time/dates.dart';
import '../../../core/time/today.dart';
import '../../../core/widgets/confirm_delete_dialog.dart';
import '../../../core/widgets/date_field.dart';
import '../../../core/widgets/readable_width.dart';
import '../application/upkeep_providers.dart';
import '../domain/upkeep_kind.dart';
import 'upkeep_form_screen.dart';
import 'widgets/upkeep_kinds.dart';
import 'widgets/upkeep_tile.dart';

class UpkeepDetailScreen extends ConsumerWidget {
  const UpkeepDetailScreen({super.key, required this.taskId, this.onClosed});

  final int taskId;
  final VoidCallback? onClosed;

  static Route<void> route(int taskId) =>
      MaterialPageRoute(builder: (_) => UpkeepDetailScreen(taskId: taskId));

  Future<void> _delete(BuildContext context, WidgetRef ref, UpkeepTask task) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    if (!await confirmDelete(context, task.name)) return;
    try {
      await ref.read(upkeepRepositoryProvider).delete(task.id);
      if (!context.mounted) return;
      final closed = onClosed;
      if (closed != null) {
        closed();
      } else {
        navigator.pop();
      }
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.deleteFailed)));
    }
  }

  Future<void> _deleteEntry(BuildContext context, WidgetRef ref, UpkeepLogEntry entry) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    if (!await confirmDelete(context, formatDay(entry.doneAt, l10n.localeName))) return;
    try {
      await ref.read(upkeepRepositoryProvider).deleteLogEntry(entry.id);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.deleteFailed)));
    }
  }

  Future<void> _markDone(BuildContext context, WidgetRef ref, UpkeepTask task) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final result = await showDialog<_DoneResult>(
      context: context,
      builder: (_) => _MarkDoneDialog(today: ref.read(todayProvider)),
    );
    if (result == null) return;
    try {
      await ref.read(upkeepRepositoryProvider).markDone(task.id, result.date, note: result.note);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.saveFailed)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return ref
        .watch(upkeepTaskProvider(taskId))
        .when(
          loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
          error: (error, _) => Scaffold(
            appBar: AppBar(),
            body: Center(child: Text(l10n.loadFailed)),
          ),
          data: (task) => task == null
              ? Scaffold(
                  appBar: AppBar(),
                  body: Center(child: Text(l10n.upkeepNotFound)),
                )
              : _Details(
                  task: task,
                  onEdit: () => Navigator.of(context).push(UpkeepFormScreen.route(task: task)),
                  onDelete: () => _delete(context, ref, task),
                  onMarkDone: () => _markDone(context, ref, task),
                  onDeleteEntry: (entry) => _deleteEntry(context, ref, entry),
                ),
        );
  }
}

class _Details extends ConsumerWidget {
  const _Details({
    required this.task,
    required this.onEdit,
    required this.onDelete,
    required this.onMarkDone,
    required this.onDeleteEntry,
  });

  final UpkeepTask task;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onMarkDone;
  final ValueChanged<UpkeepLogEntry> onDeleteEntry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final styles = AppTextStyles.of(context);
    final today = ref.watch(todayProvider);
    final kind = UpkeepKind.fromKey(task.kind);
    final log = ref.watch(upkeepLogProvider(task.id)).value ?? const <UpkeepLogEntry>[];
    final nextDue = task.nextDueAt;

    Widget field(String label, String value, {TextStyle? style}) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: styles.fieldLabel),
          const SizedBox(height: AppSpacing.xs),
          Text(value, style: style ?? theme.textTheme.bodyLarge),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(task.name),
        actions: [
          IconButton(tooltip: l10n.actionEdit, icon: const Icon(Icons.edit_outlined), onPressed: onEdit),
          IconButton(tooltip: l10n.actionDelete, icon: const Icon(Icons.delete_outline), onPressed: onDelete),
        ],
      ),
      body: ReadableWidth(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            Row(
              children: [
                Icon(iconForKind(kind), color: theme.colorScheme.primary),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    upkeepStatusText(l10n, nextDue, today),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: upkeepStatusStyle(context, nextDue, today)?.color,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            field(l10n.upkeepKindLabel, kindLabel(l10n, kind)),
            if (task.subject.isNotEmpty) field(l10n.upkeepSubjectTitle, task.subject),
            field(l10n.upkeepIntervalLabel, intervalLabel(l10n, task.intervalMonths)),
            if (nextDue != null) field(l10n.upkeepNextDueLabel, formatDay(nextDue, l10n.localeName)),
            if (task.note.isNotEmpty) field(l10n.itemNote, task.note),
            if (nextDue != null) ...[
              const SizedBox(height: AppSpacing.sm),
              FilledButton.icon(
                onPressed: onMarkDone,
                icon: const Icon(Icons.task_alt),
                label: Text(l10n.upkeepMarkDone),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            Semantics(header: true, child: Text(l10n.upkeepHistory, style: theme.textTheme.titleLarge)),
            const SizedBox(height: AppSpacing.sm),
            if (log.isEmpty) Text(l10n.upkeepHistoryEmpty, style: theme.textTheme.bodyMedium),
            for (final entry in log)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.check_circle_outline),
                title: Text(formatDay(entry.doneAt, l10n.localeName)),
                subtitle: entry.note.isEmpty ? null : Text(entry.note),
                trailing: IconButton(
                  tooltip: l10n.actionDelete,
                  icon: const Icon(Icons.close),
                  onPressed: () => onDeleteEntry(entry),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DoneResult {
  const _DoneResult(this.date, this.note);

  final DateTime date;
  final String note;
}

class _MarkDoneDialog extends StatefulWidget {
  const _MarkDoneDialog({required this.today});

  final DateTime today;

  @override
  State<_MarkDoneDialog> createState() => _MarkDoneDialogState();
}

class _MarkDoneDialogState extends State<_MarkDoneDialog> {
  static const int _yearsBack = 10;

  late DateTime _date = widget.today;
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.upkeepMarkDone),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DateField(
              label: l10n.upkeepDoneOnLabel,
              value: _date,
              firstDate: DateTime(widget.today.year - _yearsBack),
              lastDate: widget.today,
              onChanged: (value) => setState(() => _date = value ?? _date),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _note,
              maxLength: FieldLimits.longText,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: l10n.upkeepDoneNoteLabel, counterText: ''),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.actionCancel)),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_DoneResult(_date, _note.text)),
          child: Text(l10n.actionSave),
        ),
      ],
    );
  }
}

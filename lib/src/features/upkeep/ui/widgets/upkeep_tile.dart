// One upkeep schedule in a list: its icon, name, object and how soon it is due (overdue in the accent colour,
// done in the positive colour).

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/time/dates.dart';
import '../../../../core/time/today.dart';
import '../../domain/upkeep_kind.dart';
import '../../domain/upkeep_schedule.dart';
import 'upkeep_kinds.dart';

String upkeepStatusText(AppLocalizations l10n, DateTime? nextDueAt, DateTime today) {
  if (nextDueAt == null) return l10n.upkeepStatusDone;
  final days = daysUntil(nextDueAt, today);
  if (days < 0) return l10n.upkeepStatusOverdue(-days);
  if (days == 0) return l10n.upkeepStatusToday;
  if (days <= upkeepSoonDays) return l10n.upkeepStatusSoon(days);
  return l10n.upkeepStatusDue(formatDay(nextDueAt, l10n.localeName));
}

TextStyle? upkeepStatusStyle(BuildContext context, DateTime? nextDueAt, DateTime today) {
  final styles = AppTextStyles.of(context);
  return switch (urgencyOf(nextDueAt, today)) {
    UpkeepUrgency.overdue => styles.highlightedSubtitle,
    UpkeepUrgency.done => styles.positiveLabel,
    UpkeepUrgency.soon || UpkeepUrgency.later => null,
  };
}

class UpkeepTile extends ConsumerWidget {
  const UpkeepTile({super.key, required this.task, required this.onTap, this.selected = false});

  final UpkeepTask task;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final today = ref.watch(todayProvider);
    return ListTile(
      onTap: onTap,
      selected: selected,
      leading: Icon(iconForKind(UpkeepKind.fromKey(task.kind))),
      title: Text(task.name),
      subtitle: Text.rich(
        TextSpan(
          children: [
            if (task.subject.isNotEmpty) TextSpan(text: '${task.subject}${l10n.listSeparator}'),
            TextSpan(
              text: upkeepStatusText(l10n, task.nextDueAt, today),
              style: upkeepStatusStyle(context, task.nextDueAt, today),
            ),
          ],
        ),
      ),
    );
  }
}

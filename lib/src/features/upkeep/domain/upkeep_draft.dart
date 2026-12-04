// Values entered in the upkeep form, normalised before saving. A schedule without an interval is a one-off;
// an optional "last done" date is recorded in the history when the schedule is created. A finished one-off has
// no next date and keeps none when it is edited.

import '../../../core/time/dates.dart';
import 'upkeep_kind.dart';

class UpkeepDraft {
  UpkeepDraft({
    required String name,
    required this.kind,
    String subject = '',
    required this.intervalMonths,
    required DateTime? nextDueAt,
    DateTime? lastDoneAt,
    String note = '',
  }) : name = name.trim(),
       subject = subject.trim(),
       note = note.trim(),
       nextDueAt = nextDueAt == null ? null : dateOnly(nextDueAt),
       lastDoneAt = lastDoneAt == null ? null : dateOnly(lastDoneAt);

  static const List<int> intervalChoices = [1, 2, 3, 6, 12, 18, 24, 36, 48, 60, 120];

  final String name;
  final UpkeepKind kind;
  final String subject;
  final int? intervalMonths;
  final DateTime? nextDueAt;
  final DateTime? lastDoneAt;
  final String note;

  bool get isValid {
    final interval = intervalMonths;
    return name.isNotEmpty && (interval == null || interval > 0);
  }
}

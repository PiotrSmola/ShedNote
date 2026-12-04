// Pure date rules for upkeep: adding whole months without overflowing short months, the next due date after
// a completion, how urgent a schedule is today, and the list order (overdue and soonest first, done last).

import '../../../core/time/dates.dart';

const int upkeepSoonDays = 7;

enum UpkeepUrgency { overdue, soon, later, done }

DateTime addMonths(DateTime date, int months) {
  final total = date.year * 12 + (date.month - 1) + months;
  final year = total ~/ 12;
  final month = total % 12 + 1;
  final lastDay = DateTime(year, month + 1, 0).day;
  return DateTime(year, month, date.day > lastDay ? lastDay : date.day);
}

DateTime? nextDueAfter(DateTime doneAt, int? intervalMonths) =>
    intervalMonths == null ? null : addMonths(dateOnly(doneAt), intervalMonths);

UpkeepUrgency urgencyOf(DateTime? nextDueAt, DateTime today) {
  if (nextDueAt == null) return UpkeepUrgency.done;
  final days = daysUntil(nextDueAt, today);
  if (days < 0) return UpkeepUrgency.overdue;
  if (days <= upkeepSoonDays) return UpkeepUrgency.soon;
  return UpkeepUrgency.later;
}

int compareByDue(DateTime? a, int aId, DateTime? b, int bId) {
  if (a == null && b == null) return aId.compareTo(bId);
  if (a == null) return 1;
  if (b == null) return -1;
  final byDate = a.compareTo(b);
  return byDate != 0 ? byDate : aId.compareTo(bId);
}

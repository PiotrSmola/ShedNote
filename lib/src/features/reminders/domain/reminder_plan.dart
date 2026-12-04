// Pure planning of due-date reminders: for every loan or upkeep schedule with a due date, a reminder at 09:00
// seven days and one day before, skipping times already past, with stable ids and a cap on how many are set.

enum ReminderSourceKind { lentOut, borrowed, upkeep }

class ReminderSource {
  const ReminderSource({
    required this.kind,
    required this.id,
    required this.name,
    required this.detail,
    required this.due,
  });

  final ReminderSourceKind kind;
  final int id;
  final String name;
  final String detail;
  final DateTime due;
}

class PlannedReminder {
  const PlannedReminder({required this.source, required this.daysBefore, required this.at});

  final ReminderSource source;
  final int daysBefore;
  final DateTime at;

  int get id => source.kind.index * 100000000 + source.id * 10 + (daysBefore == 1 ? 1 : 0);
}

const List<int> reminderDaysBefore = [7, 1];
const int reminderHour = 9;
const int maxReminders = 100;

List<PlannedReminder> planReminders(Iterable<ReminderSource> sources, DateTime now) {
  final planned = <PlannedReminder>[];
  for (final source in sources) {
    for (final days in reminderDaysBefore) {
      final due = source.due;
      final at = DateTime(due.year, due.month, due.day - days, reminderHour);
      if (at.isAfter(now)) planned.add(PlannedReminder(source: source, daysBefore: days, at: at));
    }
  }
  planned.sort((a, b) {
    final byTime = a.at.compareTo(b.at);
    return byTime != 0 ? byTime : a.id.compareTo(b.id);
  });
  return planned.take(maxReminders).toList();
}

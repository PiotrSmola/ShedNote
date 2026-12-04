// Unit tests for reminder planning and texts: 7 and 1 day before at 09:00, past times skipped, stable ids,
// the cap, and localised titles and bodies.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shednote/src/core/l10n/l10n.dart';
import 'package:shednote/src/features/reminders/application/reminder_providers.dart';
import 'package:shednote/src/features/reminders/domain/reminder_plan.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('pl');
  });

  ReminderSource source({
    ReminderSourceKind kind = ReminderSourceKind.upkeep,
    int id = 1,
    String detail = '',
    required DateTime due,
  }) => ReminderSource(kind: kind, id: id, name: 'Kominiarz', detail: detail, due: due);

  test('plans reminders at 09:00 seven days and one day before the due date', () {
    final planned = planReminders([source(due: DateTime(2026, 6, 20))], DateTime(2026, 5, 10, 12));
    expect(planned.map((p) => (p.daysBefore, p.at)), [
      (7, DateTime(2026, 6, 13, 9)),
      (1, DateTime(2026, 6, 19, 9)),
    ]);
  });

  test('skips reminder times that have already passed', () {
    final now = DateTime(2026, 5, 10, 12);
    expect(planReminders([source(due: DateTime(2026, 5, 14))], now).map((p) => p.daysBefore), [1]);
    expect(planReminders([source(due: DateTime(2026, 5, 11))], now), isEmpty);
    expect(planReminders([source(due: DateTime(2026, 5, 1))], now), isEmpty);
  });

  test('ids are stable and unique across kinds and days', () {
    final now = DateTime(2026, 5, 10);
    final due = DateTime(2026, 7, 1);
    final planned = planReminders([
      for (final kind in ReminderSourceKind.values) source(kind: kind, id: 7, due: due),
      source(id: 8, due: due),
    ], now);
    final ids = planned.map((p) => p.id).toList();
    expect(ids.toSet(), hasLength(ids.length));
    expect(planReminders([source(id: 7, due: due)], now).map((p) => p.id), [200000070, 200000071]);
  });

  test('keeps only the earliest reminders when there are too many', () {
    final now = DateTime(2026, 5, 10);
    final planned = planReminders([
      for (var i = 0; i < 80; i++)
        source(
          id: i,
          due: DateTime(2026, 6, 1).add(Duration(days: i)),
        ),
    ], now);
    expect(planned, hasLength(maxReminders));
    expect(planned.first.at, DateTime(2026, 5, 25, 9));
    for (var i = 1; i < planned.length; i++) {
      expect(planned[i].at.isBefore(planned[i - 1].at), isFalse);
    }
  });

  test('builds English and Polish texts for every kind', () {
    final en = lookupAppLocalizations(const Locale('en'));
    final pl = lookupAppLocalizations(const Locale('pl'));
    final upkeep = PlannedReminder(
      source: source(detail: 'Dom', due: DateTime(2026, 6, 20)),
      daysBefore: 7,
      at: DateTime(2026, 6, 13, 9),
    );
    final tomorrow = PlannedReminder(
      source: source(kind: ReminderSourceKind.borrowed, detail: 'Sąsiad', due: DateTime(2026, 6, 20)),
      daysBefore: 1,
      at: DateTime(2026, 6, 19, 9),
    );

    final enUpkeep = buildReminder(en, upkeep);
    expect((enUpkeep.id, enUpkeep.at, enUpkeep.title), (upkeep.id, upkeep.at, 'In 7 days: Kominiarz'));
    expect(enUpkeep.body, startsWith('Dom · due '));
    expect(buildReminder(en, tomorrow).title, 'Tomorrow: Kominiarz');
    expect(buildReminder(en, tomorrow).body, startsWith('Give it back to Sąsiad by '));
    expect(buildReminder(pl, upkeep).title, isNot(enUpkeep.title));
    expect(buildReminder(pl, tomorrow).body, contains('Sąsiad'));
  });
}

// Unit tests for the upkeep date rules: month arithmetic, next due dates, urgency and list order.

import 'package:flutter_test/flutter_test.dart';
import 'package:shednote/src/features/upkeep/domain/upkeep_draft.dart';
import 'package:shednote/src/features/upkeep/domain/upkeep_kind.dart';
import 'package:shednote/src/features/upkeep/domain/upkeep_schedule.dart';

void main() {
  test('addMonths keeps the day and clamps it to the end of short months', () {
    expect(addMonths(DateTime(2026, 5, 10), 12), DateTime(2027, 5, 10));
    expect(addMonths(DateTime(2026, 1, 31), 1), DateTime(2026, 2, 28));
    expect(addMonths(DateTime(2028, 1, 31), 1), DateTime(2028, 2, 29));
    expect(addMonths(DateTime(2026, 11, 15), 3), DateTime(2027, 2, 15));
    expect(addMonths(DateTime(2026, 8, 31), 6), DateTime(2027, 2, 28));
  });

  test('nextDueAfter repeats from the completion day and ends one-offs', () {
    expect(nextDueAfter(DateTime(2026, 5, 10, 18, 30), 6), DateTime(2026, 11, 10));
    expect(nextDueAfter(DateTime(2026, 5, 10), null), isNull);
  });

  test('urgencyOf sorts dates into overdue, soon, later and done', () {
    final today = DateTime(2026, 5, 10);
    expect(urgencyOf(DateTime(2026, 5, 9), today), UpkeepUrgency.overdue);
    expect(urgencyOf(DateTime(2026, 5, 10), today), UpkeepUrgency.soon);
    expect(urgencyOf(DateTime(2026, 5, 17), today), UpkeepUrgency.soon);
    expect(urgencyOf(DateTime(2026, 5, 18), today), UpkeepUrgency.later);
    expect(urgencyOf(null, today), UpkeepUrgency.done);
  });

  test('compareByDue orders by date, then id, with finished schedules last', () {
    final entries = [
      (null, 1),
      (DateTime(2026, 6, 1), 4),
      (DateTime(2026, 5, 1), 3),
      (DateTime(2026, 6, 1), 2),
    ]..sort((a, b) => compareByDue(a.$1, a.$2, b.$1, b.$2));
    expect(entries.map((e) => e.$2), [3, 2, 4, 1]);
  });

  test('drafts trim text, drop the time of day and need a name', () {
    final draft = UpkeepDraft(
      name: '  Kominiarz ',
      kind: UpkeepKind.chimneySweep,
      subject: ' Dom ',
      intervalMonths: 12,
      nextDueAt: DateTime(2026, 5, 10, 15),
    );
    expect((draft.name, draft.subject, draft.nextDueAt), ('Kominiarz', 'Dom', DateTime(2026, 5, 10)));
    expect(draft.isValid, isTrue);
    expect(
      UpkeepDraft(name: ' ', kind: UpkeepKind.other, intervalMonths: null, nextDueAt: DateTime(2026)).isValid,
      isFalse,
    );
  });

  test('every template kind round-trips through its key', () {
    for (final kind in UpkeepKind.values) {
      expect(UpkeepKind.fromKey(kind.key), kind);
    }
    expect(UpkeepKind.fromKey('unknown'), UpkeepKind.other);
  });
}

// Unit tests for the Start tab attention list: loans and upkeep merged by due date, entries without one dropped.

import 'package:flutter_test/flutter_test.dart';
import 'package:shednote/src/core/database/app_database.dart';
import 'package:shednote/src/features/home/domain/attention_entry.dart';

void main() {
  Loan loan(int id, DateTime? due) => Loan(
    id: id,
    direction: LoanDirection.borrowed,
    itemName: 'Drabina',
    person: 'Sąsiad',
    lentAt: DateTime(2026, 5, 1),
    dueAt: due,
    note: '',
    searchText: '',
  );

  UpkeepTask task(int id, DateTime? due) => UpkeepTask(
    id: id,
    name: 'Kominiarz',
    kind: 'chimney_sweep',
    subject: '',
    intervalMonths: 12,
    nextDueAt: due,
    note: '',
    searchText: '',
    createdAt: DateTime(2026),
  );

  test('merges loans and upkeep, earliest first', () {
    final entries = attentionEntries(
      [loan(1, DateTime(2026, 5, 12)), loan(2, null)],
      [task(3, DateTime(2026, 5, 2)), task(4, DateTime(2026, 5, 15)), task(5, null)],
    );
    expect(entries.map((e) => e.dueAt), [DateTime(2026, 5, 2), DateTime(2026, 5, 12), DateTime(2026, 5, 15)]);
    expect(entries.map((e) => e.runtimeType), [AttentionUpkeep, AttentionLoan, AttentionUpkeep]);
  });
}

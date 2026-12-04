// Entries of the Start tab's attention list: loans and upkeep tasks due soon, merged and sorted by due date.

import '../../../core/database/app_database.dart';

sealed class AttentionEntry {
  const AttentionEntry();

  DateTime get dueAt;
}

class AttentionLoan extends AttentionEntry {
  const AttentionLoan(this.loan);

  final Loan loan;

  @override
  DateTime get dueAt => loan.dueAt!;
}

class AttentionUpkeep extends AttentionEntry {
  const AttentionUpkeep(this.task);

  final UpkeepTask task;

  @override
  DateTime get dueAt => task.nextDueAt!;
}

List<AttentionEntry> attentionEntries(List<Loan> loans, List<UpkeepTask> tasks) {
  final entries = <AttentionEntry>[
    for (final loan in loans)
      if (loan.dueAt != null) AttentionLoan(loan),
    for (final task in tasks)
      if (task.nextDueAt != null) AttentionUpkeep(task),
  ];
  return entries..sort((a, b) => a.dueAt.compareTo(b.dueAt));
}

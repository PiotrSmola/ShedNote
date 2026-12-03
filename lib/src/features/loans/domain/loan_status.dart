// Pure rules about a loan's state: active, overdue, and the order loans are listed in.

import '../../../core/database/app_database.dart';
import '../../../core/time/dates.dart';

extension LoanStatus on Loan {
  bool get isActive => returnedAt == null;

  bool isOverdueOn(DateTime today) {
    final due = dueAt;
    return isActive && due != null && isBeforeDay(due, today);
  }
}

int compareLoansForList(Loan a, Loan b) {
  if (a.isActive != b.isActive) return a.isActive ? -1 : 1;
  final byDate = a.isActive ? b.lentAt.compareTo(a.lentAt) : b.returnedAt!.compareTo(a.returnedAt!);
  return byDate != 0 ? byDate : b.id.compareTo(a.id);
}

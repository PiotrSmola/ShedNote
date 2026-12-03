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
  if (a.isActive) return b.lentAt.compareTo(a.lentAt);
  return b.returnedAt!.compareTo(a.returnedAt!);
}

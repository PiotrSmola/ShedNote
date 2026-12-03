// Builds the reminder text shared with the person who borrowed an item, in the current UI language.

import '../../../core/database/app_database.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/time/dates.dart';

String buildReminderMessage(AppLocalizations l10n, Loan loan) {
  final lentOn = formatDay(loan.lentAt, l10n.localeName);
  final due = loan.dueAt;
  if (due == null) {
    return l10n.reminderMessage(loan.person, loan.itemName, lentOn);
  }
  return l10n.reminderMessageWithDue(loan.person, loan.itemName, lentOn, formatDay(due, l10n.localeName));
}

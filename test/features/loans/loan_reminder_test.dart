// Unit tests for the reminder text in both languages, without a due date, before it and after it passed.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shednote/src/core/database/app_database.dart';
import 'package:shednote/src/core/l10n/l10n.dart';
import 'package:shednote/src/features/loans/application/loan_reminder.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('pl');
  });

  final today = DateTime(2026, 5, 10);

  Loan loan({DateTime? dueAt}) => Loan(
    id: 1,
    direction: LoanDirection.lentOut,
    itemId: 1,
    itemName: 'Wyrzynarka',
    person: 'Marek',
    lentAt: DateTime(2026, 5, 10),
    dueAt: dueAt,
    note: '',
    searchText: '',
  );

  test('Polish reminder names the person, item and date', () {
    final text = buildReminderMessage(lookupAppLocalizations(const Locale('pl')), loan(), today: today);
    expect(text, contains('Marek'));
    expect(text, contains('Wyrzynarka'));
    expect(text, contains('10 maja 2026'));
  });

  test('English reminder before the due date says when it is due', () {
    final en = lookupAppLocalizations(const Locale('en'));
    final text = buildReminderMessage(en, loan(dueAt: DateTime(2026, 5, 20)), today: today);
    expect(text, contains('May 10, 2026'));
    expect(text, contains('It is due back by May 20, 2026'));
  });

  test('reminder after the due date says it has passed', () {
    final en = lookupAppLocalizations(const Locale('en'));
    final pl = lookupAppLocalizations(const Locale('pl'));
    final late = loan(dueAt: DateTime(2026, 5, 11));
    final after = DateTime(2026, 5, 12);
    expect(buildReminderMessage(en, late, today: after), contains('It was due back by May 11, 2026'));
    expect(buildReminderMessage(pl, late, today: after), contains('termin zwrotu minął 11 maja 2026'));
    expect(buildReminderMessage(pl, late, today: today), contains('termin zwrotu: 11 maja 2026'));
  });
}

// Unit tests for the reminder text in both languages, with and without a due date.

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
    final text = buildReminderMessage(lookupAppLocalizations(const Locale('pl')), loan());
    expect(text, contains('Marek'));
    expect(text, contains('Wyrzynarka'));
    expect(text, contains('10 maja 2026'));
  });

  test('English reminder includes the due date when set', () {
    final text = buildReminderMessage(
      lookupAppLocalizations(const Locale('en')),
      loan(dueAt: DateTime(2026, 5, 20)),
    );
    expect(text, contains('May 10, 2026'));
    expect(text, contains('May 20, 2026'));
  });
}

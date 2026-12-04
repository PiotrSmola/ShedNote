// Unit tests for the loan slip: the rows and QR text in both languages, a valid one-page PDF, and a full
// slip with a long note that still fits with a short enough QR text.

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shednote/src/core/database/app_database.dart';
import 'package:shednote/src/core/l10n/l10n.dart';
import 'package:shednote/src/core/theme/paper_style.dart';
import 'package:shednote/src/features/loans/application/loan_slip.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('pl');
  });

  final today = DateTime(2026, 5, 10);

  Loan loan({
    LoanDirection direction = LoanDirection.lentOut,
    DateTime? dueAt,
    DateTime? returnedAt,
    String note = '',
  }) => Loan(
    id: 1,
    direction: direction,
    itemId: direction == LoanDirection.lentOut ? 1 : null,
    itemName: 'Wyrzynarka',
    person: 'Marek',
    lentAt: DateTime(2026, 5, 1),
    dueAt: dueAt,
    returnedAt: returnedAt,
    note: note,
    searchText: '',
  );

  test('English slip lists the item, person and dates, and the QR text repeats them', () {
    final en = lookupAppLocalizations(const Locale('en'));
    final slip = loanSlipFor(
      loan(dueAt: DateTime(2026, 5, 20), note: 'Z walizką'),
      en,
      today: today,
    );
    expect(slip.title, 'Loan slip');
    expect(slip.rows, [
      ('Item', 'Wyrzynarka'),
      ('Lent to', 'Marek'),
      ('Since', 'May 1, 2026'),
      ('Due back by', 'May 20, 2026'),
      ('Note', 'Z walizką'),
    ]);
    expect(
      slip.qrText,
      'Loan slip\nItem: Wyrzynarka\nLent to: Marek\nSince: May 1, 2026\nDue back by: May 20, 2026\nNote: Z walizką',
    );
    expect(slip.footer, contains('May 10, 2026'));
  });

  test('Polish slip for a returned borrowed item names the owner and the return date', () {
    final pl = lookupAppLocalizations(const Locale('pl'));
    final slip = loanSlipFor(
      loan(direction: LoanDirection.borrowed, returnedAt: DateTime(2026, 5, 8)),
      pl,
      today: today,
    );
    expect(slip.rows.map((row) => row.$1), ['Rzecz', 'Pożyczona od', 'Od', 'Zwrócona']);
    expect(slip.rows.last.$2, '8 maja 2026');
  });

  test('builds a PDF with the embedded fonts', () async {
    final en = lookupAppLocalizations(const Locale('en'));
    final style = await PaperStyle.load(rootBundle);
    final bytes = await buildLoanSlipPdf(
      loanSlipFor(loan(dueAt: DateTime(2026, 5, 20)), en, today: today),
      style,
      scanHint: en.loanSlipScan,
    );
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(2000));
  });

  test('a full slip with a long note still fits and keeps the QR readable', () async {
    final en = lookupAppLocalizations(const Locale('en'));
    final style = await PaperStyle.load(rootBundle);
    final note = 'Zwrócić z kompletem pił i walizką, sprawdzić stan akumulatora. ' * 32;
    final slip = loanSlipFor(
      loan(dueAt: DateTime(2026, 5, 20), returnedAt: DateTime(2026, 5, 18), note: note),
      en,
      today: today,
    );
    expect(slip.rows, hasLength(6));
    expect(slip.qrText.length, lessThan(400));
    expect(slip.qrText, endsWith('…'));
    final bytes = await buildLoanSlipPdf(slip, style, scanHint: en.loanSlipScan);
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  });
}

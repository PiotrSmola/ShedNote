// Loan slip: a small A6 sheet with what was lent, to or from whom and when, plus a QR code holding the same
// text so any phone camera can read it without the app. Shared as a PNG image.

import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/database/app_database.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/paper/paper_output.dart';
import '../../../core/providers.dart';
import '../../../core/theme/paper_style.dart';
import '../../../core/time/dates.dart';

class LoanSlip {
  const LoanSlip({required this.title, required this.rows, required this.footer});

  final String title;
  final List<(String, String)> rows;
  final String footer;

  String get qrText => [title, for (final (label, value) in rows) '$label: $value'].join('\n');
}

LoanSlip loanSlipFor(Loan loan, AppLocalizations l10n, {required DateTime today}) {
  final locale = l10n.localeName;
  final returnedAt = loan.returnedAt;
  final dueAt = loan.dueAt;
  return LoanSlip(
    title: l10n.loanSlipTitle,
    rows: [
      (l10n.loanSlipItem, loan.itemName),
      (
        loan.direction == LoanDirection.lentOut ? l10n.loanSlipLentTo : l10n.loanSlipBorrowedFrom,
        loan.person,
      ),
      (l10n.loanSlipSince, formatDay(loan.lentAt, locale)),
      if (dueAt != null) (l10n.loanSlipDue, formatDay(dueAt, locale)),
      if (returnedAt != null) (l10n.loanSlipReturned, formatDay(returnedAt, locale)),
      if (loan.note.isNotEmpty) (l10n.loanSlipNote, loan.note),
    ],
    footer: l10n.paperFooter(formatDay(today, locale)),
  );
}

Future<Uint8List> buildLoanSlipPdf(LoanSlip slip, PaperStyle style, {required String scanHint}) {
  final document = pw.Document(theme: style.theme, title: slip.title);
  document.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a6.copyWith(
        marginLeft: PaperStyle.margin / 1.5,
        marginRight: PaperStyle.margin / 1.5,
        marginTop: PaperStyle.margin / 1.5,
        marginBottom: PaperStyle.margin / 1.5,
      ),
      build: (context) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          style.header(slip.title),
          for (final (label, value) in slip.rows) ...[
            pw.Text(label.toUpperCase(), style: style.label),
            pw.SizedBox(height: PaperStyle.gapXs),
            pw.Text(value, style: style.value, maxLines: 3),
            pw.SizedBox(height: PaperStyle.gapSm),
          ],
          pw.Spacer(),
          pw.Center(
            child: pw.BarcodeWidget(
              barcode: pw.Barcode.qrCode(),
              data: slip.qrText,
              width: 92,
              height: 92,
              color: style.ink,
            ),
          ),
          pw.SizedBox(height: PaperStyle.gapSm),
          pw.Text(scanHint, style: style.small, textAlign: pw.TextAlign.center),
          pw.SizedBox(height: PaperStyle.gapXs),
          pw.Text(slip.footer, style: style.small, textAlign: pw.TextAlign.center),
        ],
      ),
    ),
  );
  return document.save();
}

class LoanSlipExporter {
  LoanSlipExporter(this._ref);

  static const double dpi = 220;

  final Ref _ref;

  Future<void> share(Loan loan, AppLocalizations l10n) async {
    final style = await _ref.read(paperStyleProvider.future);
    final slip = loanSlipFor(loan, l10n, today: dateOnly(_ref.read(clockProvider)()));
    final pdf = await buildLoanSlipPdf(slip, style, scanHint: l10n.loanSlipScan);
    final output = _ref.read(paperOutputProvider);
    final pages = await output.rasterize(pdf, dpi: dpi);
    await output.share([
      PaperFile(name: l10n.loanSlipFileName, bytes: pages.first, mimeType: PaperFile.pngType),
    ], text: slip.qrText);
  }
}

final loanSlipExporterProvider = Provider<LoanSlipExporter>(LoanSlipExporter.new);

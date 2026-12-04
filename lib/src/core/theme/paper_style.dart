// Print styles for generated PDF sheets: the app fonts embedded so Polish letters print correctly, colours
// taken from the light palette and the text styles and spacing (in PDF points) shared by every sheet.

import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'app_colors.dart';

class PaperStyle {
  PaperStyle({required this.regular, required this.semiBold, required this.heading});

  static const String _regularAsset = 'assets/fonts/SourceSans3-Regular.ttf';
  static const String _semiBoldAsset = 'assets/fonts/SourceSans3-SemiBold.ttf';
  static const String _headingAsset = 'assets/fonts/BarlowSemiCondensed-SemiBold.ttf';

  static const Color paper = Color(0xFFFFFFFF);

  static const double margin = 36;
  static const double slipMargin = 24;
  static const double gapXs = 3;
  static const double gapSm = 6;
  static const double gapMd = 12;
  static const double gapLg = 18;
  static const double rule = 0.6;
  static const double marker = 15;
  static const double markerBorder = 1.2;
  static const double cellPadding = 4;
  static const double numberColumn = 34;
  static const double maxPhotoHeight = 400;
  static const double qrSize = 112;
  static const double qrQuietZone = 8;
  static const int qrValueChars = 160;
  static const int maxCellLines = 12;
  static const int maxPages = 500;

  final pw.Font regular;
  final pw.Font semiBold;
  final pw.Font heading;

  static Future<PaperStyle> load(AssetBundle bundle) async {
    final regular = await bundle.load(_regularAsset);
    final semiBold = await bundle.load(_semiBoldAsset);
    final heading = await bundle.load(_headingAsset);
    return PaperStyle(
      regular: pw.Font.ttf(regular),
      semiBold: pw.Font.ttf(semiBold),
      heading: pw.Font.ttf(heading),
    );
  }

  static PdfColor _pdf(Color color) => PdfColor.fromInt(color.toARGB32());

  PdfColor get ink => _pdf(AppPalette.light.ink);
  PdfColor get inkMuted => _pdf(AppPalette.light.inkMuted);
  PdfColor get accent => _pdf(AppPalette.light.accent);
  PdfColor get onAccent => _pdf(AppPalette.light.onAccent);
  PdfColor get accentSoft => _pdf(AppPalette.light.accentSoft);
  PdfColor get ruleColor => _pdf(AppPalette.light.rule);
  PdfColor get surface => _pdf(paper);

  pw.ThemeData get theme => pw.ThemeData.withFont(base: regular, bold: semiBold).copyWith(
    defaultTextStyle: pw.TextStyle(font: regular, fontBold: semiBold, fontSize: 10, color: ink),
  );

  pw.TextStyle get title => pw.TextStyle(font: heading, fontSize: 22, color: ink);
  pw.TextStyle get section => pw.TextStyle(font: heading, fontSize: 14, color: ink);
  pw.TextStyle get label => pw.TextStyle(font: semiBold, fontSize: 8, color: inkMuted, letterSpacing: 0.3);
  pw.TextStyle get body => pw.TextStyle(font: regular, fontSize: 10, color: ink);
  pw.TextStyle get value => pw.TextStyle(font: semiBold, fontSize: 12, color: ink);
  pw.TextStyle get small => pw.TextStyle(font: regular, fontSize: 8, color: inkMuted);
  pw.TextStyle get tableHeader => pw.TextStyle(font: semiBold, fontSize: 9, color: ink);
  pw.TextStyle get markerText => pw.TextStyle(font: semiBold, fontSize: 8, color: onAccent);

  pw.Widget header(String text, {String? subtitle}) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text(text, style: title),
      if (subtitle != null) ...[pw.SizedBox(height: gapXs), pw.Text(subtitle, style: small)],
      pw.SizedBox(height: gapSm),
      pw.Divider(color: ruleColor, thickness: rule, height: rule),
      pw.SizedBox(height: gapMd),
    ],
  );

  pw.Widget footer(pw.Context context, String text, String Function(int page, int pages) paged) =>
      pw.Container(
        alignment: pw.Alignment.centerRight,
        margin: const pw.EdgeInsets.only(top: gapMd),
        child: pw.Text(
          context.pagesCount > 1 ? paged(context.pageNumber, context.pagesCount) : text,
          style: small,
        ),
      );

  pw.Widget cell(String text, pw.TextStyle textStyle) => pw.Padding(
    padding: const pw.EdgeInsets.all(cellPadding),
    child: pw.Text(text, style: textStyle, maxLines: maxCellLines),
  );
}

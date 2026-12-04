// Switchboard sheet: an A4 PDF with the board photo and its numbered markers followed by a table of every
// circuit (number, name, area, what it powers). Printed through the system dialog or shared as PDF or PNG.

import 'dart:typed_data';
import 'dart:ui' show Size;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/database/app_database.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/paper/paper_output.dart';
import '../../../core/providers.dart';
import '../../../core/theme/paper_style.dart';
import '../../../core/time/dates.dart';
import '../domain/marker_geometry.dart';
import 'circuits_providers.dart';

class BoardSheetLabels {
  const BoardSheetLabels({
    required this.subtitle,
    required this.number,
    required this.name,
    required this.area,
    required this.feeds,
    required this.empty,
    required this.footer,
    required this.footerPage,
  });

  factory BoardSheetLabels.of(AppLocalizations l10n, DateTime today) {
    final date = formatDay(today, l10n.localeName);
    return BoardSheetLabels(
      subtitle: l10n.boardSheetSubtitle(date),
      number: l10n.boardSheetNumber,
      name: l10n.circuitNameLabel,
      area: l10n.boardSheetArea,
      feeds: l10n.circuitFeedsLabel,
      empty: l10n.boardSheetEmpty,
      footer: l10n.paperFooter(date),
      footerPage: (page, pages) => l10n.paperFooterPage(l10n.paperFooter(date), page, pages),
    );
  }

  final String subtitle;
  final String number;
  final String name;
  final String area;
  final String feeds;
  final String empty;
  final String footer;
  final String Function(int page, int pages) footerPage;
}

Future<Uint8List> buildBoardSheetPdf({
  required Board board,
  required List<Circuit> circuits,
  required Uint8List? photo,
  required PaperStyle style,
  required BoardSheetLabels labels,
}) {
  final document = pw.Document(theme: style.theme, title: board.name);
  final image = photo == null ? null : pw.MemoryImage(photo);
  final format = PdfPageFormat.a4.copyWith(
    marginLeft: PaperStyle.margin,
    marginRight: PaperStyle.margin,
    marginTop: PaperStyle.margin,
    marginBottom: PaperStyle.margin,
  );
  document.addPage(
    pw.MultiPage(
      pageFormat: format,
      maxPages: PaperStyle.maxPages,
      footer: (context) => style.footer(context, labels.footer, labels.footerPage),
      build: (context) => [
        style.header(board.name, subtitle: labels.subtitle),
        if (image != null) ...[
          _photoWithMarkers(board, image, circuits, style, format.availableWidth),
          pw.SizedBox(height: PaperStyle.gapLg),
        ],
        if (circuits.isEmpty)
          pw.Text(labels.empty, style: style.body)
        else
          _circuitTable(circuits, style, labels),
      ],
    ),
  );
  return document.save();
}

pw.Widget _photoWithMarkers(
  Board board,
  pw.MemoryImage image,
  List<Circuit> circuits,
  PaperStyle style,
  double width,
) {
  final storedWidth = board.photoWidth;
  final storedHeight = board.photoHeight;
  final imageSize = storedWidth != null && storedHeight != null
      ? PdfPoint(storedWidth.toDouble(), storedHeight.toDouble())
      : PdfPoint((image.width ?? 1).toDouble(), (image.height ?? 1).toDouble());
  final fitted = fitContain(Size(imageSize.x, imageSize.y), Size(width, PaperStyle.maxPhotoHeight));
  const half = PaperStyle.marker / 2;
  return pw.Center(
    child: pw.SizedBox(
      width: fitted.width,
      height: fitted.height,
      child: pw.Stack(
        overflow: pw.Overflow.visible,
        children: [
          pw.Positioned.fill(child: pw.Image(image, fit: pw.BoxFit.fill)),
          for (final circuit in circuits)
            if (circuit.x != null && circuit.y != null)
              pw.Positioned(
                left: circuit.x! * fitted.width - half,
                top: circuit.y! * fitted.height - half,
                child: pw.Container(
                  width: PaperStyle.marker,
                  height: PaperStyle.marker,
                  alignment: pw.Alignment.center,
                  decoration: pw.BoxDecoration(
                    color: style.accent,
                    shape: pw.BoxShape.circle,
                    border: pw.Border.all(color: style.surface, width: PaperStyle.markerBorder),
                  ),
                  child: pw.Text('${circuit.number}', style: style.markerText),
                ),
              ),
        ],
      ),
    ),
  );
}

pw.Widget _circuitTable(List<Circuit> circuits, PaperStyle style, BoardSheetLabels labels) {
  final cell = style.cell;
  final border = pw.BorderSide(color: style.ruleColor, width: PaperStyle.rule);
  return pw.Table(
    border: pw.TableBorder(horizontalInside: border, bottom: border, top: border),
    columnWidths: const {
      0: pw.FixedColumnWidth(PaperStyle.numberColumn),
      1: pw.FlexColumnWidth(3),
      2: pw.FlexColumnWidth(2.5),
      3: pw.FlexColumnWidth(4),
    },
    children: [
      pw.TableRow(
        repeat: true,
        decoration: pw.BoxDecoration(color: style.accentSoft),
        children: [
          cell(labels.number, style.tableHeader),
          cell(labels.name, style.tableHeader),
          cell(labels.area, style.tableHeader),
          cell(labels.feeds, style.tableHeader),
        ],
      ),
      for (final circuit in circuits)
        pw.TableRow(
          children: [
            cell('${circuit.number}', style.tableHeader),
            cell(circuit.name, style.body),
            cell(circuit.area, style.body),
            cell(circuit.feeds, style.body),
          ],
        ),
    ],
  );
}

class BoardSheetExporter {
  BoardSheetExporter(this._ref);

  static const double pngDpi = 150;

  final Ref _ref;

  Future<(Board, Uint8List)> _build(int boardId, AppLocalizations l10n) async {
    final repository = _ref.read(boardsRepositoryProvider);
    final board = await repository.watchBoard(boardId).first;
    if (board == null) throw StateError('Board $boardId not found');
    final circuits = await repository.watchCircuits(boardId).first;
    final photoPath = board.photoPath;
    Uint8List? photo;
    if (photoPath != null) {
      final file = _ref.read(photoStorageProvider).resolve(photoPath);
      photo = await file.exists() ? await file.readAsBytes() : null;
    }
    final pdf = await buildBoardSheetPdf(
      board: board,
      circuits: circuits,
      photo: photo,
      style: await _ref.read(paperStyleProvider.future),
      labels: BoardSheetLabels.of(l10n, dateOnly(_ref.read(clockProvider)())),
    );
    return (board, pdf);
  }

  Future<void> printSheet(int boardId, AppLocalizations l10n) async {
    final (board, pdf) = await _build(boardId, l10n);
    await _ref.read(paperOutputProvider).printPdf(pdf, jobName: board.name);
  }

  Future<void> sharePdf(int boardId, AppLocalizations l10n) async {
    final (board, pdf) = await _build(boardId, l10n);
    await _ref.read(paperOutputProvider).share([
      PaperFile(name: '${paperFileStem(board.name)}.pdf', bytes: pdf, mimeType: PaperFile.pdfType),
    ]);
  }

  Future<void> sharePng(int boardId, AppLocalizations l10n) async {
    final (board, pdf) = await _build(boardId, l10n);
    final output = _ref.read(paperOutputProvider);
    final pages = await output.rasterize(pdf, dpi: pngDpi);
    final stem = paperFileStem(board.name);
    await output.share([
      for (final (index, page) in pages.indexed)
        PaperFile(
          name: pages.length == 1 ? '$stem.png' : '$stem-${index + 1}.png',
          bytes: page,
          mimeType: PaperFile.pngType,
        ),
    ]);
  }
}

final boardSheetExporterProvider = Provider<BoardSheetExporter>(BoardSheetExporter.new);

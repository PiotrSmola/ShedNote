// Item inventory sheet: an A4 PDF listing every item grouped by its home place, with notes and who has it
// right now. Printed through the system dialog (which can also save the PDF) or shared as a PDF file.

import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/l10n/l10n.dart';
import '../../../core/paper/paper_output.dart';
import '../../../core/providers.dart';
import '../../../core/search/fold_for_search.dart';
import '../../../core/theme/paper_style.dart';
import '../../../core/time/dates.dart';
import '../domain/item_overview.dart';
import 'items_providers.dart';

class InventoryGroup {
  const InventoryGroup(this.place, this.items);

  final String place;
  final List<ItemOverview> items;
}

List<InventoryGroup> groupByPlace(Iterable<ItemOverview> items) {
  final groups = <String, (String, List<ItemOverview>)>{};
  for (final overview in items) {
    final place = overview.item.homePlace.trim();
    groups.putIfAbsent(foldForSearch(place), () => (place, [])).$2.add(overview);
  }
  final result = [
    for (final (place, members) in groups.values)
      InventoryGroup(place, members..sort((a, b) => compareForSorting(a.item.name, b.item.name))),
  ];
  return result..sort((a, b) => compareForSorting(a.place, b.place));
}

class InventoryLabels {
  const InventoryLabels({
    required this.title,
    required this.subtitle,
    required this.item,
    required this.note,
    required this.status,
    required this.lentTo,
    required this.empty,
    required this.footer,
    required this.footerPage,
  });

  factory InventoryLabels.of(AppLocalizations l10n, int count, DateTime today) {
    final date = formatDay(today, l10n.localeName);
    return InventoryLabels(
      title: l10n.inventoryTitle,
      subtitle: l10n.inventorySubtitle(count, date),
      item: l10n.inventoryItem,
      note: l10n.itemNote,
      status: l10n.inventoryStatus,
      lentTo: l10n.itemStatusLentTo,
      empty: l10n.inventoryEmpty,
      footer: l10n.paperFooter(date),
      footerPage: (page, pages) => l10n.paperFooterPage(l10n.paperFooter(date), page, pages),
    );
  }

  final String title;
  final String subtitle;
  final String item;
  final String note;
  final String status;
  final String Function(String person) lentTo;
  final String empty;
  final String footer;
  final String Function(int page, int pages) footerPage;
}

Future<Uint8List> buildInventoryPdf(List<ItemOverview> items, PaperStyle style, InventoryLabels labels) {
  final document = pw.Document(theme: style.theme, title: labels.title);
  final border = pw.BorderSide(color: style.ruleColor, width: PaperStyle.rule);
  final cell = style.cell;
  document.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4.copyWith(
        marginLeft: PaperStyle.margin,
        marginRight: PaperStyle.margin,
        marginTop: PaperStyle.margin,
        marginBottom: PaperStyle.margin,
      ),
      maxPages: PaperStyle.maxPages,
      footer: (context) => style.footer(context, labels.footer, labels.footerPage),
      build: (context) => [
        style.header(labels.title, subtitle: labels.subtitle),
        if (items.isEmpty) pw.Text(labels.empty, style: style.body),
        for (final group in groupByPlace(items)) ...[
          pw.Header(
            level: 1,
            decoration: const pw.BoxDecoration(),
            margin: const pw.EdgeInsets.only(top: PaperStyle.gapMd, bottom: PaperStyle.gapSm),
            child: pw.Text(group.place, style: style.section),
          ),
          pw.Table(
            border: pw.TableBorder(horizontalInside: border, bottom: border, top: border),
            columnWidths: const {
              0: pw.FlexColumnWidth(3),
              1: pw.FlexColumnWidth(4),
              2: pw.FlexColumnWidth(2.5),
            },
            children: [
              pw.TableRow(
                repeat: true,
                decoration: pw.BoxDecoration(color: style.accentSoft),
                children: [
                  cell(labels.item, style.tableHeader),
                  cell(labels.note, style.tableHeader),
                  cell(labels.status, style.tableHeader),
                ],
              ),
              for (final overview in group.items)
                pw.TableRow(
                  children: [
                    cell(overview.item.name, style.tableHeader),
                    cell(overview.item.note, style.body),
                    cell(switch (overview.activeLoan) {
                      final loan? => labels.lentTo(loan.person),
                      null => '',
                    }, style.body),
                  ],
                ),
            ],
          ),
        ],
      ],
    ),
  );
  return document.save();
}

class InventoryExporter {
  InventoryExporter(this._ref);

  final Ref _ref;

  Future<Uint8List> _build(AppLocalizations l10n) async {
    final items = await _ref.read(itemsRepositoryProvider).watchAll().first;
    return buildInventoryPdf(
      items,
      await _ref.read(paperStyleProvider.future),
      InventoryLabels.of(l10n, items.length, dateOnly(_ref.read(clockProvider)())),
    );
  }

  Future<void> printSheet(AppLocalizations l10n) async {
    final pdf = await _build(l10n);
    await _ref.read(paperOutputProvider).printPdf(pdf, jobName: l10n.inventoryTitle);
  }

  Future<void> sharePdf(AppLocalizations l10n) async {
    final pdf = await _build(l10n);
    await _ref.read(paperOutputProvider).share([
      PaperFile(name: '${paperFileStem(l10n.inventoryTitle)}.pdf', bytes: pdf, mimeType: PaperFile.pdfType),
    ]);
  }
}

final inventoryExporterProvider = Provider<InventoryExporter>(InventoryExporter.new);

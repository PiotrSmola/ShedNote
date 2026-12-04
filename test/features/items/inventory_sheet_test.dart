// Unit tests for the inventory sheet: grouping by place regardless of case and diacritics, sorted, and a
// valid PDF.

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shednote/src/core/database/app_database.dart';
import 'package:shednote/src/core/l10n/l10n.dart';
import 'package:shednote/src/core/theme/paper_style.dart';
import 'package:shednote/src/features/items/application/inventory_sheet.dart';
import 'package:shednote/src/features/items/domain/item_overview.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  ItemOverview item(int id, String name, String place, {String? holder, String note = ''}) => ItemOverview(
    item: Item(
      id: id,
      name: name,
      homePlace: place,
      note: note,
      searchText: '',
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    ),
    activeLoan: holder == null
        ? null
        : Loan(
            id: id,
            direction: LoanDirection.lentOut,
            itemId: id,
            itemName: name,
            person: holder,
            lentAt: DateTime(2026),
            note: '',
            searchText: '',
          ),
  );

  test('groups items by place, ignoring case and Polish letters, sorted by place then name', () {
    final groups = groupByPlace([
      item(1, 'Wyrzynarka', 'Garaż'),
      item(2, 'Łopata', 'Szopa'),
      item(3, 'Młotek', 'garaz '),
      item(4, 'Grabie', 'Szopa'),
    ]);
    expect(groups.map((g) => g.place), ['Garaż', 'Szopa']);
    expect(groups.first.items.map((o) => o.item.name), ['Młotek', 'Wyrzynarka']);
    expect(groups.last.items.map((o) => o.item.name), ['Grabie', 'Łopata']);
  });

  test('builds a PDF in both languages, also when empty', () async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('pl');
    final style = await PaperStyle.load(rootBundle);
    for (final locale in const [Locale('en'), Locale('pl')]) {
      final l10n = lookupAppLocalizations(locale);
      final items = [item(1, 'Wyrzynarka', 'Garaż', holder: 'Marek'), item(2, 'Łopata', 'Szopa')];
      final bytes = await buildInventoryPdf(items, style, InventoryLabels.of(l10n, 2, DateTime(2026, 12, 4)));
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      final empty = await buildInventoryPdf(
        const [],
        style,
        InventoryLabels.of(l10n, 0, DateTime(2026, 12, 4)),
      );
      expect(String.fromCharCodes(empty.take(5)), '%PDF-');
    }
    expect(
      InventoryLabels.of(lookupAppLocalizations(const Locale('pl')), 3, DateTime(2026, 12, 4)).subtitle,
      '3 rzeczy · 4 grudnia 2026',
    );
  });

  test('a huge place and a many-line note still produce a PDF', () async {
    final l10n = lookupAppLocalizations(const Locale('en'));
    final style = await PaperStyle.load(rootBundle);
    final items = [
      item(0, 'Notes', 'Garage', note: List.filled(80, 'line').join('\n')),
      for (var i = 1; i <= 900; i++) item(i, 'Thing $i', 'Garage'),
    ];
    final bytes = await buildInventoryPdf(
      items,
      style,
      InventoryLabels.of(l10n, items.length, DateTime(2026, 12, 4)),
    );
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  });
}

// Unit tests for the place filter rules: distinct sorted places, matching ignoring case and diacritics,
// and falling back to all places when the chosen one no longer exists.

import 'package:flutter_test/flutter_test.dart';
import 'package:shednote/src/core/database/app_database.dart';
import 'package:shednote/src/features/items/domain/item_overview.dart';
import 'package:shednote/src/features/items/domain/place_filter.dart';

ItemOverview _item(int id, String place) {
  final now = DateTime(2026, 5, 10);
  return ItemOverview(
    item: Item(
      id: id,
      name: 'Item $id',
      homePlace: place,
      note: '',
      searchText: '',
      createdAt: now,
      updatedAt: now,
    ),
  );
}

void main() {
  final items = [_item(1, 'Garaż'), _item(2, 'Piwnica'), _item(3, 'garaz '), _item(4, 'Altana')];

  test('places are distinct ignoring case and diacritics, sorted, first spelling wins', () {
    expect(placesOf(items), ['Altana', 'Garaż', 'Piwnica']);
  });

  test('filtering by a place keeps every spelling of it', () {
    expect(filterByPlace(items, 'Garaż').map((o) => o.item.id), [1, 3]);
    expect(filterByPlace(items, null), items);
  });

  test('a chosen place that no longer exists falls back to all places', () {
    final places = placesOf(items);
    expect(effectivePlace('GARAZ', places), 'Garaż');
    expect(effectivePlace('Strych', places), isNull);
    expect(effectivePlace(null, places), isNull);
  });
}

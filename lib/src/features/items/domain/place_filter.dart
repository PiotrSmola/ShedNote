// Pure rules for filtering the items list by home place: the distinct places to offer as chips and the items
// that match a chosen place. Places that differ only in case or diacritics count as the same place.

import '../../../core/search/fold_for_search.dart';
import 'item_overview.dart';

List<String> placesOf(Iterable<ItemOverview> items) {
  final byKey = <String, String>{};
  for (final overview in items) {
    final place = overview.item.homePlace.trim();
    byKey.putIfAbsent(foldForSearch(place), () => place);
  }
  return byKey.values.toList()..sort(compareForSorting);
}

String? effectivePlace(String? selected, List<String> places) {
  if (selected == null) return null;
  final key = foldForSearch(selected);
  for (final place in places) {
    if (foldForSearch(place) == key) return place;
  }
  return null;
}

List<ItemOverview> filterByPlace(List<ItemOverview> items, String? place) {
  if (place == null) return items;
  final key = foldForSearch(place);
  return [
    for (final overview in items)
      if (foldForSearch(overview.item.homePlace.trim()) == key) overview,
  ];
}

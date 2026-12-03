// Unit tests for search normalisation and LIKE pattern escaping.

import 'package:flutter_test/flutter_test.dart';
import 'package:shednote/src/core/search/fold_for_search.dart';

void main() {
  group('foldForSearch', () {
    test('lowercases and folds Polish letters including ł', () {
      expect(foldForSearch('Garaż'), 'garaz');
      expect(foldForSearch('ŁOPATA'), 'lopata');
      expect(foldForSearch('Żarówka źródło ćma ęą ńó ś'), 'zarowka zrodlo cma ea no s');
    });

    test('collapses whitespace and trims', () {
      expect(foldForSearch('  druga   szuflada \n'), 'druga szuflada');
    });

    test('folds common Latin diacritics', () {
      expect(foldForSearch('Straße Müller café'), 'strasse muller cafe');
    });
  });

  test('buildSearchText joins non-empty folded parts', () {
    expect(buildSearchText(['Wyrzynarka', null, '', 'Garaż · półka']), 'wyrzynarka garaz · polka');
  });

  test('containsPattern escapes LIKE wildcards', () {
    expect(containsPattern('Łopata'), '%lopata%');
    expect(containsPattern('50%_off'), r'%50\%\_off%');
  });

  test('compareForSorting ignores case and diacritics', () {
    final names = ['żarówka', 'Łopata', 'Młotek', 'drabina', 'Zszywacz'];
    names.sort(compareForSorting);
    expect(names, ['drabina', 'Łopata', 'Młotek', 'żarówka', 'Zszywacz']);
  });
}

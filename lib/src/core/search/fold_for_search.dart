// Text normalisation for search: lowercases, folds Polish and common Latin diacritics (including ł → l),
// collapses whitespace and builds the LIKE pattern used against the `search_text` columns.

const Map<String, String> _folds = {
  'ą': 'a',
  'á': 'a',
  'à': 'a',
  'â': 'a',
  'ä': 'a',
  'ã': 'a',
  'å': 'a',
  'ć': 'c',
  'č': 'c',
  'ç': 'c',
  'ď': 'd',
  'ę': 'e',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'ě': 'e',
  'í': 'i',
  'ì': 'i',
  'î': 'i',
  'ï': 'i',
  'ł': 'l',
  'ľ': 'l',
  'ń': 'n',
  'ñ': 'n',
  'ň': 'n',
  'ó': 'o',
  'ò': 'o',
  'ô': 'o',
  'ö': 'o',
  'õ': 'o',
  'ø': 'o',
  'ř': 'r',
  'ś': 's',
  'š': 's',
  'ß': 'ss',
  'ť': 't',
  'ú': 'u',
  'ù': 'u',
  'û': 'u',
  'ü': 'u',
  'ů': 'u',
  'ý': 'y',
  'ÿ': 'y',
  'ź': 'z',
  'ż': 'z',
  'ž': 'z',
};

final RegExp _whitespace = RegExp(r'\s+');

String foldForSearch(String input) {
  final lower = input.toLowerCase();
  final buffer = StringBuffer();
  for (final rune in lower.runes) {
    final char = String.fromCharCode(rune);
    buffer.write(_folds[char] ?? char);
  }
  return buffer.toString().replaceAll(_whitespace, ' ').trim();
}

String buildSearchText(Iterable<String?> parts) {
  return parts.whereType<String>().map(foldForSearch).where((part) => part.isNotEmpty).join(' ');
}

const String likeEscapeChar = r'\';

String containsPattern(String query) {
  final folded = foldForSearch(query)
      .replaceAll(likeEscapeChar, '$likeEscapeChar$likeEscapeChar')
      .replaceAll('%', '$likeEscapeChar%')
      .replaceAll('_', '${likeEscapeChar}_');
  return '%$folded%';
}

int compareForSorting(String a, String b) {
  final byFolded = foldForSearch(a).compareTo(foldForSearch(b));
  return byFolded != 0 ? byFolded : a.compareTo(b);
}

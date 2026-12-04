// Unit tests for paper infrastructure: ASCII file names from entry names and the embedded print fonts.

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:shednote/src/core/paper/paper_output.dart';
import 'package:shednote/src/core/theme/paper_style.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('file stems are lowercase ASCII without Polish letters or punctuation', () {
    expect(paperFileStem('Dom – parter'), 'dom-parter');
    expect(paperFileStem('Spis rzeczy'), 'spis-rzeczy');
    expect(paperFileStem('Łazienka / piętro 2'), 'lazienka-pietro-2');
    expect(paperFileStem('  ***  '), 'shednote');
    expect(paperFileStem('a' * 60).length, 40);
  });

  test('print fonts load from the app assets and cover Polish letters', () async {
    final style = await PaperStyle.load(rootBundle);
    for (final font in [style.regular, style.semiBold, style.heading]) {
      final glyphs = TtfParser((font as pw.TtfFont).data).charToGlyphIndexMap;
      for (final char in 'ąćęłńóśźżĄĆĘŁŃÓŚŹŻ'.runes) {
        expect(glyphs[char], isNotNull, reason: String.fromCharCode(char));
      }
    }
  });
}

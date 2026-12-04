// Unit tests for the switchboard sheet: a valid PDF with and without a photo, and many circuits flowing onto
// further pages.

import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shednote/src/core/database/app_database.dart';
import 'package:shednote/src/core/l10n/l10n.dart';
import 'package:shednote/src/core/theme/paper_style.dart';
import 'package:shednote/src/features/circuits/application/board_sheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late PaperStyle style;
  late BoardSheetLabels labels;

  setUpAll(() async {
    await initializeDateFormatting('pl');
    style = await PaperStyle.load(rootBundle);
    labels = BoardSheetLabels.of(lookupAppLocalizations(const Locale('pl')), DateTime(2026, 12, 4));
  });

  Board board({int? width, int? height, String? photo}) => Board(
    id: 1,
    name: 'Dom – parter',
    photoPath: photo,
    photoWidth: width,
    photoHeight: height,
    searchText: '',
    createdAt: DateTime(2026),
  );

  Circuit circuit(int number, {double? x, double? y, String feeds = 'Lodówka, czajnik'}) => Circuit(
    id: number,
    boardId: 1,
    number: number,
    name: 'Gniazdka $number',
    area: 'Kuchnia',
    feeds: feeds,
    x: x,
    y: y,
    searchText: '',
  );

  Future<Uint8List> photoBytes() async {
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawRect(const Rect.fromLTWH(0, 0, 40, 30), Paint()..color = const Color(0xFF808080));
    final image = await recorder.endRecording().toImage(40, 30);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  }

  test('labels come from the chosen language', () {
    expect((labels.number, labels.area), ('Nr', 'Obszar'));
    expect(labels.subtitle, 'Rozdzielnica · 4 grudnia 2026');
  });

  test('builds a sheet with the photo and markers', () async {
    final bytes = await buildBoardSheetPdf(
      board: board(width: 40, height: 30, photo: 'boards/1.png'),
      circuits: [circuit(1, x: 0.2, y: 0.3), circuit(2)],
      photo: await photoBytes(),
      style: style,
      labels: labels,
    );
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  });

  test('builds a sheet without a photo or circuits', () async {
    final bytes = await buildBoardSheetPdf(
      board: board(),
      circuits: const [],
      photo: null,
      style: style,
      labels: labels,
    );
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  });

  test('a long circuit table continues on further pages', () async {
    final bytes = await buildBoardSheetPdf(
      board: board(),
      circuits: [for (var i = 1; i <= 120; i++) circuit(i)],
      photo: null,
      style: style,
      labels: labels,
    );
    expect(bytes.length, greaterThan(10000));
  });

  test('a very long feeds text is cut instead of breaking the sheet', () async {
    final bytes = await buildBoardSheetPdf(
      board: board(),
      circuits: [
        circuit(1, feeds: 'Gniazdko, lampa, ' * 120),
        circuit(2),
      ],
      photo: null,
      style: style,
      labels: labels,
    );
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  });
}

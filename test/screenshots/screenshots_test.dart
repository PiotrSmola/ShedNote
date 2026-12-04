// Click-through of the main scenarios that saves phone-sized screenshots (PL/EN, large text) to
// build/screenshots for visual review. Runs only with SCREENSHOTS=1 so the regular suite stays fast.

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shednote/src/core/photos/photo_storage.dart';
import 'package:shednote/src/features/circuits/data/boards_repository.dart';
import 'package:shednote/src/features/circuits/domain/circuit_drafts.dart';
import 'package:shednote/src/features/items/data/items_repository.dart';
import 'package:shednote/src/features/loans/data/loans_repository.dart';
import 'package:shednote/src/features/loans/domain/loan_draft.dart';
import 'package:shednote/src/features/upkeep/data/upkeep_repository.dart';
import 'package:shednote/src/features/upkeep/domain/upkeep_draft.dart';
import 'package:shednote/src/features/upkeep/domain/upkeep_kind.dart';

import '../helpers/test_app.dart';

final bool _enabled = Platform.environment['SCREENSHOTS'] == '1';
final GlobalKey _boundary = GlobalKey();

Future<void> _loadFonts() async {
  final manifest = json.decode(await rootBundle.loadString('FontManifest.json')) as List<dynamic>;
  for (final entry in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(entry['family'] as String);
    for (final font in (entry['fonts'] as List<dynamic>).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
}

Future<void> _shot(WidgetTester tester, String name) async {
  await tester.pumpAndSettle();
  await tester.runAsync(() async {
    final boundary = _boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1.5);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('build/screenshots/$name.png')..createSync(recursive: true);
    file.writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<String> _drawBoardPhoto(WidgetTester tester, TestHarness harness) async {
  const size = Size(1600, 1000);
  final path = await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFB9BBB6));
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(80, 120, 1440, 760), const Radius.circular(24)),
      Paint()..color = const Color(0xFFE4E4DF),
    );
    for (var row = 0; row < 2; row++) {
      final top = 220.0 + row * 340;
      canvas.drawRect(Rect.fromLTWH(120, top - 20, 1360, 260), Paint()..color = const Color(0xFF9A9C96));
      for (var i = 0; i < 12; i++) {
        final left = 140.0 + i * 112;
        canvas.drawRect(Rect.fromLTWH(left, top, 96, 220), Paint()..color = const Color(0xFFF7F7F3));
        canvas.drawRect(
          Rect.fromLTWH(left + 30, top + 70, 36, 70),
          Paint()..color = i.isEven ? const Color(0xFF2F3A44) : const Color(0xFF3F6C8C),
        );
      }
    }
    final image = await recorder.endRecording().toImage(size.width.toInt(), size.height.toInt());
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final source = File('${harness.storage.rootDirectory.path}/board_source.png')
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
    return PhotoStorage(harness.storage).importPhoto(source.path);
  });
  return path!;
}

Future<void> _seedBoards(WidgetTester tester, TestHarness harness, bool polish) async {
  final boards = BoardsRepository(harness.database, clock: () => harness.now);
  final photo = await _drawBoardPhoto(tester, harness);
  final house = await boards.insertBoard(
    name: polish ? 'Dom – parter' : 'House – ground floor',
    photoPath: photo,
    photoSize: const Size(1600, 1000),
  );
  await boards.insertBoard(name: polish ? 'Garaż' : 'Garage');
  final circuits = polish
      ? [
          ('Oświetlenie salonu', 'Lampy, kinkiety'),
          ('Gniazdka w kuchni', 'Lodówka, czajnik'),
          ('Ogród', 'Pompa, oświetlenie ścieżki'),
          ('Łazienka', 'Pralka, suszarka'),
        ]
      : [
          ('Living room lights', 'Ceiling lamps, wall lights'),
          ('Kitchen sockets', 'Fridge, kettle'),
          ('Garden', 'Pump, path lights'),
          ('Bathroom', 'Washing machine, dryer'),
        ];
  const positions = [Offset(0.12, 0.33), Offset(0.26, 0.33), Offset(0.40, 0.67), null];
  for (var i = 0; i < circuits.length; i++) {
    await boards.insertCircuit(
      house,
      CircuitDraft(number: i + 1, name: circuits[i].$1, feeds: circuits[i].$2, position: positions[i]),
    );
  }
  await tester.runAsync(() async {
    final file = PhotoStorage(harness.storage).resolve(photo);
    final element = tester.element(find.byType(Navigator).first);
    await precacheImage(FileImage(file), element);
  });
}

Future<TestHarness> _seeded(String language) async {
  final harness = await TestHarness.create(
    preferences: {'language': language, 'lastBackupAt': DateTime.utc(2026, 5, 2).toIso8601String()},
  );
  final items = ItemsRepository(harness.database, clock: () => harness.now);
  final loans = LoansRepository(harness.database);
  final polish = language == 'polish';
  final jigsaw = await items.insert(
    name: polish ? 'Wyrzynarka' : 'Jigsaw',
    homePlace: polish ? 'Garaż · regał' : 'Garage · shelf',
    note: polish ? 'Brzeszczoty w pudełku obok.' : 'Blades in the box next to it.',
  );
  await items.insert(
    name: polish ? 'Wiertła do drewna' : 'Wood drill bits',
    homePlace: polish ? 'Garaż · szuflada 2' : 'Garage · drawer 2',
    note: '',
  );
  await items.insert(
    name: polish ? 'Nasiona marchwi' : 'Carrot seeds',
    homePlace: polish ? 'Szopa · zielona puszka' : 'Shed · green tin',
    note: '',
  );
  await items.insert(name: polish ? 'Łopata' : 'Spade', homePlace: polish ? 'Szopa' : 'Shed', note: '');
  await loans.create(
    LoanDraft.lentOut(
      itemId: jigsaw,
      person: polish ? 'Marek' : 'Mark',
      lentAt: DateTime(2026, 4, 28),
      dueAt: DateTime(2026, 5, 5),
    ),
  );
  await loans.create(
    LoanDraft.borrowed(
      itemName: polish ? 'Drabina' : 'Ladder',
      owner: polish ? 'Sąsiad' : 'Neighbour',
      lentAt: DateTime(2026, 5, 2),
    ),
  );
  final upkeep = UpkeepRepository(harness.database, clock: () => harness.now);
  await upkeep.insert(
    UpkeepDraft(
      name: polish ? 'Przegląd techniczny' : 'Car inspection',
      kind: UpkeepKind.carInspection,
      subject: 'Skoda Fabia',
      intervalMonths: 12,
      nextDueAt: DateTime(2026, 5, 14),
      lastDoneAt: DateTime(2025, 5, 14),
    ),
  );
  await upkeep.insert(
    UpkeepDraft(
      name: polish ? 'Serwis kotła gazowego' : 'Gas boiler service',
      kind: UpkeepKind.boilerService,
      subject: polish ? 'Kotłownia' : 'Boiler room',
      intervalMonths: 12,
      nextDueAt: DateTime(2026, 9, 20),
      lastDoneAt: DateTime(2025, 9, 20),
      note: polish ? 'Serwisant: pan Andrzej, 600 100 200' : 'Technician: Andrew, 600 100 200',
    ),
  );
  await upkeep.insert(
    UpkeepDraft(
      name: polish ? 'Przegląd kominiarski' : 'Chimney sweep inspection',
      kind: UpkeepKind.chimneySweep,
      subject: polish ? 'Dom' : 'House',
      intervalMonths: 12,
      nextDueAt: DateTime(2026, 5, 2),
    ),
  );
  return harness;
}

Future<void> _pumpPhone(
  WidgetTester tester,
  TestHarness harness, {
  double textScale = 1,
  Size physicalSize = const Size(1080, 2340),
  List<ui.DisplayFeature> features = const [],
}) async {
  tester.view.physicalSize = physicalSize;
  tester.view.displayFeatures = features;
  tester.view.devicePixelRatio = 2.75;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  debugDisableShadows = false;
  addTearDown(() => debugDisableShadows = true);
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    RepaintBoundary(
      key: _boundary,
      child: KeyedSubtree(key: UniqueKey(), child: harness.app()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    if (_enabled) await _loadFonts();
  });

  setUp(() {
    PackageInfo.setMockInitialValues(
      appName: 'ShedNote',
      packageName: 'com.piotrsmola.shednote',
      version: '0.1.0',
      buildNumber: '1',
      buildSignature: '',
    );
  });

  for (final language in ['english', 'polish']) {
    final code = language == 'polish' ? 'pl' : 'en';
    final polish = language == 'polish';

    testWidgets('$language walkthrough', skip: !_enabled, (tester) async {
      final empty = await TestHarness.create(preferences: {'language': language});
      await _pumpPhone(tester, empty);
      await _shot(tester, '${code}_00_start_empty');
      await openTab(tester, polish ? 'Rzeczy' : 'Items');
      await _shot(tester, '${code}_01_items_empty');

      final harness = await _seeded(language);
      await _pumpPhone(tester, harness);
      await _shot(tester, '${code}_00_start');
      await openTab(tester, polish ? 'Rzeczy' : 'Items');
      await _shot(tester, '${code}_02_items');

      await tester.tap(find.text(polish ? 'Wyrzynarka' : 'Jigsaw'));
      await _shot(tester, '${code}_03_item_lent');
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      await tester.tap(find.text(polish ? 'Łopata' : 'Spade'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, polish ? 'Pożycz' : 'Lend'));
      await _shot(tester, '${code}_04_lend_form');
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      await openTab(tester, polish ? 'Pożyczki' : 'Loans');
      await _shot(tester, '${code}_05_loans_lent_out');
      await tester.tap(find.text(polish ? 'U mnie' : 'Borrowed'));
      await _shot(tester, '${code}_06_loans_borrowed');

      await tester.tap(find.byTooltip(polish ? 'Szukaj' : 'Search'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), polish ? 'marek' : 'mark');
      await _shot(tester, '${code}_07_search_person');
      await tester.enterText(find.byType(TextField), polish ? 'lopata' : 'spade');
      await _shot(tester, '${code}_08_search_no_diacritics');
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip(polish ? 'Ustawienia' : 'Settings'));
      await _shot(tester, '${code}_09_settings');
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      await openTab(tester, polish ? 'Przeglądy' : 'Upkeep');
      await _shot(tester, '${code}_16_upkeep');
      await tester.tap(find.text(polish ? 'Serwis kotła gazowego' : 'Gas boiler service'));
      await _shot(tester, '${code}_17_upkeep_detail');
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FloatingActionButton));
      await _shot(tester, '${code}_18_upkeep_templates');
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();

      await _seedBoards(tester, harness, polish);
      await openTab(tester, polish ? 'Obwody' : 'Circuits');
      await _shot(tester, '${code}_12_boards');
      await tester.tap(find.text(polish ? 'Dom – parter' : 'House – ground floor'));
      await _shot(tester, '${code}_13_board');
      await tester.tap(find.text(polish ? 'Gniazdka w kuchni' : 'Kitchen sockets'));
      await tester.pump(const Duration(milliseconds: 300));
      await _shot(tester, '${code}_14_board_selected');
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(polish ? 'Szukaj' : 'Search'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), polish ? 'pompa' : 'pump');
      await _shot(tester, '${code}_15_search_circuit');
    });
  }

  testWidgets('large text', skip: !_enabled, (tester) async {
    final harness = await _seeded('polish');
    await _pumpPhone(tester, harness, textScale: 2);
    await _shot(tester, 'pl_10_start_text_200');
    await openTab(tester, 'Rzeczy');
    await _shot(tester, 'pl_10_items_text_200');
    await tester.tap(find.text('Wyrzynarka'));
    await _shot(tester, 'pl_11_item_text_200');
  });

  testWidgets('festive theme', skip: !_enabled, (tester) async {
    final harness = await _seeded('polish');
    await harness.preferences.setBool('festive', true);
    await _pumpPhone(tester, harness);
    await _shot(tester, 'pl_40_start_festive');
  });

  testWidgets('festive dark theme', skip: !_enabled, (tester) async {
    final harness = await _seeded('polish');
    await harness.preferences.setBool('festive', true);
    await harness.preferences.setString('theme', 'dark');
    await _pumpPhone(tester, harness);
    await _shot(tester, 'pl_41_start_festive_dark');
  });

  testWidgets('dark theme', skip: !_enabled, (tester) async {
    final harness = await _seeded('polish');
    await harness.preferences.setString('theme', 'dark');
    await _pumpPhone(tester, harness);
    await _shot(tester, 'pl_20_start_dark');
    await openTab(tester, 'Rzeczy');
    await _shot(tester, 'pl_21_items_dark');
    await tester.tap(find.text('Wyrzynarka'));
    await _shot(tester, 'pl_22_item_dark');
  });

  testWidgets('tablet landscape', skip: !_enabled, (tester) async {
    final harness = await _seeded('english');
    await _pumpPhone(tester, harness, physicalSize: const Size(2560, 1600));
    await _shot(tester, 'en_30_start_tablet');
    await _seedBoards(tester, harness, false);
    await openTab(tester, 'Circuits');
    await tester.tap(find.text('House – ground floor'));
    await _shot(tester, 'en_31_board_tablet');
  });

  testWidgets('tablet list and details', skip: !_enabled, (tester) async {
    final harness = await _seeded('english');
    await _pumpPhone(tester, harness, physicalSize: const Size(2560, 1600));
    await openTab(tester, 'Items');
    await tester.tap(find.text('Jigsaw'));
    await _shot(tester, 'en_32_items_tablet');
  });

  testWidgets('unfolded foldable with a hinge', skip: !_enabled, (tester) async {
    final harness = await _seeded('polish');
    const size = Size(2208, 1840);
    const ratio = 2.75;
    await _pumpPhone(
      tester,
      harness,
      physicalSize: size,
      features: [
        ui.DisplayFeature(
          bounds: Rect.fromLTWH(size.width / ratio / 2, 0, 0, size.height / ratio),
          type: ui.DisplayFeatureType.fold,
          state: ui.DisplayFeatureState.postureHalfOpened,
        ),
      ],
    );
    await openTab(tester, 'Rzeczy');
    await tester.tap(find.text('Wyrzynarka'));
    await _shot(tester, 'pl_51_items_fold');
  });

  testWidgets('phone in landscape', skip: !_enabled, (tester) async {
    final harness = await _seeded('polish');
    await _pumpPhone(tester, harness, physicalSize: const Size(2340, 1080));
    await _shot(tester, 'pl_50_start_landscape');
    await openTab(tester, 'Rzeczy');
    await tester.tap(find.text('Dodaj rzecz'));
    await _shot(tester, 'pl_52_item_form_landscape');
  });
}

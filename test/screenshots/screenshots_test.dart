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
import 'package:shednote/src/features/items/data/items_repository.dart';
import 'package:shednote/src/features/loans/data/loans_repository.dart';
import 'package:shednote/src/features/loans/domain/loan_draft.dart';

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

Future<TestHarness> _seeded(String language) async {
  final harness = await TestHarness.create(preferences: {'language': language});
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
  return harness;
}

Future<void> _pumpPhone(WidgetTester tester, TestHarness harness, {double textScale = 1}) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 2.75;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  debugDisableShadows = false;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(RepaintBoundary(key: _boundary, child: harness.app()));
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
      await _shot(tester, '${code}_01_items_empty');

      final harness = await _seeded(language);
      await _pumpPhone(tester, harness);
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

      await tester.tap(find.text(polish ? 'Pożyczki' : 'Loans').last);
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
      debugDisableShadows = true;
    });
  }

  testWidgets('large text', skip: !_enabled, (tester) async {
    final harness = await _seeded('polish');
    await _pumpPhone(tester, harness, textScale: 2);
    await _shot(tester, 'pl_10_items_text_200');
    await tester.tap(find.text('Wyrzynarka'));
    await _shot(tester, 'pl_11_item_text_200');
    debugDisableShadows = true;
  });
}

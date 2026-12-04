// Widget tests for the photo field: a picked photo goes through the crop screen, cancelling keeps the form,
// the current photo can be cropped again, and picker failures show a message.

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shednote/src/core/photos/photo_change.dart';
import 'package:shednote/src/core/widgets/photo_field.dart';

import '../helpers/test_app.dart';

void main() {
  late TestHarness harness;
  late List<PhotoChange> changes;

  Widget field({String? storedPath, PhotoChange change = const KeepPhoto()}) => harness.screen(
    Scaffold(
      body: PhotoField(
        storedPath: storedPath,
        change: change,
        onChanged: changes.add,
        placeholderIcon: Icons.inventory_2_outlined,
      ),
    ),
  );

  setUp(() async {
    harness = await TestHarness.create();
    changes = [];
  });

  testWidgets('a photo from the gallery is cropped before it replaces the current one', (tester) async {
    harness.picker.nextPath = '/picked/photo.jpg';
    harness.cropper.result = (source) => '/cache/cropped.jpg';
    await tester.pumpWidget(field());

    await tester.tap(find.text('Choose from gallery'));
    await tester.pumpAndSettle();

    expect(harness.cropper.requests, ['/picked/photo.jpg']);
    expect(
      changes.single,
      isA<ReplacePhoto>().having((c) => c.sourcePath, 'sourcePath', '/cache/cropped.jpg'),
    );
  });

  testWidgets('cancelling the crop screen keeps the form unchanged', (tester) async {
    harness.picker.nextPath = '/picked/photo.jpg';
    harness.cropper.result = (source) => null;
    await tester.pumpWidget(field());

    await tester.tap(find.text('Take photo'));
    await tester.pumpAndSettle();

    expect(harness.cropper.requests, hasLength(1));
    expect(changes, isEmpty);
  });

  testWidgets('cancelling the picker does not open the crop screen', (tester) async {
    await tester.pumpWidget(field());

    await tester.tap(find.text('Choose from gallery'));
    await tester.pumpAndSettle();

    expect(harness.cropper.requests, isEmpty);
    expect(changes, isEmpty);
  });

  testWidgets('the stored photo can be cropped again', (tester) async {
    await tester.pumpWidget(field(storedPath: 'photos/a.jpg'));

    await tester.tap(find.text('Crop or rotate'));
    await tester.pumpAndSettle();

    expect(harness.cropper.requests.single, endsWith('photos/a.jpg'));
    expect(harness.cropper.requests.single, isNot('photos/a.jpg'));
    expect(changes.single, isA<ReplacePhoto>());
  });

  testWidgets('a picker failure shows a message', (tester) async {
    harness.picker.error = PlatformException(code: 'denied');
    await tester.pumpWidget(field());

    await tester.tap(find.text('Take photo'));
    await tester.pumpAndSettle();

    expect(find.text('Could not open the camera or gallery.'), findsOneWidget);
    expect(changes, isEmpty);
  });
}

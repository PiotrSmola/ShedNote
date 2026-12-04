// Hands generated sheets to the system: the Android print dialog (which can also save a PDF), the share sheet
// for PDF and PNG files, and rendering PDF pages to PNG images. Tests replace it with a fake. File names are
// derived from entry names as plain ASCII.

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../search/fold_for_search.dart';
import '../theme/paper_style.dart';

const int _maxStemLength = 40;

String paperFileStem(String name, {String fallback = 'shednote'}) {
  final stem = foldForSearch(name).replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');
  if (stem.isEmpty) return fallback;
  return stem.length > _maxStemLength
      ? stem.substring(0, _maxStemLength).replaceAll(RegExp(r'-+$'), '')
      : stem;
}

class PaperFile {
  const PaperFile({required this.name, required this.bytes, required this.mimeType});

  static const String pdfType = 'application/pdf';
  static const String pngType = 'image/png';

  final String name;
  final Uint8List bytes;
  final String mimeType;
}

abstract interface class PaperOutput {
  Future<void> printPdf(Uint8List pdf, {required String jobName});

  Future<void> share(List<PaperFile> files, {String? text});

  Future<List<Uint8List>> rasterize(Uint8List pdf, {required double dpi});
}

class SystemPaperOutput implements PaperOutput {
  @override
  Future<void> printPdf(Uint8List pdf, {required String jobName}) async {
    await Printing.layoutPdf(onLayout: (_) async => pdf, name: jobName);
  }

  @override
  Future<void> share(List<PaperFile> files, {String? text}) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [
          for (final file in files) XFile.fromData(file.bytes, mimeType: file.mimeType, name: file.name),
        ],
        fileNameOverrides: [for (final file in files) file.name],
        text: text,
      ),
    );
  }

  @override
  Future<List<Uint8List>> rasterize(Uint8List pdf, {required double dpi}) async {
    final pages = <Uint8List>[];
    await for (final page in Printing.raster(pdf, dpi: dpi)) {
      final image = await page.toImage();
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder)
        ..drawColor(PaperStyle.paper, ui.BlendMode.src)
        ..drawImage(image, ui.Offset.zero, ui.Paint());
      final flattened = await recorder.endRecording().toImage(image.width, image.height);
      final data = await flattened.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      flattened.dispose();
      pages.add(data!.buffer.asUint8List());
    }
    return pages;
  }
}

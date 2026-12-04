// Lets the user pick one document through the system file picker and copies it into app storage, stopping
// if it grows past a size limit. Only files the user explicitly picks are ever read. Tests use a fake.

import 'dart:io';

import 'package:file_picker/file_picker.dart';

class DocumentTooLargeException implements Exception {
  const DocumentTooLargeException();
}

abstract interface class DocumentPicker {
  Future<bool> pickInto(File destination, {required List<String> extensions, required int maxBytes});
}

class SystemDocumentPicker implements DocumentPicker {
  @override
  Future<bool> pickInto(File destination, {required List<String> extensions, required int maxBytes}) async {
    final picked = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: extensions);
    if (picked == null) return false;
    final sink = destination.openWrite();
    var written = 0;
    try {
      await for (final chunk in picked.readAsByteStream()) {
        written += chunk.length;
        if (written > maxBytes) throw const DocumentTooLargeException();
        sink.add(chunk);
      }
    } finally {
      await sink.close();
    }
    return true;
  }
}

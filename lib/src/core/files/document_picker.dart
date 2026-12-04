// Lets the user pick one document through the system file picker and copies it into app storage, refusing
// files over a size limit. The picker's own cached copy is removed afterwards. Only files the user explicitly
// picks are ever read. Tests use a fake.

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
    try {
      final picked = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: extensions);
      if (picked == null) return false;
      if ((await picked.length() ?? 0) > maxBytes) throw const DocumentTooLargeException();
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
    } finally {
      await FilePicker.clearTemporaryFiles().then((_) {}, onError: (Object _) {});
    }
  }
}

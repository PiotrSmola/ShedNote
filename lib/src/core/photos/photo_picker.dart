// Abstraction over the platform photo picker so forms can be tested without a camera or gallery.

import 'package:image_picker/image_picker.dart';

enum PhotoSource { camera, gallery }

abstract interface class PhotoPicker {
  Future<String?> pick(PhotoSource source);
}

class ImagePickerPhotoPicker implements PhotoPicker {
  ImagePickerPhotoPicker([ImagePicker? picker]) : _picker = picker ?? ImagePicker();

  static const double maxDimension = 1600;
  static const int jpegQuality = 80;

  final ImagePicker _picker;

  @override
  Future<String?> pick(PhotoSource source) async {
    final file = await _picker.pickImage(
      source: switch (source) {
        PhotoSource.camera => ImageSource.camera,
        PhotoSource.gallery => ImageSource.gallery,
      },
      maxWidth: maxDimension,
      maxHeight: maxDimension,
      imageQuality: jpegQuality,
    );
    return file?.path;
  }
}

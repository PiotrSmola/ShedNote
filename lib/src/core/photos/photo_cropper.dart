// Abstraction over the platform crop-and-rotate screen (uCrop on Android) so forms can be tested without it.
// The cropped copy lands in the cache directory and is imported into app storage when the form is saved.

import 'package:image_cropper/image_cropper.dart';
import 'package:material_ui/material_ui.dart';

import 'photo_picker.dart';

class CropAppearance {
  const CropAppearance({required this.title, required this.colors});

  final String title;
  final ColorScheme colors;
}

abstract interface class PhotoCropper {
  Future<String?> crop(String sourcePath, CropAppearance style);
}

class ImageCropperPhotoCropper implements PhotoCropper {
  static const int cropQuality = 90;

  ImageCropperPhotoCropper([ImageCropper? cropper]) : _cropper = cropper ?? ImageCropper();

  final ImageCropper _cropper;

  @override
  Future<String?> crop(String sourcePath, CropAppearance style) async {
    final colors = style.colors;
    final light = colors.brightness == Brightness.light;
    final file = await _cropper.cropImage(
      sourcePath: sourcePath,
      maxWidth: ImagePickerPhotoPicker.maxDimension.toInt(),
      maxHeight: ImagePickerPhotoPicker.maxDimension.toInt(),
      compressQuality: cropQuality,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: style.title,
          toolbarColor: colors.surface,
          toolbarWidgetColor: colors.onSurface,
          backgroundColor: colors.inverseSurface,
          activeControlsWidgetColor: colors.primary,
          statusBarLight: light,
          navBarLight: light,
          lockAspectRatio: false,
          initAspectRatio: CropAspectRatioPreset.original,
          aspectRatioPresets: const [
            CropAspectRatioPreset.original,
            CropAspectRatioPreset.square,
            CropAspectRatioPreset.ratio4x3,
            CropAspectRatioPreset.ratio16x9,
          ],
        ),
      ],
    );
    return file?.path;
  }
}

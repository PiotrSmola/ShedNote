// Form field for an optional photo: shows the current or newly picked photo and lets the user take one,
// choose one from the gallery or remove it. Reports the result as a PhotoChange; cancelling keeps the form.

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../photos/photo_change.dart';
import '../photos/photo_picker.dart';
import '../providers.dart';
import '../theme/app_spacing.dart';
import 'stored_photo.dart';

class PhotoField extends ConsumerWidget {
  const PhotoField({
    super.key,
    required this.storedPath,
    required this.change,
    required this.onChanged,
    required this.placeholderIcon,
  });

  final String? storedPath;
  final PhotoChange change;
  final ValueChanged<PhotoChange> onChanged;
  final IconData placeholderIcon;

  Future<void> _pick(BuildContext context, WidgetRef ref, PhotoSource source) async {
    final messenger = ScaffoldMessenger.of(context);
    final message = context.l10n.photoPickFailed;
    try {
      final path = await ref.read(photoPickerProvider).pick(source);
      if (path != null) {
        onChanged(ReplacePhoto(path));
      }
    } on PlatformException {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final current = change;
    final hasPhoto = switch (current) {
      KeepPhoto() => storedPath != null,
      ReplacePhoto() => true,
      RemovePhoto() => false,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.photoLabel, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: AppSpacing.sm),
        if (hasPhoto)
          StoredPhoto(
            relativePath: current is KeepPhoto ? storedPath : null,
            absolutePath: current is ReplacePhoto ? current.sourcePath : null,
            placeholderIcon: placeholderIcon,
            height: AppSpacing.detailPhotoHeight,
          ),
        if (hasPhoto) const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            OutlinedButton.icon(
              onPressed: () => _pick(context, ref, PhotoSource.camera),
              icon: const Icon(Icons.photo_camera_outlined),
              label: Text(l10n.photoTake),
            ),
            OutlinedButton.icon(
              onPressed: () => _pick(context, ref, PhotoSource.gallery),
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(l10n.photoChoose),
            ),
            if (hasPhoto)
              TextButton.icon(
                onPressed: () => onChanged(const RemovePhoto()),
                icon: const Icon(Icons.delete_outline),
                label: Text(l10n.photoRemove),
              ),
          ],
        ),
      ],
    );
  }
}

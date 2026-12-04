// Displays a photo stored in app storage (by relative path) or a picked file (by absolute path),
// falling back to a neutral placeholder icon when there is no photo or the file cannot be read.

import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers.dart';
import '../theme/app_spacing.dart';

class StoredPhoto extends ConsumerWidget {
  const StoredPhoto({
    super.key,
    this.relativePath,
    this.absolutePath,
    required this.placeholderIcon,
    this.size,
    this.height,
    this.fit = BoxFit.cover,
    this.semanticLabel,
  });

  final String? relativePath;
  final String? absolutePath;
  final IconData placeholderIcon;
  final double? size;
  final double? height;
  final BoxFit fit;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final file = absolutePath != null
        ? File(absolutePath!)
        : relativePath != null
        ? ref.watch(photoStorageProvider).resolve(relativePath!)
        : null;

    final colors = Theme.of(context).colorScheme;
    final placeholder = Container(
      width: size,
      height: size ?? height,
      color: colors.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Icon(placeholderIcon, color: colors.onSurfaceVariant),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      child: file == null
          ? placeholder
          : Image.file(
              file,
              width: size,
              height: size ?? height,
              fit: fit,
              cacheWidth: size == null ? null : (size! * MediaQuery.devicePixelRatioOf(context)).round(),
              semanticLabel: semanticLabel,
              errorBuilder: (context, error, stackTrace) => placeholder,
            ),
    );
  }
}

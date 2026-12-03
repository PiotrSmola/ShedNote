// Zoomable switchboard photo with numbered circuit markers. Positions are stored normalised to the image,
// taps report image-normalised points, and markers keep a constant on-screen size while zooming.

import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/marker_geometry.dart';

class BoardPhotoViewer extends StatefulWidget {
  const BoardPhotoViewer({
    super.key,
    required this.file,
    required this.imageSize,
    required this.circuits,
    required this.highlightedId,
    this.placing = false,
    required this.onMarkerTap,
    required this.onPhotoTap,
  });

  final File file;
  final Size? imageSize;
  final List<Circuit> circuits;
  final int? highlightedId;
  final bool placing;
  final ValueChanged<Circuit> onMarkerTap;
  final ValueChanged<Offset> onPhotoTap;

  @override
  State<BoardPhotoViewer> createState() => _BoardPhotoViewerState();
}

class _BoardPhotoViewerState extends State<BoardPhotoViewer> {
  static const double _maxScale = 6;

  final TransformationController _transform = TransformationController();
  ImageStream? _stream;
  ImageStreamListener? _listener;
  Size? _resolvedSize;
  bool _failed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolveSize();
  }

  @override
  void didUpdateWidget(BoardPhotoViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.file.path != widget.file.path) {
      _transform.value = Matrix4.identity();
      _resolvedSize = null;
      _failed = false;
      _resolveSize();
    }
  }

  void _resolveSize() {
    if (widget.imageSize != null) return;
    _stopListening();
    final stream = FileImage(widget.file).resolve(createLocalImageConfiguration(context));
    final listener = ImageStreamListener((info, _) {
      if (mounted) {
        setState(() => _resolvedSize = Size(info.image.width.toDouble(), info.image.height.toDouble()));
      }
    }, onError: (error, stackTrace) {});
    stream.addListener(listener);
    _stream = stream;
    _listener = listener;
  }

  void _stopListening() {
    final listener = _listener;
    if (listener != null) _stream?.removeListener(listener);
    _stream = null;
    _listener = null;
  }

  @override
  void dispose() {
    _stopListening();
    _transform.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final imageSize = widget.imageSize ?? _resolvedSize;
    const margin = AppSpacing.touchTarget / 2;
    return LayoutBuilder(
      builder: (context, constraints) {
        if (_failed) return const _BrokenPhoto();
        if (imageSize == null) return const Center(child: CircularProgressIndicator());
        final box = Size(
          (constraints.maxWidth - margin * 2).clamp(0.0, double.infinity),
          (constraints.maxHeight - margin * 2).clamp(0.0, double.infinity),
        );
        final displayed = fitContain(imageSize, box);
        return ClipRect(
          child: InteractiveViewer(
            transformationController: _transform,
            maxScale: _maxScale,
            child: Center(
              child: SizedBox(
                width: displayed.width + margin * 2,
                height: displayed.height + margin * 2,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (details) => widget.onPhotoTap(
                    normalisedFromLocal(details.localPosition - const Offset(margin, margin), displayed),
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        left: margin,
                        top: margin,
                        width: displayed.width,
                        height: displayed.height,
                        child: Image.file(
                          widget.file,
                          fit: BoxFit.fill,
                          errorBuilder: (context, error, stackTrace) => const _BrokenPhoto(),
                        ),
                      ),
                      IgnorePointer(
                        ignoring: widget.placing,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            for (final circuit in widget.circuits)
                              if (circuit.x != null && circuit.y != null)
                                _PositionedMarker(
                                  circuit: circuit,
                                  center:
                                      localFromNormalised(Offset(circuit.x!, circuit.y!), displayed) +
                                      const Offset(margin, margin),
                                  highlighted: circuit.id == widget.highlightedId,
                                  transform: _transform,
                                  onTap: () => widget.onMarkerTap(circuit),
                                ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _BrokenPhoto extends StatelessWidget {
  const _BrokenPhoto();

  @override
  Widget build(BuildContext context) =>
      Center(child: Icon(Icons.broken_image_outlined, color: Theme.of(context).colorScheme.onSurfaceVariant));
}

class _PositionedMarker extends StatelessWidget {
  const _PositionedMarker({
    required this.circuit,
    required this.center,
    required this.highlighted,
    required this.transform,
    required this.onTap,
  });

  final Circuit circuit;
  final Offset center;
  final bool highlighted;
  final TransformationController transform;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const hitSize = AppSpacing.touchTarget;
    return Positioned(
      left: center.dx - hitSize / 2,
      top: center.dy - hitSize / 2,
      width: hitSize,
      height: hitSize,
      child: ListenableBuilder(
        listenable: transform,
        builder: (context, child) =>
            Transform.scale(scale: 1 / transform.value.getMaxScaleOnAxis(), child: child),
        child: Semantics(
          button: true,
          selected: highlighted,
          label: context.l10n.circuitMarkerLabel(circuit.number, circuit.name),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Center(
              child: CircuitMarker(number: circuit.number, highlighted: highlighted),
            ),
          ),
        ),
      ),
    );
  }
}

class CircuitMarker extends StatelessWidget {
  const CircuitMarker({super.key, required this.number, required this.highlighted});

  final int number;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final size = highlighted ? AppSpacing.marker + AppSpacing.sm : AppSpacing.marker;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: highlighted ? colors.primary : colors.inverseSurface,
        shape: BoxShape.circle,
        border: Border.all(color: colors.surface, width: 2),
        boxShadow: [BoxShadow(color: colors.shadow, blurRadius: 4)],
      ),
      child: Text(
        '$number',
        style: Theme.of(context).textTheme.labelLarge
            ?.copyWith(color: highlighted ? colors.onPrimary : colors.onInverseSurface),
        textScaler: TextScaler.noScaling,
      ),
    );
  }
}

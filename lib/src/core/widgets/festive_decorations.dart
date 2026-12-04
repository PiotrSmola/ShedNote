// Hand-drawn festive decorations shown only with the festive theme: a spruce sprig with baubles and holly,
// and a garland of bulbs on a sagging cord. Static vectors painted once behind a RepaintBoundary.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';

class FestiveSprig extends StatelessWidget {
  const FestiveSprig({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = FestiveDecor.of(context);
    if (colors == null) return const SizedBox.shrink();
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          size: const Size(AppSpacing.festiveSprigWidth, AppSpacing.festiveSprigHeight),
          painter: SprigPainter(colors),
        ),
      ),
    );
  }
}

class FestiveGarland extends StatelessWidget {
  const FestiveGarland({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = FestiveDecor.of(context);
    if (colors == null) return const SizedBox.shrink();
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: SizedBox(
          height: AppSpacing.festiveGarland,
          width: double.infinity,
          child: CustomPaint(painter: GarlandPainter(colors)),
        ),
      ),
    );
  }
}

Offset _quadratic(Offset p0, Offset c, Offset p2, double t) {
  final u = 1 - t;
  return p0 * (u * u) + c * (2 * u * t) + p2 * (t * t);
}

Offset _quadraticTangent(Offset p0, Offset c, Offset p2, double t) =>
    (c - p0) * (2 * (1 - t)) + (p2 - c) * (2 * t);

Offset _polar(double angle, double length) => Offset(math.cos(angle), math.sin(angle)) * length;

void _paintBulbBody(Canvas canvas, Rect rect, Color base, FestiveColors colors) {
  final paint = Paint()
    ..shader = RadialGradient(
      center: const Alignment(-0.35, -0.45),
      radius: 0.95,
      colors: [Color.lerp(base, colors.shine, 0.55)!, base, Color.lerp(base, colors.shade, 0.4)!],
      stops: const [0, 0.5, 1],
    ).createShader(rect);
  canvas.drawOval(rect, paint);
}

void _paintNeedleTuft(
  Canvas canvas,
  Offset origin,
  double baseAngle,
  double spread,
  double length,
  FestiveColors colors,
) {
  const count = 7;
  final paint = Paint()
    ..strokeCap = StrokeCap.round
    ..strokeWidth = 1.4;
  for (var i = 0; i < count; i++) {
    final f = i / (count - 1) - 0.5;
    final angle = baseAngle + f * spread;
    final reach = length * (1 - f.abs() * 0.5);
    paint.color = i.isEven ? colors.needleDark : colors.needleLight;
    canvas.drawLine(origin, origin + _polar(angle, reach), paint);
  }
}

class SprigPainter extends CustomPainter {
  SprigPainter(this.colors);

  final FestiveColors colors;

  static const Size _canvas = Size(AppSpacing.festiveSprigWidth, AppSpacing.festiveSprigHeight);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width / _canvas.width, size.height / _canvas.height);
    canvas.save();
    canvas.translate((size.width - _canvas.width * scale) / 2, (size.height - _canvas.height * scale) / 2);
    canvas.scale(scale);

    const base = Offset(120, 10);
    const control = Offset(70, 2);
    const tip = Offset(14, 26);
    const twigBase = Offset(78, 7);
    const twigControl = Offset(68, 18);
    const twigTip = Offset(50, 34);

    _branch(canvas, twigBase, twigControl, twigTip, 9, 18);
    _branch(canvas, base, control, tip, 13, 34);
    _holly(canvas, const Offset(96, 12));

    _bauble(canvas, _quadratic(base, control, tip, 0.2), 14, 10, colors.red, band: true);
    _bauble(canvas, _quadratic(twigBase, twigControl, twigTip, 0.85), 4, 8, colors.gold);
    _bauble(canvas, _quadratic(base, control, tip, 0.72), 6, 7, colors.silver, band: true);
    canvas.restore();
  }

  void _branch(Canvas canvas, Offset p0, Offset c, Offset p2, double needle, int steps) {
    final stem = Paint()
      ..color = colors.stem
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.8;
    canvas.drawPath(
      Path()
        ..moveTo(p0.dx, p0.dy)
        ..quadraticBezierTo(c.dx, c.dy, p2.dx, p2.dy),
      stem,
    );

    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.5;
    for (final layer in const [(spread: 1.25, color: 0, scale: 0.9), (spread: 0.75, color: 1, scale: 1.0)]) {
      paint.color = layer.color == 0 ? colors.needleDark : colors.needleLight;
      for (var i = 0; i <= steps; i++) {
        final t = i / steps;
        final point = _quadratic(p0, c, p2, t);
        final direction = _quadraticTangent(p0, c, p2, t).direction;
        final taper = 0.45 + 0.55 * math.sin(math.pi * (0.12 + 0.88 * (1 - t * 0.85)));
        final wobble = 1 + ((i * 7) % 5 - 2) * 0.05;
        final length = needle * taper * wobble * layer.scale;
        for (final side in const [-1.0, 1.0]) {
          final angle = direction + side * layer.spread + (layer.color == 0 ? side * 0.08 : 0);
          canvas.drawLine(point, point + _polar(angle, length), paint);
        }
      }
    }
    _paintNeedleTuft(canvas, p2, _quadraticTangent(p0, c, p2, 1).direction, 1.1, needle * 0.55, colors);
  }

  void _holly(Canvas canvas, Offset at) {
    _leaf(canvas, at, math.pi * 0.62, 22, 8);
    _leaf(canvas, at, math.pi * 0.95, 20, 7.5);
    final berry = Paint();
    final shine = Paint()..color = colors.shine.withValues(alpha: 0.8);
    for (final offset in const [Offset(-2, 4), Offset(3.5, 5), Offset(0.5, 9)]) {
      final center = at + offset;
      final rect = Rect.fromCircle(center: center, radius: 3.1);
      berry.shader = RadialGradient(
        center: const Alignment(-0.4, -0.4),
        colors: [
          Color.lerp(colors.red, colors.shine, 0.35)!,
          colors.red,
          Color.lerp(colors.red, colors.shade, 0.45)!,
        ],
        stops: const [0, 0.55, 1],
      ).createShader(rect);
      canvas.drawCircle(center, 3.1, berry);
      canvas.drawCircle(center + const Offset(-1, -1), 0.8, shine);
    }
  }

  void _leaf(Canvas canvas, Offset origin, double angle, double length, double width) {
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.rotate(angle);
    const spikes = [0.28, 0.52, 0.76, 1.0];
    final upper = Path()..moveTo(0, 0);
    var previous = 0.0;
    for (final s in spikes) {
      final x = s * length;
      final profile = s == 1.0 ? 0.0 : math.sin(math.pi * s) * width;
      final mid = (previous + s) / 2 * length;
      final inner = math.sin(math.pi * (previous + s) / 2) * width * 0.55;
      upper.quadraticBezierTo(mid, -inner, x, -profile);
      previous = s;
    }
    previous = 1.0;
    for (final s in spikes.reversed.skip(1).followedBy(const [0.0])) {
      final x = s * length;
      final profile = s == 0.0 ? 0.0 : math.sin(math.pi * s) * width;
      final mid = (previous + s) / 2 * length;
      final inner = math.sin(math.pi * (previous + s) / 2) * width * 0.55;
      upper.quadraticBezierTo(mid, inner, x, profile);
      previous = s;
    }
    upper.close();
    canvas.drawPath(upper, Paint()..color = colors.holly);
    canvas.drawPath(
      upper,
      Paint()
        ..color = Color.lerp(colors.holly, colors.shade, 0.35)!
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.6,
    );
    final vein = Paint()
      ..color = colors.hollyVein
      ..strokeWidth = 0.7
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset.zero, Offset(length * 0.92, 0), vein);
    for (final s in const [0.3, 0.55, 0.78]) {
      final x = s * length;
      final reach = math.sin(math.pi * s) * width * 0.45;
      canvas.drawLine(Offset(x - 2, 0), Offset(x + 1.5, -reach), vein);
      canvas.drawLine(Offset(x - 2, 0), Offset(x + 1.5, reach), vein);
    }
    canvas.restore();
  }

  void _bauble(Canvas canvas, Offset hook, double drop, double radius, Color base, {bool band = false}) {
    final center = hook + Offset(0, drop + radius + 3);
    final capTop = center.dy - radius - 3.4;
    canvas.drawLine(
      hook,
      Offset(center.dx, capTop),
      Paint()
        ..color = colors.cord
        ..strokeWidth = 0.8,
    );
    canvas.drawCircle(
      Offset(center.dx, capTop - 0.6),
      1.3,
      Paint()
        ..color = colors.silver
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7,
    );

    final body = Rect.fromCircle(center: center, radius: radius);
    _paintBulbBody(canvas, body, base, colors);

    if (band) {
      canvas.save();
      canvas.clipPath(Path()..addOval(body));
      final bandPaint = Paint()
        ..color = base == colors.gold ? colors.red : colors.gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = radius * 0.16;
      final wave = Path()..moveTo(center.dx - radius, center.dy);
      const waves = 4;
      final step = radius * 2 / waves;
      for (var i = 0; i < waves; i++) {
        final x = center.dx - radius + step * i;
        wave.quadraticBezierTo(
          x + step / 2,
          center.dy + (i.isEven ? -1 : 1) * radius * 0.22,
          x + step,
          center.dy,
        );
      }
      canvas.drawPath(wave, bandPaint);
      final dots = Paint()..color = colors.shine.withValues(alpha: 0.85);
      for (var i = 0; i < waves; i++) {
        canvas.drawCircle(
          Offset(center.dx - radius + step * (i + 0.5), center.dy + radius * 0.42),
          radius * 0.07,
          dots,
        );
      }
      canvas.restore();
    }

    final cap = RRect.fromRectAndRadius(
      Rect.fromLTWH(center.dx - radius * 0.32, capTop, radius * 0.64, 3.6),
      const Radius.circular(0.8),
    );
    canvas.drawRRect(
      cap,
      Paint()
        ..shader = LinearGradient(
          colors: [Color.lerp(colors.silver, colors.shade, 0.3)!, colors.shine, colors.silver],
          stops: const [0, 0.45, 1],
        ).createShader(cap.outerRect),
    );
    for (var i = 1; i < 4; i++) {
      final x = cap.left + cap.width * i / 4;
      canvas.drawLine(
        Offset(x, cap.top + 0.6),
        Offset(x, cap.bottom - 0.6),
        Paint()
          ..color = Color.lerp(colors.silver, colors.shade, 0.4)!
          ..strokeWidth = 0.4,
      );
    }

    canvas.save();
    canvas.translate(center.dx - radius * 0.38, center.dy - radius * 0.42);
    canvas.rotate(-0.6);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: radius * 0.5, height: radius * 0.26),
      Paint()..color = colors.shine.withValues(alpha: 0.75),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(SprigPainter oldDelegate) => oldDelegate.colors != colors;
}

class GarlandPainter extends CustomPainter {
  GarlandPainter(this.colors);

  final FestiveColors colors;

  static const double _span = 68;
  static const double _top = 4;

  @override
  void paint(Canvas canvas, Size size) {
    final count = math.max(1, (size.width / _span).round());
    final span = size.width / count;
    final sag = size.height * 0.3;

    final cord = Path()..moveTo(0, _top);
    for (var i = 0; i < count; i++) {
      final x = span * i;
      cord.quadraticBezierTo(x + span / 2, _top + sag * 2, x + span, _top);
    }
    canvas.drawPath(
      cord,
      Paint()
        ..color = colors.cord
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    canvas.drawPath(
      cord.shift(const Offset(0, -0.5)),
      Paint()
        ..color = colors.shine.withValues(alpha: 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5,
    );

    final palette = [colors.red, colors.gold, colors.green, colors.silver];
    var bulb = 0;
    for (var i = 0; i < count; i++) {
      final x = span * i;
      final p0 = Offset(x, _top);
      final c = Offset(x + span / 2, _top + sag * 2);
      final p2 = Offset(x + span, _top);
      for (final t in const [0.25, 0.5, 0.75]) {
        _bulb(canvas, _quadratic(p0, c, p2, t), palette[bulb % palette.length]);
        bulb++;
      }
    }
    for (var i = 0; i <= count; i++) {
      final hook = Offset(span * i, _top);
      _paintNeedleTuft(canvas, hook, math.pi * 0.75, 1.3, 7, colors);
      _paintNeedleTuft(canvas, hook, math.pi * 0.25, 1.3, 7, colors);
      final berry = Paint()..color = colors.red;
      canvas.drawCircle(hook + const Offset(-1.6, 1.4), 1.8, berry);
      canvas.drawCircle(hook + const Offset(1.8, 2), 1.8, berry);
    }
  }

  void _bulb(Canvas canvas, Offset hook, Color base) {
    final center = hook + const Offset(0, 9);
    final glowRect = Rect.fromCircle(center: center, radius: 9);
    canvas.drawCircle(
      center,
      9,
      Paint()
        ..shader = RadialGradient(
          colors: [colors.glow.withValues(alpha: 0.45), colors.glow.withValues(alpha: 0)],
        ).createShader(glowRect),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: hook + const Offset(0, 2), width: 3.4, height: 3.2),
        const Radius.circular(0.6),
      ),
      Paint()..color = colors.cord,
    );
    final body = Rect.fromCenter(center: center, width: 8, height: 12);
    _paintBulbBody(canvas, body, base, colors);
    canvas.drawOval(
      Rect.fromCenter(center: center + const Offset(-1.4, -2.2), width: 1.8, height: 3.4),
      Paint()..color = colors.shine.withValues(alpha: 0.7),
    );
  }

  @override
  bool shouldRepaint(GarlandPainter oldDelegate) => oldDelegate.colors != colors;
}

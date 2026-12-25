import 'dart:typed_data';

import 'package:flutter/rendering.dart';

import 'drawing.dart';

/// Paints line art through a drawing->canvas matrix, optionally followed by a
/// perspective matrix, with adjustable colour, thickness and opacity.
class TracePainter extends CustomPainter {
  TracePainter({
    required this.art,
    this.matrix,
    this.plane,
    this.color = const Color(0xFF3B2F63),
    this.width = 4,
    this.opacity = 1,
    this.step,
    this.highlight = const Color(0xFFF43F8E),
    this.progress = 1,
  });
  final DrawingArt art;
  final Float64List? matrix, plane;
  final Color color, highlight;
  final double width, opacity, progress;

  /// When set, only steps up to this index show; this one is highlighted and
  /// earlier ones are dimmed.
  final int? step;

  @override
  void paint(Canvas canvas, Size size) {
    if (opacity <= 0) return;
    canvas.save();
    if (plane != null) canvas.transform(plane!);
    if (matrix != null) {
      canvas.transform(matrix!);
    } else {
      final k = size.shortestSide / DrawingArt.size.width;
      canvas.translate((size.width - 400 * k) / 2, (size.height - 400 * k) / 2);
      canvas.scale(k);
    }
    // A single layer keeps crossings from looking darker than the lines.
    final layered = opacity < 1;
    if (layered) canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, opacity));
    final last = step == null ? art.steps.length - 1 : step!.clamp(0, art.steps.length - 1);
    for (var i = 0; i <= last; i++) {
      final s = art.steps[i];
      final now = step != null && i == step;
      final c = now ? highlight : (step != null && step! < art.steps.length ? color.withValues(alpha: color.a * .5) : color);
      final p = Paint()
        ..color = c
        ..isAntiAlias = true;
      var strokes = s.strokes;
      if (now && progress < 1) {
        strokes = Path();
        for (final m in s.strokes.computeMetrics()) {
          strokes.addPath(m.extractPath(0, m.length * progress), Offset.zero);
        }
      }
      canvas.drawPath(
        strokes,
        p
          ..style = PaintingStyle.stroke
          ..strokeWidth = now ? width * 1.35 : width
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      if (!now || progress > .9) canvas.drawPath(s.fills, p..style = PaintingStyle.fill);
    }
    if (layered) canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(TracePainter o) =>
      o.art != art ||
      o.color != color ||
      o.width != width ||
      o.opacity != opacity ||
      o.step != step ||
      o.progress != progress ||
      o.highlight != highlight ||
      !_same(o.matrix, matrix) ||
      !_same(o.plane, plane);

  static bool _same(Float64List? a, Float64List? b) {
    if (identical(a, b)) return true;
    if (a == null || b == null) return false;
    for (var i = 0; i < 16; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

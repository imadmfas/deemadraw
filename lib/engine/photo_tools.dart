import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Offset;

import 'package:image/image.dart' as img;

import 'homography.dart';
import 'line_tracer.dart';
import 'paper_detector.dart';

/// Isolate-friendly photo helpers (all top level, plain data in and out).

img.Image? _open(Uint8List bytes, int maxSide) {
  final d = img.decodeImage(bytes);
  if (d == null) return null;
  final up = img.bakeOrientation(d);
  final long = math.max(up.width, up.height);
  if (long <= maxSide) return up;
  return up.width >= up.height
      ? img.copyResize(up, width: maxSide, interpolation: img.Interpolation.average)
      : img.copyResize(up, height: maxSide, interpolation: img.Interpolation.average);
}

LumaFrame _luma(img.Image im) {
  final out = Uint8List(im.width * im.height);
  var i = 0;
  for (final p in im) {
    out[i++] = (p.r * .299 + p.g * .587 + p.b * .114).toInt();
  }
  return LumaFrame(out, im.width, im.height, im.width);
}

/// Decodes a photo to small opaque RGBA ready for [traceLines].
(Uint8List, int, int)? decodeForTracing(Uint8List bytes) {
  final im = _open(bytes, 520);
  if (im == null) return null;
  final white = img.Image(width: im.width, height: im.height)..clear(img.ColorRgb8(255, 255, 255));
  img.compositeImage(white, im);
  return (white.convert(numChannels: 4).getBytes(order: img.ChannelOrder.rgba), im.width, im.height);
}

List<Offset>? detectInPhoto(Uint8List bytes) {
  final im = _open(bytes, 1280);
  return im == null ? null : PaperDetector.detect(_luma(im));
}

class FinishedPhoto {
  const FinishedPhoto(this.full, this.page);

  /// The whole picture, and the straightened sheet when one was found.
  final Uint8List full;
  final Uint8List? page;
}

FinishedPhoto? finishPhoto(Uint8List bytes) {
  final im = _open(bytes, 1600);
  if (im == null) return null;
  final q = PaperDetector.detect(_luma(im));
  Uint8List? page;
  if (q != null) {
    final src = [for (final p in q) Offset(p.dx * im.width, p.dy * im.height)];
    final a = paperAspect(src);
    final w = a >= 1 ? 1400 : (1400 * a).round(), h = a >= 1 ? (1400 / a).round() : 1400;
    final m = Homography.fromQuads([Offset.zero, Offset(w.toDouble(), 0), Offset(w.toDouble(), h.toDouble()), Offset(0, h.toDouble())], src);
    if (m != null) {
      final out = img.Image(width: w, height: h);
      for (final p in out) {
        final s = m.apply(Offset(p.x + .5, p.y + .5));
        final c = im.getPixelLinear(s.dx.clamp(0, im.width - 1.01), s.dy.clamp(0, im.height - 1.01));
        p.setRgb(c.r, c.g, c.b);
      }
      page = img.encodeJpg(out, quality: 88);
    }
  }
  return FinishedPhoto(img.encodeJpg(im, quality: 86), page);
}

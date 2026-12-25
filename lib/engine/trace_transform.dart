import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'homography.dart';

/// Where the drawing sits. Offsets are fractions of the area's shorter side,
/// so the placement survives rotation and different screen sizes.
class TraceTransform {
  const TraceTransform({
    this.offset = Offset.zero,
    this.scale = 1,
    this.rotation = 0,
    this.flipH = false,
    this.flipV = false,
  });
  final Offset offset;
  final double scale, rotation;
  final bool flipH, flipV;

  static const minScale = .15, maxScale = 6.0;
  static const fit = .86;

  TraceTransform copyWith({Offset? offset, double? scale, double? rotation, bool? flipH, bool? flipV}) => TraceTransform(
        offset: offset ?? this.offset,
        scale: (scale ?? this.scale).clamp(minScale, maxScale).toDouble(),
        rotation: rotation ?? this.rotation,
        flipH: flipH ?? this.flipH,
        flipV: flipV ?? this.flipV,
      );

  /// Applies a two-finger gesture so the drawing stays under the fingers.
  /// [focal] and [delta] are in area pixels, with [area] the area size.
  TraceTransform gesture({
    required Size area,
    required Offset startFocal,
    required Offset focal,
    double scaleBy = 1,
    double rotateBy = 0,
  }) {
    final s = area.shortestSide;
    final c = area.center(Offset.zero);
    final next = (scale * scaleBy).clamp(minScale, maxScale).toDouble();
    final k = next / scale;
    final v = (c + offset * s) - startFocal;
    final cr = math.cos(rotateBy), sr = math.sin(rotateBy);
    final moved = focal + Offset(v.dx * cr - v.dy * sr, v.dx * sr + v.dy * cr) * k;
    var o = (moved - c) / s;
    // Keep the centre reachable: a lost drawing is a dead end for a child.
    final lx = area.width / s * .6, ly = area.height / s * .6;
    o = Offset(o.dx.clamp(-lx, lx).toDouble(), o.dy.clamp(-ly, ly).toDouble());
    return copyWith(offset: o, scale: next, rotation: rotation + rotateBy);
  }

  /// Affine drawing -> area matrix, column-major 4x4.
  Float64List matrix(Size drawing, Size area) {
    final k = math.min(area.width / drawing.width, area.height / drawing.height) * fit * scale;
    final c = math.cos(rotation) * k, s = math.sin(rotation) * k;
    final fx = flipH ? -1.0 : 1.0, fy = flipV ? -1.0 : 1.0;
    final a = c * fx, b = s * fx, cc = -s * fy, d = c * fy;
    final o = area.center(Offset.zero) + offset * area.shortestSide;
    final hx = drawing.width / 2, hy = drawing.height / 2;
    return Float64List.fromList([
      a, b, 0, 0, //
      cc, d, 0, 0, //
      0, 0, 1, 0, //
      o.dx - a * hx - cc * hy, o.dy - b * hx - d * hy, 0, 1,
    ]);
  }
}

/// The plane the drawing is placed on: the screen itself, or a sheet of paper
/// seen in perspective.
class PaperPlane {
  PaperPlane._(this.size, this.toView, this.fromView);
  final Size size;
  final Homography toView, fromView;

  static PaperPlane? fromCorners(List<Offset> viewCorners) {
    final aspect = paperAspect(viewCorners);
    final size = aspect >= 1 ? Size(1000 * aspect, 1000) : Size(1000, 1000 / aspect);
    final src = [Offset.zero, Offset(size.width, 0), Offset(size.width, size.height), Offset(0, size.height)];
    final a = Homography.fromQuads(src, viewCorners), b = Homography.fromQuads(viewCorners, src);
    return a == null || b == null ? null : PaperPlane._(size, a, b);
  }
}

/// Maps upright 0..1 camera-image points to view pixels for a "cover" preview.
class PreviewMapper {
  PreviewMapper(this.image, this.view);
  final Size image, view;

  Rect get rect {
    final k = math.max(view.width / image.width, view.height / image.height);
    return Rect.fromCenter(center: view.center(Offset.zero), width: image.width * k, height: image.height * k);
  }

  Offset toView(Offset n) => Offset(rect.left + n.dx * rect.width, rect.top + n.dy * rect.height);
  Offset toImage(Offset v) => Offset((v.dx - rect.left) / rect.width, (v.dy - rect.top) / rect.height);
}

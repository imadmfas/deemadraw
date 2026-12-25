import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

/// A 3x3 projective transform stored row-major, with h[8] normalised to 1.
class Homography {
  const Homography(this.h);
  final List<double> h;

  /// Maps the four points of [src] onto the four points of [dst].
  /// Returns null when the points are degenerate.
  static Homography? fromQuads(List<Offset> src, List<Offset> dst) {
    assert(src.length == 4 && dst.length == 4);
    final a = List.generate(8, (_) => Float64List(9));
    for (var i = 0; i < 4; i++) {
      final x = src[i].dx, y = src[i].dy, u = dst[i].dx, v = dst[i].dy;
      a[i * 2].setAll(0, [x, y, 1, 0, 0, 0, -u * x, -u * y, u]);
      a[i * 2 + 1].setAll(0, [0, 0, 0, x, y, 1, -v * x, -v * y, v]);
    }
    for (var c = 0; c < 8; c++) {
      var p = c;
      for (var r = c + 1; r < 8; r++) {
        if (a[r][c].abs() > a[p][c].abs()) p = r;
      }
      if (a[p][c].abs() < 1e-12) return null;
      final tmp = a[c];
      a[c] = a[p];
      a[p] = tmp;
      for (var r = 0; r < 8; r++) {
        if (r == c) continue;
        final f = a[r][c] / a[c][c];
        if (f == 0) continue;
        for (var k = c; k < 9; k++) {
          a[r][k] -= f * a[c][k];
        }
      }
    }
    return Homography([for (var i = 0; i < 8; i++) a[i][8] / a[i][i], 1]);
  }

  Offset apply(Offset p) {
    final w = h[6] * p.dx + h[7] * p.dy + h[8];
    return Offset(
      (h[0] * p.dx + h[1] * p.dy + h[2]) / w,
      (h[3] * p.dx + h[4] * p.dy + h[5]) / w,
    );
  }

  /// Column-major 4x4 matrix for [Canvas.transform].
  Float64List toMatrix4() => Float64List.fromList([
        h[0], h[3], 0, h[6], //
        h[1], h[4], 0, h[7], //
        0, 0, 1, 0, //
        h[2], h[5], 0, h[8],
      ]);
}

/// Orders four corners clockwise (on screen) starting with the top-left one.
List<Offset> orderCorners(List<Offset> q) {
  final c = q.reduce((a, b) => a + b) / 4;
  final s = [...q]..sort((a, b) => (a - c).direction.compareTo((b - c).direction));
  var first = 0;
  for (var i = 1; i < 4; i++) {
    if (s[i].dx + s[i].dy < s[first].dx + s[first].dy) first = i;
  }
  return [for (var i = 0; i < 4; i++) s[(first + i) % 4]];
}

double polygonArea(List<Offset> p) {
  var a = 0.0;
  for (var i = 0; i < p.length; i++) {
    final q = p[(i + 1) % p.length];
    a += p[i].dx * q.dy - q.dx * p[i].dy;
  }
  return a.abs() / 2;
}

/// Width / height of the sheet behind a perspective quad. Children nearly
/// always draw on ISO paper, so plausible ratios snap to A-series.
double paperAspect(List<Offset> q) {
  final w = ((q[1] - q[0]).distance + (q[2] - q[3]).distance) / 2;
  final h = ((q[3] - q[0]).distance + (q[2] - q[1]).distance) / 2;
  if (w <= 0 || h <= 0) return 1;
  final r = w / h;
  final long = math.max(r, 1 / r);
  if (long > 1.2 && long < 1.75) return r > 1 ? math.sqrt2 : 1 / math.sqrt2;
  return r;
}

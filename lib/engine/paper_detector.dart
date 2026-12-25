import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'homography.dart';

/// One greyscale frame. [quarterTurns] is the clockwise rotation that makes it
/// match what the child sees on screen.
class LumaFrame {
  const LumaFrame(this.bytes, this.width, this.height, this.stride, {this.quarterTurns = 0, this.pixelStride = 1});
  final Uint8List bytes;
  final int width, height, stride, quarterTurns, pixelStride;

  int at(int x, int y) => bytes[y * stride + x * pixelStride];
}

/// Finds a white sheet of paper in a greyscale frame, in pure Dart.
///
/// Pipeline: box downscale -> Otsu threshold -> bright components -> convex
/// hull -> best quadrilateral -> sub-pixel edge refinement on the full frame.
/// The refinement fits a line to each side with outlier rejection, so a hand
/// covering part of an edge does not move the corners.
class PaperDetector {
  static const _side = 160;

  /// Corners in 0..1 view coordinates (clockwise from top-left), or null.
  static List<Offset>? detect(LumaFrame f) {
    final step = math.max(1, (math.max(f.width, f.height) / _side).ceil());
    final w = f.width ~/ step, h = f.height ~/ step;
    if (w < 24 || h < 24) return null;
    final g = _downscale(f, step, w, h);

    final base = _otsu(g);
    List<Offset>? best;
    var bestScore = 0.0;
    for (final t in {base, (base + 18).clamp(0, 250), (base + 36).clamp(0, 250), (base - 15).clamp(5, 250)}) {
      for (final comp in _brightComponents(g, w, h, t)) {
        final r = _quadFor(comp, g, w, h);
        if (r != null && r.$2 > bestScore) {
          best = r.$1;
          bestScore = r.$2;
        }
      }
    }
    if (best == null) return null;
    // Cell centres on the small grid -> full-resolution pixels.
    final full = [for (final p in best) Offset((p.dx + .5) * step, (p.dy + .5) * step)];
    final refined = _refine(f, full, step * 3.0) ?? full;
    final norm = [for (final p in refined) _rotate(Offset(p.dx / f.width, p.dy / f.height), f.quarterTurns)];
    return orderCorners(norm);
  }

  static Offset _rotate(Offset p, int turns) => switch (turns % 4) {
        1 => Offset(1 - p.dy, p.dx),
        2 => Offset(1 - p.dx, 1 - p.dy),
        3 => Offset(p.dy, 1 - p.dx),
        _ => p,
      };

  static Uint8List _downscale(LumaFrame f, int step, int w, int h) {
    final out = Uint8List(w * h);
    final sub = math.max(1, step ~/ 3);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        var s = 0, n = 0;
        for (var j = 0; j < step; j += sub) {
          for (var i = 0; i < step; i += sub) {
            s += f.at(x * step + i, y * step + j);
            n++;
          }
        }
        out[y * w + x] = s ~/ n;
      }
    }
    return out;
  }

  static int _otsu(Uint8List g) {
    final hist = Int32List(256);
    for (final v in g) {
      hist[v]++;
    }
    var sum = 0.0;
    for (var i = 0; i < 256; i++) {
      sum += i * hist[i];
    }
    var sumB = 0.0, wB = 0, best = 0.0, t = 127;
    for (var i = 0; i < 256; i++) {
      wB += hist[i];
      if (wB == 0) continue;
      final wF = g.length - wB;
      if (wF == 0) break;
      sumB += i * hist[i];
      final d = sumB / wB - (sum - sumB) / wF;
      final v = wB * wF * d * d;
      if (v > best) {
        best = v;
        t = i;
      }
    }
    return t;
  }

  /// The two largest 4-connected regions brighter than [t].
  static List<List<int>> _brightComponents(Uint8List g, int w, int h, int t) {
    final seen = Uint8List(w * h);
    final found = <List<int>>[];
    for (var s = 0; s < g.length; s++) {
      if (seen[s] == 1 || g[s] <= t) continue;
      final q = <int>[s];
      seen[s] = 1;
      for (var i = 0; i < q.length; i++) {
        final p = q[i], x = p % w, y = p ~/ w;
        void push(int n) {
          if (seen[n] == 0 && g[n] > t) {
            seen[n] = 1;
            q.add(n);
          }
        }

        if (x > 0) push(p - 1);
        if (x < w - 1) push(p + 1);
        if (y > 0) push(p - w);
        if (y < h - 1) push(p + w);
      }
      if (q.length > g.length * .06) found.add(q);
    }
    found.sort((a, b) => b.length - a.length);
    return found.take(2).toList();
  }

  static (List<Offset>, double)? _quadFor(List<int> comp, Uint8List g, int w, int h) {
    final lo = Int32List(h)..fillRange(0, h, w), hi = Int32List(h)..fillRange(0, h, -1);
    for (final p in comp) {
      final x = p % w, y = p ~/ w;
      if (x < lo[y]) lo[y] = x;
      if (x > hi[y]) hi[y] = x;
    }
    final pts = <Offset>[
      for (var y = 0; y < h; y++)
        if (hi[y] >= 0) ...[Offset(lo[y].toDouble(), y.toDouble()), Offset(hi[y].toDouble(), y.toDouble())]
    ];
    final hull = _hull(pts);
    if (hull.length < 4) return null;
    final quad = _reduceToQuad(hull);
    if (quad == null) return null;

    final qa = polygonArea(quad), ha = polygonArea(hull), fa = w * h.toDouble();
    if (qa < fa * .08 || qa > fa * .97) return null;
    if (ha / qa < .88 || comp.length / qa < .55) return null;
    // A sheet that runs out of the frame has no real corner there.
    for (final p in quad) {
      if (p.dx < -w * .03 || p.dy < -h * .03 || p.dx > w * 1.03 || p.dy > h * 1.03) return null;
    }
    var clipped = 0;
    for (var i = 0; i < 4; i++) {
      final a = quad[i], b = quad[(i + 1) % 4];
      if ((a.dx < 1.2 && b.dx < 1.2) ||
          (a.dy < 1.2 && b.dy < 1.2) ||
          (a.dx > w - 2.2 && b.dx > w - 2.2) ||
          (a.dy > h - 2.2 && b.dy > h - 2.2)) {
        clipped++;
      }
      final u = quad[(i + 3) % 4] - a, v = b - a;
      final cos = (u.dx * v.dx + u.dy * v.dy) / (u.distance * v.distance + 1e-9);
      if (cos.abs() > .72) return null;
      if (v.distance < math.min(w, h) * .15) return null;
    }
    if (clipped > 0) return null;

    // The rim just inside must be clearly brighter than just outside.
    final c = quad.reduce((a, b) => a + b) / 4;
    var inS = 0.0, outS = 0.0, n = 0;
    for (var i = 0; i < 4; i++) {
      final a = quad[i], b = quad[(i + 1) % 4];
      for (var k = 1; k < 12; k++) {
        final p = Offset.lerp(a, b, k / 12)!;
        final d = (p - c) / (p - c).distance;
        final o = p + d * 4, q = p - d * 4;
        if (o.dx < 0 || o.dy < 0 || o.dx >= w || o.dy >= h) continue;
        outS += g[o.dy.toInt() * w + o.dx.toInt()];
        inS += g[q.dy.toInt().clamp(0, h - 1) * w + q.dx.toInt().clamp(0, w - 1)];
        n++;
      }
    }
    if (n < 12 || (inS - outS) / n < 14) return null;
    return (quad, qa / fa * (ha / qa) * math.min(1, (inS - outS) / n / 60 + .3));
  }

  static List<Offset> _hull(List<Offset> p) {
    p.sort((a, b) => a.dx != b.dx ? a.dx.compareTo(b.dx) : a.dy.compareTo(b.dy));
    double cross(Offset o, Offset a, Offset b) => (a.dx - o.dx) * (b.dy - o.dy) - (a.dy - o.dy) * (b.dx - o.dx);
    List<Offset> half(Iterable<Offset> s) {
      final r = <Offset>[];
      for (final q in s) {
        while (r.length >= 2 && cross(r[r.length - 2], r.last, q) <= 0) {
          r.removeLast();
        }
        r.add(q);
      }
      return r..removeLast();
    }

    return [...half(p), ...half(p.reversed)];
  }

  static Offset? _intersect(Offset a, Offset b, Offset c, Offset d) {
    final r = b - a, s = d - c;
    final den = r.dx * s.dy - r.dy * s.dx;
    if (den.abs() < 1e-6) return null;
    final t = ((c.dx - a.dx) * s.dy - (c.dy - a.dy) * s.dx) / den;
    return a + r * t;
  }

  /// Removes hull edges one by one, extending their neighbours, always picking
  /// the edge whose removal adds the least area, until four remain.
  static List<Offset>? _reduceToQuad(List<Offset> hull) {
    final q = [...hull];
    while (q.length > 4) {
      var bi = -1;
      var bestArea = double.infinity;
      Offset? bestP;
      for (var i = 0; i < q.length; i++) {
        final a = q[(i - 1 + q.length) % q.length], b = q[i], c = q[(i + 1) % q.length], d = q[(i + 2) % q.length];
        final p = _intersect(a, b, d, c);
        if (p == null) continue;
        // The new corner must lie beyond the removed edge.
        final side = (c.dx - b.dx) * (p.dy - b.dy) - (c.dy - b.dy) * (p.dx - b.dx);
        final inner = (c.dx - b.dx) * (a.dy - b.dy) - (c.dy - b.dy) * (a.dx - b.dx);
        if (side * inner > 0) continue;
        final area = polygonArea([b, p, c]);
        if (area < bestArea) {
          bestArea = area;
          bi = i;
          bestP = p;
        }
      }
      if (bi < 0) return null;
      final j = (bi + 1) % q.length;
      q[bi] = bestP!;
      q.removeAt(j);
    }
    return q;
  }

  static List<Offset>? _refine(LumaFrame f, List<Offset> quad, double reach) {
    final centre = quad.reduce((a, b) => a + b) / 4;
    final lines = <(Offset, Offset)>[];
    for (var i = 0; i < 4; i++) {
      final a = quad[i], b = quad[(i + 1) % 4];
      final len = (b - a).distance;
      final dir = (b - a) / len;
      var nrm = Offset(-dir.dy, dir.dx);
      if (((a + b) / 2 - centre).dx * nrm.dx + ((a + b) / 2 - centre).dy * nrm.dy < 0) nrm = -nrm;
      final ts = <double>[], ds = <double>[];
      for (var k = 0; k < 40; k++) {
        final t = len * (.06 + .88 * k / 39);
        final p = a + dir * t;
        // Strongest bright-to-dark step going outwards.
        var bestG = 0.0, bestD = 0.0;
        double sample(double d) {
          final q = p + nrm * d;
          final x = q.dx.round(), y = q.dy.round();
          if (x < 0 || y < 0 || x >= f.width || y >= f.height) return -1;
          return f.at(x, y).toDouble();
        }

        for (var d = -reach; d <= reach; d += 1) {
          final i1 = sample(d - 1.5), i2 = sample(d - 2.5), o1 = sample(d + 1.5), o2 = sample(d + 2.5);
          if (i1 < 0 || i2 < 0 || o1 < 0 || o2 < 0) continue;
          final gr = i1 + i2 - o1 - o2;
          if (gr > bestG) {
            bestG = gr;
            bestD = d;
          }
        }
        if (bestG > 24) {
          ts.add(t);
          ds.add(bestD);
        }
      }
      if (ts.length < 10) return null;
      final fit = _robustLine(ts, ds);
      if (fit == null) return null;
      final (m, c0) = fit;
      Offset pt(double t) => a + dir * t + nrm * (m * t + c0);
      lines.add((pt(0), pt(len)));
    }
    final out = <Offset>[];
    for (var i = 0; i < 4; i++) {
      final l0 = lines[(i + 3) % 4], l1 = lines[i];
      final p = _intersect(l0.$1, l0.$2, l1.$1, l1.$2);
      if (p == null || (p - quad[i]).distance > reach * 3) return null;
      out.add(p);
    }
    return out;
  }

  /// Theil–Sen style fit (median slope, median offset): survives up to ~29%
  /// wrong samples, e.g. fingers or a sleeve crossing the paper edge.
  static (double, double)? _robustLine(List<double> x, List<double> y) {
    final slopes = <double>[];
    for (var i = 0; i < x.length; i++) {
      for (var j = i + 4; j < x.length; j++) {
        slopes.add((y[j] - y[i]) / (x[j] - x[i]));
      }
    }
    if (slopes.isEmpty) return null;
    slopes.sort();
    final m = slopes[slopes.length ~/ 2];
    final r = [for (var i = 0; i < x.length; i++) y[i] - m * x[i]]..sort();
    return (m, r[r.length ~/ 2]);
  }
}

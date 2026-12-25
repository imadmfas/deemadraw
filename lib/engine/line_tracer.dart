import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Offset;

class TraceOptions {
  const TraceOptions({this.detail = .5, this.threshold = .5, this.smooth = .5, this.removeBackground = false, this.coloring = false});

  /// 0 = only big shapes, 1 = fine texture. 0 = few edges, 1 = many edges.
  final double detail, threshold, smooth;
  final bool removeBackground, coloring;
}

class TraceJob {
  const TraceJob(this.rgba, this.width, this.height, this.options);
  final Uint8List rgba;
  final int width, height;
  final TraceOptions options;
}

/// Turns a photo into real vector lines on the device: Canny-style edges are
/// linked into chains, simplified and smoothed. The result is the same SVG
/// format as the library, so colour, thickness and filling all work on it.
String traceLines(TraceJob j) {
  final w = j.width, h = j.height, o = j.options;
  final gray = Float32List(w * h);
  Uint8List? bg;
  if (o.removeBackground) bg = _background(j.rgba, w, h);
  for (var i = 0; i < w * h; i++) {
    gray[i] = bg != null && bg[i] == 1 ? 255 : j.rgba[i * 4] * .299 + j.rgba[i * 4 + 1] * .587 + j.rgba[i * 4 + 2] * .114;
  }
  final detail = o.coloring ? o.detail * .7 : o.detail;
  final g = _blur(gray, w, h, 2.8 - 1.9 * detail);

  final mag = Float32List(w * h);
  final dir = Uint8List(w * h);
  for (var y = 1; y < h - 1; y++) {
    for (var x = 1; x < w - 1; x++) {
      final i = y * w + x;
      final gx = g[i - w + 1] + 2 * g[i + 1] + g[i + w + 1] - g[i - w - 1] - 2 * g[i - 1] - g[i + w - 1];
      final gy = g[i + w - 1] + 2 * g[i + w] + g[i + w + 1] - g[i - w - 1] - 2 * g[i - w] - g[i - w + 1];
      mag[i] = math.sqrt(gx * gx + gy * gy);
      var a = math.atan2(gy, gx);
      if (a < 0) a += math.pi;
      dir[i] = ((a / math.pi * 4).round()) % 4;
    }
  }
  final thin = Float32List(w * h);
  final kept = <double>[];
  final off = [1, w + 1, w, w - 1];
  for (var y = 1; y < h - 1; y++) {
    for (var x = 1; x < w - 1; x++) {
      final i = y * w + x, d = off[dir[i]];
      if (mag[i] > 6 && mag[i] > mag[i - d] && mag[i] >= mag[i + d]) {
        thin[i] = mag[i];
        kept.add(mag[i]);
      }
    }
  }
  if (kept.isEmpty) return _svg(const [], w, h);
  kept.sort();
  final hi = math.max(14.0, kept[((kept.length - 1) * (.97 - .55 * o.threshold)).round()]);
  final lo = hi * .4;

  final edge = Uint8List(w * h);
  final stack = <int>[
    for (var i = 0; i < thin.length; i++)
      if (thin[i] >= hi) i,
  ];
  for (final s in stack) {
    edge[s] = 1;
  }
  while (stack.isNotEmpty) {
    final i = stack.removeLast();
    for (final d in [-w - 1, -w, -w + 1, -1, 1, w - 1, w, w + 1]) {
      final k = i + d;
      if (k >= 0 && k < edge.length && edge[k] == 0 && thin[k] >= lo) {
        edge[k] = 1;
        stack.add(k);
      }
    }
  }

  var chains = _link(edge, w, h);
  final minLen = math.max(w, h) * (.075 - .055 * detail);
  if (o.coloring) _closeGaps(chains, math.max(w, h) * .03);
  chains = [
    for (final c in chains)
      if (_length(c) >= minLen) c,
  ];
  chains.sort((a, b) => _length(b).compareTo(_length(a)));
  if (chains.length > 700) chains = chains.sublist(0, 700);
  final eps = .7 + 1.5 * o.smooth;
  return _svg([for (final c in chains) _round(_simplify(c, eps), o.smooth)], w, h);
}

double _length(List<Offset> c) {
  var s = 0.0;
  for (var i = 1; i < c.length; i++) {
    s += (c[i] - c[i - 1]).distance;
  }
  return s;
}

Float32List _blur(Float32List src, int w, int h, double sigma) {
  final r = (sigma * 2.5).ceil();
  final k = [for (var i = -r; i <= r; i++) math.exp(-i * i / (2 * sigma * sigma))];
  final s = k.reduce((a, b) => a + b);
  final a = Float32List(w * h), b = Float32List(w * h);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      var v = 0.0;
      for (var i = -r; i <= r; i++) {
        v += src[y * w + (x + i).clamp(0, w - 1)] * k[i + r];
      }
      a[y * w + x] = v / s;
    }
  }
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      var v = 0.0;
      for (var i = -r; i <= r; i++) {
        v += a[(y + i).clamp(0, h - 1) * w + x] * k[i + r];
      }
      b[y * w + x] = v / s;
    }
  }
  return b;
}

/// Marks everything reachable from the frame through similar colours. Works
/// for plain or gently shaded backgrounds; busy ones stay untouched.
Uint8List _background(Uint8List p, int w, int h) {
  final m = Uint8List(w * h);
  final q = <int>[];
  void seed(int i) {
    if (m[i] == 0) {
      m[i] = 1;
      q.add(i);
    }
  }

  for (var x = 0; x < w; x++) {
    seed(x);
    seed((h - 1) * w + x);
  }
  for (var y = 0; y < h; y++) {
    seed(y * w);
    seed(y * w + w - 1);
  }
  // Mean frame colour limits how far the fill may drift.
  var r = 0, g = 0, b = 0;
  for (final i in q) {
    r += p[i * 4];
    g += p[i * 4 + 1];
    b += p[i * 4 + 2];
  }
  r ~/= q.length;
  g ~/= q.length;
  b ~/= q.length;
  for (var n = 0; n < q.length; n++) {
    final i = q[n], x = i % w;
    void go(int k) {
      if (m[k] == 1) return;
      final a = i * 4, c = k * 4;
      final step = (p[a] - p[c]).abs() + (p[a + 1] - p[c + 1]).abs() + (p[a + 2] - p[c + 2]).abs();
      final far = (r - p[c]).abs() + (g - p[c + 1]).abs() + (b - p[c + 2]).abs();
      if (step < 26 && far < 110) {
        m[k] = 1;
        q.add(k);
      }
    }

    if (x > 0) go(i - 1);
    if (x < w - 1) go(i + 1);
    if (i >= w) go(i - w);
    if (i < w * (h - 1)) go(i + w);
  }
  return m;
}

List<List<Offset>> _link(Uint8List e, int w, int h) {
  final nb = [1, w, -1, -w, w + 1, w - 1, -w - 1, -w + 1];
  int degree(int i) {
    var n = 0;
    for (final d in nb) {
      if (e[i + d] == 1) n++;
    }
    return n;
  }

  Offset pt(int i) => Offset((i % w).toDouble(), (i ~/ w).toDouble());
  final out = <List<Offset>>[];
  List<int> walk(int s) {
    final c = [s];
    e[s] = 0;
    var i = s;
    while (true) {
      var next = -1;
      for (final d in nb) {
        if (e[i + d] == 1) {
          next = i + d;
          break;
        }
      }
      if (next < 0) return c;
      e[next] = 0;
      c.add(next);
      i = next;
    }
  }

  for (var i = 0; i < w; i++) {
    e[i] = e[(h - 1) * w + i] = 0;
  }
  for (var y = 0; y < h; y++) {
    e[y * w] = e[y * w + w - 1] = 0;
  }
  for (final loops in [false, true]) {
    for (var i = w; i < w * (h - 1); i++) {
      if (e[i] == 0 || (!loops && degree(i) != 1)) continue;
      final a = walk(i);
      final b = loops ? walk(i) : const <int>[];
      final ids = [...b.reversed.take(b.length > 1 ? b.length - 1 : 0), ...a];
      final c = [for (final k in ids) pt(k)];
      if (c.length > 8 && (c.first - c.last).distance < 3) c.add(c.first);
      out.add(c);
    }
  }
  return out;
}

/// Joins loose ends to the nearest line so colouring regions do not leak.
void _closeGaps(List<List<Offset>> chains, double reach) {
  for (final c in chains) {
    if (c.length < 6 || c.first == c.last) continue;
    for (final start in [true, false]) {
      final e = start ? c.first : c.last;
      Offset? best;
      var bd = reach;
      for (final o in chains) {
        for (var i = 0; i < o.length; i++) {
          if (identical(o, c) && (start ? i < 12 : i > o.length - 13)) continue;
          final d = (o[i] - e).distance;
          if (d < bd) {
            bd = d;
            best = o[i];
          }
        }
      }
      if (best != null && bd > 0) start ? c.insert(0, best) : c.add(best);
    }
  }
}

List<Offset> _simplify(List<Offset> p, double eps) {
  if (p.length < 3) return p;
  if (p.first == p.last) {
    final m = p.length ~/ 2;
    return [..._simplify(p.sublist(0, m + 1), eps)..removeLast(), ..._simplify(p.sublist(m), eps)];
  }
  final keep = List.filled(p.length, false);
  keep[0] = keep[p.length - 1] = true;
  final st = [(0, p.length - 1)];
  while (st.isNotEmpty) {
    final (a, b) = st.removeLast();
    var bi = -1, bd = eps;
    final d = p[b] - p[a], l = d.distance + 1e-9;
    for (var i = a + 1; i < b; i++) {
      final q = ((p[i].dx - p[a].dx) * d.dy - (p[i].dy - p[a].dy) * d.dx).abs() / l;
      if (q > bd) {
        bd = q;
        bi = i;
      }
    }
    if (bi > 0) {
      keep[bi] = true;
      st
        ..add((a, bi))
        ..add((bi, b));
    }
  }
  return [
    for (var i = 0; i < p.length; i++)
      if (keep[i]) p[i],
  ];
}

List<Offset> _round(List<Offset> p, double smooth) {
  if (smooth < .1 || p.length < 3) return p;
  final closed = p.first == p.last;
  for (var n = 0; n < 2; n++) {
    final q = <Offset>[if (!closed) p.first];
    for (var i = 0; i < p.length - 1; i++) {
      q
        ..add(Offset.lerp(p[i], p[i + 1], .25)!)
        ..add(Offset.lerp(p[i], p[i + 1], .75)!);
    }
    q.add(closed ? q.first : p.last);
    p = q;
  }
  return p;
}

String _svg(List<List<Offset>> chains, int w, int h) {
  if (chains.isEmpty) return '';
  var l = double.infinity, t = double.infinity, r = 0.0, b = 0.0;
  for (final c in chains) {
    for (final p in c) {
      l = math.min(l, p.dx);
      t = math.min(t, p.dy);
      r = math.max(r, p.dx);
      b = math.max(b, p.dy);
    }
  }
  final k = 364 / math.max(1, math.max(r - l, b - t));
  final cx = (l + r) / 2, cy = (t + b) / 2;
  String num1(double v) {
    final s = v.toStringAsFixed(1);
    return s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
  }

  String path(List<Offset> c) {
    final s = StringBuffer();
    double rx = 0, ry = 0;
    for (var i = 0; i < c.length; i++) {
      final x = ((c[i].dx - cx) * k + 200) * 10, y = ((c[i].dy - cy) * k + 200) * 10;
      final qx = x.roundToDouble(), qy = y.roundToDouble();
      if (i == 0) {
        s.write('M${num1(qx / 10)} ${num1(qy / 10)}l');
      } else {
        s.write('${i == 1 ? '' : ' '}${num1((qx - rx) / 10)} ${num1((qy - ry) / 10)}');
      }
      rx = qx;
      ry = qy;
    }
    return s.toString();
  }

  // Long outlines first, small details second: two natural drawing steps.
  final total = chains.fold(0.0, (a, c) => a + _length(c));
  final first = StringBuffer(), second = StringBuffer();
  var run = 0.0;
  for (final c in chains) {
    if (c.length < 2) continue;
    (run < total * .6 ? first : second).write(path(c));
    run += _length(c);
  }
  return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 400 400" fill="none" stroke="#3B2F63" stroke-width="4" stroke-linecap="round" stroke-linejoin="round">'
      '\n<g id="base">\n<path d="$first"/>\n</g>${second.isEmpty ? '' : '\n<g id="details">\n<path d="$second"/>\n</g>'}\n</svg>';
}

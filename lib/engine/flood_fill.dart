import 'dart:math' as math;
import 'dart:typed_data';

class FillJob {
  const FillJob(this.rgba, this.width, this.height, this.x, this.y, this.color, {this.lines, this.tolerance = 60});

  /// What the child sees: paint and lines flattened on white, RGBA.
  final Uint8List rgba;

  /// The line art alone on transparent, RGBA. No fill ever crosses it.
  final Uint8List? lines;
  final int width, height, x, y;

  /// 0xAABBGGRR, i.e. little-endian RGBA bytes.
  final int color;
  final int tolerance;
}

/// Scanline fill of the region around (x, y); a tap on a line counts for the
/// nearest open spot, since small fingers rarely hit an eye exactly. Returns an RGBA layer that is
/// transparent except for the filled area, grown a little so no pale rim is
/// left along the anti-aliased lines. Null when the tap hits nothing fillable.
Uint8List? floodFill(FillJob j) {
  final w = j.width, h = j.height;
  if (j.x < 0 || j.y < 0 || j.x >= w || j.y >= h) return null;
  final p = j.rgba, ink = j.lines;
  bool wall(int i) => ink != null && ink[i * 4 + 3] > 110;
  var start = j.y * w + j.x;
  if (wall(start)) {
    var best = 1 << 30;
    for (var y = math.max(0, j.y - 9); y <= math.min(h - 1, j.y + 9); y++) {
      for (var x = math.max(0, j.x - 9); x <= math.min(w - 1, j.x + 9); x++) {
        final d = (x - j.x) * (x - j.x) + (y - j.y) * (y - j.y);
        if (d < best && !wall(y * w + x)) {
          best = d;
          start = y * w + x;
        }
      }
    }
    if (best == 1 << 30) return null;
  }
  final s = start * 4;
  final r = p[s], g = p[s + 1], b = p[s + 2];
  bool same(int i) {
    if (wall(i)) return false;
    final k = i * 4;
    return (p[k] - r).abs() + (p[k + 1] - g).abs() + (p[k + 2] - b).abs() <= j.tolerance;
  }

  final m = Uint8List(w * h);
  final st = <int>[start];
  while (st.isNotEmpty) {
    var i = st.removeLast();
    if (m[i] == 1) continue;
    final row = i - i % w, end = row + w;
    while (i > row && m[i - 1] == 0 && same(i - 1)) {
      i--;
    }
    var up = false, down = false;
    for (; i < end && m[i] == 0 && same(i); i++) {
      m[i] = 1;
      if (i >= w) {
        final ok = m[i - w] == 0 && same(i - w);
        if (ok && !up) st.add(i - w);
        up = ok;
      }
      if (i < w * (h - 1)) {
        final ok = m[i + w] == 0 && same(i + w);
        if (ok && !down) st.add(i + w);
        down = ok;
      }
    }
  }

  var cur = m;
  for (var n = 0; n < 3; n++) {
    final next = Uint8List.fromList(cur);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final i = y * w + x;
        if (cur[i] == 1) continue;
        if ((x > 0 && cur[i - 1] == 1) || (x < w - 1 && cur[i + 1] == 1) || (y > 0 && cur[i - w] == 1) || (y < h - 1 && cur[i + w] == 1)) next[i] = 1;
      }
    }
    cur = next;
  }
  final out = Uint32List(w * h);
  for (var i = 0; i < out.length; i++) {
    if (cur[i] == 1) out[i] = j.color;
  }
  return out.buffer.asUint8List();
}

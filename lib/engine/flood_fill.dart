import 'dart:typed_data';

class FillJob {
  const FillJob(this.rgba, this.width, this.height, this.x, this.y, this.color, {this.tolerance = 60});

  /// What the child sees: paint and lines flattened on white, RGBA.
  final Uint8List rgba;
  final int width, height, x, y;

  /// 0xAABBGGRR, i.e. little-endian RGBA bytes.
  final int color;
  final int tolerance;
}

/// Scanline fill of the region around (x, y). Returns an RGBA layer that is
/// transparent except for the filled area, grown a little so no pale rim is
/// left along the anti-aliased lines. Null when the tap hits nothing fillable.
Uint8List? floodFill(FillJob j) {
  final w = j.width, h = j.height;
  if (j.x < 0 || j.y < 0 || j.x >= w || j.y >= h) return null;
  final p = j.rgba, s = (j.y * w + j.x) * 4;
  final r = p[s], g = p[s + 1], b = p[s + 2];
  // Tapping a dark outline should not flood every line of the drawing.
  if (r + g + b < 330 && (r - g).abs() < 60 && b - r < 75) return null;
  bool same(int i) {
    final k = i * 4;
    return (p[k] - r).abs() + (p[k + 1] - g).abs() + (p[k + 2] - b).abs() <= j.tolerance;
  }

  final m = Uint8List(w * h);
  final st = <int>[j.y * w + j.x];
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

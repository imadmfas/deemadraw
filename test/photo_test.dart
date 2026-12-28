import 'dart:math' as math;
import 'dart:typed_data';

import 'package:deemadraw/engine/drawing.dart';
import 'package:deemadraw/engine/flood_fill.dart';
import 'package:deemadraw/engine/line_tracer.dart';
import 'package:deemadraw/engine/photo_tools.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

img.Image photo() {
  final im = img.Image(width: 640, height: 480)..clear(img.ColorRgb8(210, 225, 235));
  img.fillCircle(im, x: 320, y: 240, radius: 150, color: img.ColorRgb8(230, 120, 60));
  img.fillCircle(im, x: 270, y: 200, radius: 24, color: img.ColorRgb8(40, 40, 60));
  img.fillCircle(im, x: 370, y: 200, radius: 24, color: img.ColorRgb8(40, 40, 60));
  final r = math.Random(4);
  for (final p in im) {
    final d = r.nextInt(17) - 8;
    p.setRgb((p.r + d).clamp(0, 255), (p.g + d).clamp(0, 255), (p.b + d).clamp(0, 255));
  }
  return im;
}

void main() {
  test('a photo becomes clean, few, closed vector lines', () {
    final (rgba, w, h) = decodeForTracing(img.encodeJpg(photo()))!;
    for (final o in const [TraceOptions(), TraceOptions(removeBackground: true), TraceOptions(coloring: true, detail: .2), TraceOptions(detail: 1, threshold: 1, smooth: 0)]) {
      final art = DrawingArt.parse(traceLines(TraceJob(rgba, w, h, o)));
      expect(art.steps, isNotEmpty);
      final b = art.steps.map((s) => s.strokes.getBounds()).reduce((a, b) => a.expandToInclude(b));
      expect(b.longestSide, closeTo(364, 8));
      if (o.threshold == .5) expect(art.steps.fold(0, (a, s) => a + s.strokes.computeMetrics().length), lessThan(12));
    }
  });

  test('a blank photo gives an empty result, not a crash', () {
    final blank = img.Image(width: 200, height: 200)..clear(img.ColorRgb8(255, 255, 255));
    final (rgba, w, h) = decodeForTracing(img.encodePng(blank))!;
    expect(traceLines(TraceJob(rgba, w, h, const TraceOptions())), '');
    expect(decodeForTracing(Uint8List.fromList([1, 2, 3])), isNull);
  });

  test('finished photos are straightened to the sheet', () {
    final im = img.Image(width: 1200, height: 900)..clear(img.ColorRgb8(90, 60, 40));
    img.fillPolygon(im, vertices: [img.Point(400, 100), img.Point(820, 130), img.Point(900, 800), img.Point(300, 780)], color: img.ColorRgb8(240, 240, 238));
    final f = finishPhoto(img.encodeJpg(im))!;
    final page = img.decodeJpg(f.page!)!;
    expect(page.height / page.width, closeTo(math.sqrt2, .01));
    for (final (x, y) in [(20, 20), (page.width - 20, 20), (20, page.height - 20), (page.width - 20, page.height - 20)]) {
      expect(page.getPixel(x, y).r, greaterThan(200));
    }
    final plain = img.Image(width: 300, height: 300)..clear(img.ColorRgb8(90, 60, 40));
    expect(finishPhoto(img.encodeJpg(plain))!.page, isNull);
  });

  test('flood fill stays inside closed lines, even over dark paint', () {
    const w = 100, h = 100;
    final p = Uint8List(w * h * 4)..fillRange(0, w * h * 4, 255);
    final lines = Uint8List(w * h * 4);
    void dark(int x, int y) {
      p.setAll((y * w + x) * 4, [59, 47, 99, 255]);
      lines[(y * w + x) * 4 + 3] = 255;
    }

    for (var i = 20; i < 80; i++) {
      for (var t = 0; t < 4; t++) {
        dark(i, 20 + t);
        dark(i, 76 + t);
        dark(20 + t, i);
        dark(76 + t, i);
      }
    }
    final out = floodFill(FillJob(p, w, h, 50, 50, 0xFF0000FF, lines: lines))!;
    bool on(int x, int y, [Uint8List? o]) => (o ?? out)[(y * w + x) * 4 + 3] == 255;
    expect(on(50, 50), isTrue);
    expect(on(25, 25), isTrue);
    expect(on(10, 10), isFalse);
    // A tap on the line fills the nearest side of it.
    expect(on(50, 50, floodFill(FillJob(p, w, h, 23, 50, 0xFF0000FF, lines: lines))), isTrue);
    // Paint as dark as the lines can still be replaced, and stays inside.
    for (var y = 24; y < 76; y++) {
      for (var x = 24; x < 76; x++) {
        p.setAll((y * w + x) * 4, [59, 47, 99, 255]);
      }
    }
    final again = floodFill(FillJob(p, w, h, 50, 50, 0xFF00FFFF, lines: lines))!;
    expect(on(50, 50, again), isTrue);
    expect(on(10, 10, again), isFalse);
    expect(floodFill(FillJob(p, w, h, -1, 50, 0xFF0000FF)), isNull);
  });
}

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:deemadraw/engine/homography.dart';
import 'package:deemadraw/engine/paper_detector.dart';
import 'package:deemadraw/engine/paper_tracker.dart';
import 'package:deemadraw/engine/trace_transform.dart';
import 'package:flutter_test/flutter_test.dart';

/// Synthetic desk photo: textured dark table, uneven light, noise, a sheet
/// with pencil lines and optionally a hand across one edge.
LumaFrame scene(List<Offset> quad, {int w = 1280, int h = 720, bool hand = false, double noise = 8, int table = 90, int turns = 0}) {
  final rnd = math.Random(7);
  final b = Uint8List(w * h);
  final h2p = Homography.fromQuads([for (final q in quad) Offset(q.dx * w, q.dy * h)],
      const [Offset(0, 0), Offset(1, 0), Offset(1, 1), Offset(0, 1)])!;
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final p = h2p.apply(Offset(x + .5, y + .5));
      final inside = p.dx > 0 && p.dx < 1 && p.dy > 0 && p.dy < 1;
      final light = .78 + .22 * x / w;
      var v = inside ? 225.0 : table + 14 * math.sin(x * .05 + math.sin(y * .01) * 3);
      if (inside && ((p - const Offset(.5, .5)).distance - .25).abs() < .006) v = 70;
      if (hand && math.pow((x - quad[2].dx * w) / 170, 2) + math.pow((y - (quad[1].dy + quad[2].dy) / 2 * h) / 60, 2) < 1) v = 150;
      b[y * w + x] = (v * light + (rnd.nextDouble() - .5) * noise * 2).clamp(0, 255).toInt();
    }
  }
  return LumaFrame(b, w, h, w, quarterTurns: turns);
}

double worst(List<Offset> a, List<Offset> b) =>
    [for (var i = 0; i < 4; i++) (a[i] - b[i]).distance].reduce(math.max);

const flat = [Offset(.25, .1), Offset(.75, .1), Offset(.75, .9), Offset(.25, .9)];
const tilted = [Offset(.32, .15), Offset(.70, .18), Offset(.82, .88), Offset(.18, .84)];

void main() {
  group('homography', () {
    test('maps corners exactly and inverts', () {
      final a = Homography.fromQuads(flat, tilted)!, b = Homography.fromQuads(tilted, flat)!;
      for (var i = 0; i < 4; i++) {
        expect((a.apply(flat[i]) - tilted[i]).distance, lessThan(1e-9));
      }
      const p = Offset(.4, .6);
      expect((b.apply(a.apply(p)) - p).distance, lessThan(1e-9));
    });
    test('degenerate quads give null', () {
      expect(Homography.fromQuads(List.filled(4, Offset.zero), flat), isNull);
    });
  });

  group('paper detection', () {
    for (final (name, quad) in [('flat', flat), ('tilted', tilted)]) {
      test('$name sheet within 0.4% of frame', () {
        final r = PaperDetector.detect(scene(quad));
        expect(r, isNotNull);
        expect(worst(r!, quad), lessThan(.004));
      });
    }
    test('a hand over one edge does not move the corners', () {
      final r = PaperDetector.detect(scene(tilted, hand: true));
      expect(r, isNotNull);
      expect(worst(r!, tilted), lessThan(.008));
    });
    test('noisy, low-contrast table', () {
      final r = PaperDetector.detect(scene(tilted, noise: 22, table: 130));
      expect(r, isNotNull);
      expect(worst(r!, tilted), lessThan(.01));
    });
    test('sensor rotation is undone', () {
      final r = PaperDetector.detect(scene(flat, turns: 1))!;
      expect(worst(r, const [Offset(.1, .25), Offset(.9, .25), Offset(.9, .75), Offset(.1, .75)]), lessThan(.004));
    });
    test('no paper -> null', () {
      final rnd = math.Random(1);
      final b = Uint8List.fromList(List.generate(640 * 480, (_) => 100 + rnd.nextInt(30)));
      expect(PaperDetector.detect(LumaFrame(b, 640, 480, 640)), isNull);
    });
    test('sheet running out of the frame -> null', () {
      expect(PaperDetector.detect(scene(const [Offset(-.2, .1), Offset(.6, .1), Offset(.6, .9), Offset(-.2, .9)])), isNull);
    });
    test('fast enough for live tracking', () {
      final s = scene(tilted);
      final sw = Stopwatch()..start();
      for (var i = 0; i < 10; i++) {
        PaperDetector.detect(s);
      }
      expect(sw.elapsedMilliseconds / 10, lessThan(120));
    });
  });

  group('tracker', () {
    test('damps jitter', () {
      final t = PaperTracker()..reset(flat);
      final rnd = math.Random(3);
      for (var i = 0; i < 200; i++) {
        t.update([for (final p in flat) p + Offset(rnd.nextDouble() - .5, rnd.nextDouble() - .5) * .004]);
      }
      expect(worst(t.corners!, flat), lessThan(.001));
    });
    test('ignores one wild frame, accepts a lasting move', () {
      final t = PaperTracker()..reset(flat);
      final moved = [for (final p in flat) p + const Offset(.1, 0)];
      t.update(moved);
      expect(t.corners, flat);
      t.update(moved);
      t.update(moved);
      expect(worst(t.corners!, moved), lessThan(1e-9));
    });
    test('holds the pose when the paper is hidden', () {
      final t = PaperTracker()..reset(flat);
      for (var i = 0; i < 50; i++) {
        t.update(null);
      }
      expect(t.corners, flat);
    });
    test('never relabels corners while turning', () {
      final t = PaperTracker()..reset(flat);
      t.update([flat[1], flat[2], flat[3], flat[0]]);
      expect(worst(t.corners!, flat), lessThan(1e-9));
    });
  });

  group('transform', () {
    const area = Size(390, 700), d = Size(400, 400);
    Offset at(TraceTransform t, Offset p) {
      final m = t.matrix(d, area);
      return Offset(m[0] * p.dx + m[4] * p.dy + m[12], m[1] * p.dx + m[5] * p.dy + m[13]);
    }

    test('starts centred', () => expect((at(const TraceTransform(), const Offset(200, 200)) - area.center(Offset.zero)).distance, lessThan(1e-9)));
    test('the point under the fingers stays under them', () {
      const start = TraceTransform(offset: Offset(.1, -.05), rotation: .3, scale: 1.2);
      const f0 = Offset(150, 300), f1 = Offset(180, 330);
      final inv = Homography.fromQuads([for (final p in _sq) at(start, p)], _sq)!;
      final grabbed = inv.apply(f0);
      final end = start.gesture(area: area, startFocal: f0, focal: f1, scaleBy: 1.5, rotateBy: .4);
      expect((at(end, grabbed) - f1).distance, lessThan(1e-6));
    });
    test('scale is clamped', () {
      expect(const TraceTransform().copyWith(scale: 99).scale, TraceTransform.maxScale);
      expect(const TraceTransform().copyWith(scale: 0).scale, TraceTransform.minScale);
    });
    test('flips mirror around the centre', () {
      final a = at(const TraceTransform(), const Offset(100, 200)), b = at(const TraceTransform(flipH: true), const Offset(300, 200));
      expect((a - b).distance, lessThan(1e-9));
    });
    test('A4 is recognised in perspective', () {
      expect(paperAspect(const [Offset(0, 0), Offset(210, 0), Offset(220, 280), Offset(-10, 280)]), closeTo(1 / math.sqrt2, 1e-9));
    });
    test('preview mapping round-trips', () {
      final m = PreviewMapper(const Size(720, 1280), area);
      expect((m.toImage(m.toView(const Offset(.2, .7))) - const Offset(.2, .7)).distance, lessThan(1e-12));
    });
  });
}

const _sq = [Offset(0, 0), Offset(400, 0), Offset(400, 400), Offset(0, 400)];

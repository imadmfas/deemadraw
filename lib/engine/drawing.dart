import 'dart:ui';

/// Catalogue entry of a drawing. Custom ones carry their own [svg].
class DrawingInfo {
  const DrawingInfo({required this.id, required this.ar, required this.en, required this.cat, required this.level, required this.steps, this.unlock, this.svg});
  final String id, ar, en, cat;
  final int level, steps;
  final int? unlock;
  final String? svg;

  String get asset => 'assets/drawings/$cat/$id.svg';

  static DrawingInfo fromJson(Map j) => DrawingInfo(
      id: j['id'], ar: j['ar'], en: j['en'], cat: j['cat'], level: j['level'], steps: j['steps'], unlock: j['unlock'], svg: j['svg']);
  Map<String, dynamic> toJson() => {'id': id, 'ar': ar, 'en': en, 'cat': cat, 'level': level, 'steps': steps, 'unlock': ?unlock, 'svg': ?svg};
}

class DrawingStep {
  DrawingStep(this.key, this.strokes, this.fills);
  final String key;
  final Path strokes, fills;
}

/// Parsed line art, ready to paint at any size.
class DrawingArt {
  DrawingArt(this.steps);
  final List<DrawingStep> steps;
  static const size = Size(400, 400);

  static final _group = RegExp(r'<g id="(\w+)">(.*?)</g>', dotAll: true);
  static final _path = RegExp(r'<path( class="f")?[^>]*? d="([^"]*)"');

  static DrawingArt parse(String svg) {
    final steps = <DrawingStep>[];
    for (final g in _group.allMatches(svg)) {
      final s = Path(), f = Path()..fillType = PathFillType.evenOdd;
      for (final p in _path.allMatches(g[2]!)) {
        appendPath(p[1] == null ? s : f, p[2]!);
      }
      steps.add(DrawingStep(g[1]!, s, f));
    }
    return DrawingArt(steps);
  }

  /// Reads the compact subset our generator writes: M, l and z.
  static void appendPath(Path out, String d) {
    var i = 0, x = 0.0, y = 0.0, cmd = 0;
    double number() {
      while (i < d.length && (d.codeUnitAt(i) == 32 || d.codeUnitAt(i) == 44)) {
        i++;
      }
      final a = i;
      if (d.codeUnitAt(i) == 45) i++;
      while (i < d.length) {
        final c = d.codeUnitAt(i);
        if (c != 46 && (c < 48 || c > 57)) break;
        i++;
      }
      return double.parse(d.substring(a, i));
    }

    while (i < d.length) {
      final c = d.codeUnitAt(i);
      if (c == 77 || c == 108) {
        cmd = c;
        i++;
      } else if (c == 122) {
        out.close();
        i++;
        continue;
      } else if (c == 32) {
        i++;
        continue;
      }
      final a = number(), b = number();
      if (cmd == 77) {
        x = a;
        y = b;
        out.moveTo(x, y);
      } else {
        x += a;
        y += b;
        out.lineTo(x, y);
      }
    }
  }
}

import 'dart:ui';

/// Steadies per-frame detections into a corner set fit for drawing on.
/// Tiny jitter is damped, slow motion followed, and sudden jumps are accepted
/// only after several agreeing frames. Missed frames hold the last pose.
class PaperTracker {
  List<Offset>? corners;
  List<Offset>? _candidate;
  int _agree = 0;
  int missed = 0;

  static const jitter = .004, jump = .06, needed = 3;

  void reset([List<Offset>? to]) {
    corners = to;
    _candidate = null;
    _agree = 0;
    missed = 0;
  }

  bool update(List<Offset>? seen) {
    if (seen == null) {
      missed++;
      return false;
    }
    missed = 0;
    final cur = corners;
    if (cur == null) return _propose(seen);
    final q = _align(seen, cur);
    final d = _dist(q, cur);
    if (d > jump) return _propose(q);
    _candidate = null;
    _agree = 0;
    final a = d < jitter ? .08 : (.2 + .5 * ((d - jitter) / (jump - jitter)));
    corners = [for (var i = 0; i < 4; i++) Offset.lerp(cur[i], q[i], a)!];
    return true;
  }

  bool _propose(List<Offset> q) {
    final c = _candidate;
    _agree = c != null && _dist(q, c) < jump / 2 ? _agree + 1 : 1;
    _candidate = q;
    if (_agree < needed) return false;
    corners = q;
    _candidate = null;
    _agree = 0;
    return true;
  }

  static double _dist(List<Offset> a, List<Offset> b) {
    var m = 0.0;
    for (var i = 0; i < 4; i++) {
      final d = (a[i] - b[i]).distance;
      if (d > m) m = d;
    }
    return m;
  }

  /// Picks the corner numbering closest to the previous one, so the drawing
  /// never flips by 90 degrees while the phone turns.
  static List<Offset> _align(List<Offset> q, List<Offset> ref) {
    var best = q;
    var bd = double.infinity;
    for (var s = 0; s < 4; s++) {
      final r = [for (var i = 0; i < 4; i++) q[(i + s) % 4]];
      final d = _dist(r, ref);
      if (d < bd) {
        bd = d;
        best = r;
      }
    }
    return best;
  }
}

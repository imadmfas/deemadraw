import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../core/audio.dart';
import '../core/i18n.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../engine/drawing.dart';
import '../engine/flood_fill.dart';
import '../engine/library.dart';
import '../engine/trace_painter.dart';
import '../widgets/common.dart';
import '../widgets/session.dart';

enum Brush { pencil, marker, water, eraser, fill }

const paintColors = [
  Color(0xFFE53E51), Color(0xFFF472B6), Color(0xFFFB923C), Color(0xFFFCD34D), Color(0xFF84CC16), Color(0xFF16A34A), Color(0xFF6EE7B7), Color(0xFF38BDF8), //
  Color(0xFF2563EB), Color(0xFF8B5CF6), Color(0xFFB45309), Color(0xFFFFD9BF), Color(0xFF8D5B3E), Color(0xFF9CA3AF), Color(0xFF1F2937), Color(0xFFFFFFFF),
];

class _Dab {
  const _Dab(this.p, this.w);
  final Offset p;
  final double w;
}

/// Paint on screen, on a blank page or inside a drawing. Paint is a bitmap;
/// the line art stays a separate vector layer that no brush can damage.
class ColorScreen extends StatefulWidget {
  const ColorScreen({super.key, this.info});
  final DrawingInfo? info;
  @override
  State<ColorScreen> createState() => ColorScreenState();
}

class ColorScreenState extends State<ColorScreen> with DrawingSession {
  static const px = 1200.0;
  DrawingArt? _art;
  ui.Image? paint;
  final undo = <ui.Image?>[], redo = <ui.Image?>[];
  final _stroke = <_Dab>[];
  final _live = ValueNotifier(0);
  Brush brush = Brush.marker;
  Color color = paintColors[0];
  double _size = 26;
  bool _busy = false, _dirty = false, _stylus = false;
  int? _pointer;

  /// A drawing's paint is kept as the child works, so nothing is ever lost.
  bool get _keeps => widget.info != null;
  bool _unsaved = false;
  Timer? _later;
  Future<void> _saving = Future.value();
  late final AppLifecycleListener _hide;

  @override
  void initState() {
    super.initState();
    final i = widget.info;
    if (i != null) {
      brush = Brush.fill;
      library.art(i).then((a) {
        if (mounted) setState(() => _art = a);
      });
      _resume(i);
    }
    _hide = AppLifecycleListener(onHide: _keep);
  }

  Future<void> _resume(DrawingInfo i) async {
    if (!store.colored.containsKey(i.id)) {
      sound.say('color');
      return;
    }
    _busy = true;
    try {
      final png = await store.coloring(i.id);
      if (png == null) return;
      final codec = await ui.instantiateImageCodec(png);
      final im = (await codec.getNextFrame()).image;
      codec.dispose();
      mounted ? paint = im : im.dispose();
    } catch (e) {
      debugPrint('resume colouring: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _changed() {
    _dirty = _unsaved = true;
    _later?.cancel();
    if (_keeps) _later = Timer(const Duration(milliseconds: 1500), _keep);
  }

  void _keep() {
    _later?.cancel();
    if (!_keeps || !_unsaved) return;
    _unsaved = false;
    final id = widget.info!.id, im = paint?.clone();
    _saving = _saving.then((_) async {
      try {
        await store.saveColoring(id, im == null ? null : (await im.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
      } catch (e) {
        debugPrint('keep colouring: $e');
      } finally {
        im?.dispose();
      }
    });
  }

  @override
  void dispose() {
    _keep();
    _hide.dispose();
    for (final im in {paint, ...undo, ...redo}) {
      im?.dispose();
    }
    _live.dispose();
    super.dispose();
  }

  // ---- painting ------------------------------------------------------------
  void _down(PointerDownEvent e, double k) {
    if (_busy || _pointer != null) return;
    if (e.kind == PointerDeviceKind.stylus) _stylus = true;
    // Once a pencil is in use, a resting palm must not paint.
    if (_stylus && e.kind == PointerDeviceKind.touch) return;
    if (brush == Brush.fill) {
      _fill(e.localPosition / k);
      return;
    }
    _pointer = e.pointer;
    _stroke
      ..clear()
      ..add(_dab(e, k));
    _live.value++;
  }

  void _move(PointerMoveEvent e, double k) {
    if (e.pointer != _pointer) return;
    final d = _dab(e, k);
    if ((d.p - _stroke.last.p).distance < 1.5) return;
    _stroke.add(d);
    _live.value++;
  }

  _Dab _dab(PointerEvent e, double k) {
    var w = _size;
    final pen = e.kind == PointerDeviceKind.stylus || e.kind == PointerDeviceKind.invertedStylus;
    if (pen && e.pressureMax > e.pressureMin) w *= .35 + 1.1 * (e.pressure - e.pressureMin) / (e.pressureMax - e.pressureMin);
    return _Dab(e.localPosition / k, w);
  }

  void _up(PointerEvent e) {
    if (e.pointer != _pointer) return;
    _pointer = null;
    if (e is PointerCancelEvent) {
      _stroke.clear();
      _live.value++;
      return;
    }
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    if (paint != null) c.drawImage(paint!, Offset.zero, Paint());
    _drawStroke(c, _stroke, brush, color);
    final pic = rec.endRecording();
    final im = pic.toImageSync(px.toInt(), px.toInt());
    pic.dispose();
    _stroke.clear();
    commit(im);
  }

  static void _drawStroke(Canvas c, List<_Dab> s, Brush b, Color color) {
    if (s.isEmpty) return;
    final p = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke
      ..color = color;
    void run(double k, {Offset shift = Offset.zero}) {
      if (s.length == 1) {
        c.drawCircle(
          s[0].p + shift,
          s[0].w * k / 2,
          Paint()
            ..color = p.color
            ..blendMode = p.blendMode
            ..maskFilter = p.maskFilter,
        );
        return;
      }
      final even = s.every((d) => d.w == s[0].w);
      if (even) {
        final path = Path()..moveTo(s[0].p.dx + shift.dx, s[0].p.dy + shift.dy);
        for (var i = 1; i < s.length - 1; i++) {
          final a = s[i].p + shift, m = (s[i].p + s[i + 1].p) / 2 + shift;
          path.quadraticBezierTo(a.dx, a.dy, m.dx, m.dy);
        }
        path.lineTo(s.last.p.dx + shift.dx, s.last.p.dy + shift.dy);
        c.drawPath(path, p..strokeWidth = s[0].w * k);
      } else {
        for (var i = 1; i < s.length; i++) {
          c.drawLine(s[i - 1].p + shift, s[i].p + shift, p..strokeWidth = (s[i - 1].w + s[i].w) / 2 * k);
        }
      }
    }

    switch (b) {
      case Brush.marker:
        run(1);
      case Brush.eraser:
        p.blendMode = BlendMode.clear;
        run(1.3);
      case Brush.pencil:
        // Thin grainy core: several faint offset passes.
        c.saveLayer(null, Paint()..color = const Color(0xE6000000));
        p.color = color.withValues(alpha: .5);
        for (final o in const [Offset.zero, Offset(1.6, .8), Offset(-1.2, 1.4), Offset(.6, -1.7)]) {
          run(.28, shift: o);
        }
        c.restore();
      case Brush.water:
        c.saveLayer(null, Paint()..color = const Color(0x73000000));
        run(1.7);
        p.color = color.withValues(alpha: .6);
        p.maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
        run(2);
        c.restore();
      case Brush.fill:
        break;
    }
  }

  void commit(ui.Image? next) {
    setState(() {
      undo.add(paint);
      if (undo.length > (kIsWeb ? 10 : 20)) undo.removeAt(0)?.dispose();
      for (final r in redo) {
        r?.dispose();
      }
      redo.clear();
      paint = next;
      _changed();
    });
  }

  void _undo() => setState(() {
    redo.add(paint);
    paint = undo.removeLast();
    _changed();
  });
  void _redo() => setState(() {
    undo.add(paint);
    paint = redo.removeLast();
    _changed();
  });

  Future<ui.Image> flatten({int size = 1200}) async {
    final rec = ui.PictureRecorder();
    final c = Canvas(rec)
      ..drawColor(Colors.white, BlendMode.src)
      ..scale(size / px);
    if (paint != null) c.drawImage(paint!, Offset.zero, Paint()..filterQuality = FilterQuality.medium);
    if (_art != null) TracePainter(art: _art!, width: 4).paint(c, const Size.square(px));
    final pic = rec.endRecording();
    final im = await pic.toImage(size, size);
    pic.dispose();
    return im;
  }

  Future<void> _fill(Offset at) async {
    setState(() => _busy = true);
    try {
      // Fill on a half-size copy: four times faster and just as clean.
      const half = 600;
      final flat = await flatten(size: half);
      final data = (await flat.toByteData())!.buffer.asUint8List();
      flat.dispose();
      Uint8List? lines;
      if (_art != null) {
        final r = ui.PictureRecorder();
        TracePainter(art: _art!, width: 4).paint(Canvas(r), const Size(600, 600));
        final p = r.endRecording(), im = await p.toImage(half, half);
        p.dispose();
        lines = (await im.toByteData())!.buffer.asUint8List();
        im.dispose();
      }
      final v = color.toARGB32();
      final abgr = 0xFF000000 | (v & 0xFF) << 16 | (v & 0xFF00) | (v >> 16 & 0xFF);
      final out = await compute(floodFill, FillJob(data, half, half, at.dx ~/ 2, at.dy ~/ 2, abgr, lines: lines));
      if (out == null || !mounted) return;
      final done = Completer<ui.Image>();
      ui.decodeImageFromPixels(out, half, half, ui.PixelFormat.rgba8888, done.complete);
      final patch = await done.future;
      final rec = ui.PictureRecorder();
      final c = Canvas(rec);
      if (paint != null) c.drawImage(paint!, Offset.zero, Paint());
      c.drawImageRect(patch, const Rect.fromLTWH(0, 0, 600, 600), const Rect.fromLTWH(0, 0, px, px), Paint()..filterQuality = FilterQuality.medium);
      final pic = rec.endRecording();
      final im = pic.toImageSync(px.toInt(), px.toInt());
      pic.dispose();
      patch.dispose();
      sound.fx('pop');
      commit(im);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      final im = await flatten();
      final png = (await im.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
      im.dispose();
      final i = widget.info;
      await store.addArtwork(png, i == null ? t('لوحتي الحرة', 'My free painting') : t(i.ar, i.en), 'digital');
      if (!mounted) return;
      _dirty = false;
      sound.fx('star');
      sound.praise();
      toast(context, t('حُفظت لوحتك في الألبوم', 'Your painting is in the album'));
    } catch (e) {
      debugPrint('save painting: $e');
      if (mounted) toast(context, t('تعذر حفظ اللوحة', 'Could not save the painting'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // ---- UI --------------------------------------------------------------------
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _keeps || !_dirty,
    onPopInvokedWithResult: (did, _) async {
      if (did) return;
      final leave = await confirm(
        context,
        t('الخروج دون حفظ؟', 'Leave without saving?'),
        t('ستضيع الألوان التي وضعتها.', 'Your colours will be lost.'),
        t('خروج', 'Leave'),
        color: Colors.red.shade600,
      );
      if (leave && context.mounted) {
        _dirty = false;
        setState(() {});
        WidgetsBinding.instance.addPostFrameCallback((_) => context.mounted ? Navigator.pop(context) : null);
      }
    },
    child: Scaffold(
      appBar: AppBar(
        title: Text(widget.info == null ? t('لوحة حرة', 'Free painting') : t(widget.info!.ar, widget.info!.en)),
        actions: [
          IconButton(tooltip: t('تراجع', 'Undo'), icon: const Icon(Icons.undo_rounded), onPressed: undo.isEmpty || _busy ? null : _undo),
          IconButton(tooltip: t('إعادة', 'Redo'), icon: const Icon(Icons.redo_rounded), onPressed: redo.isEmpty || _busy ? null : _redo),
          IconButton(tooltip: t('مسح الكل', 'Clear all'), icon: const Icon(Icons.layers_clear_rounded), onPressed: paint == null || _busy ? null : () => commit(null)),
          IconButton(
            tooltip: t('حفظ', 'Save'),
            icon: const Icon(Icons.save_rounded, color: Color(0xFFDB2777), size: 28),
            onPressed: _busy ? null : _save,
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (_, box) {
            final wide = box.maxWidth > box.maxHeight;
            final board = Center(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: AspectRatio(aspectRatio: 1, child: _board()),
              ),
            );
            return wide
                ? Row(
                    children: [
                      Expanded(child: board),
                      SizedBox(
                        width: math.min(320, box.maxWidth * .4),
                        child: Center(
                          child: SingleChildScrollView(padding: const EdgeInsets.all(12), child: _tools(box.maxHeight > 560)),
                        ),
                      ),
                    ],
                  )
                : Column(
                    children: [
                      Expanded(child: board),
                      Padding(padding: const EdgeInsets.fromLTRB(12, 0, 12, 12), child: _tools(box.maxWidth > 560)),
                    ],
                  );
          },
        ),
      ),
    ),
  );

  Widget _board() => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: C.line, width: 2),
    ),
    clipBehavior: Clip.antiAlias,
    child: LayoutBuilder(
      builder: (_, b) {
        final k = b.maxWidth / px;
        return Listener(
          key: const Key('board'),
          behavior: HitTestBehavior.opaque,
          onPointerDown: (e) => _down(e, k),
          onPointerMove: (e) => _move(e, k),
          onPointerUp: _up,
          onPointerCancel: _up,
          child: Stack(
            fit: StackFit.expand,
            children: [
              RepaintBoundary(child: CustomPaint(painter: _PaintLayer(paint, _stroke, brush, color, _live))),
              if (_art != null)
                IgnorePointer(
                  child: RepaintBoundary(
                    child: CustomPaint(painter: TracePainter(art: _art!, width: 4)),
                  ),
                ),
              if (_busy) const Center(child: CircularProgressIndicator()),
            ],
          ),
        );
      },
    ),
  );

  Widget _tools(bool roomy) {
    final dot = roomy ? 60.0 : 36.0;
    Widget b(Brush x, IconData i, String l) => RoundIcon(i, label: l, active: brush == x, size: 50, onTap: () => setState(() => brush = x));
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            b(Brush.fill, Icons.format_color_fill_rounded, t('تعبئة', 'Fill')),
            b(Brush.marker, Icons.brush_rounded, t('قلم تلوين', 'Marker')),
            b(Brush.pencil, Icons.edit_rounded, t('قلم رصاص', 'Pencil')),
            b(Brush.water, Icons.water_drop_rounded, t('فرشاة مائية', 'Watercolour')),
            b(Brush.eraser, Icons.auto_fix_normal_rounded, t('ممحاة', 'Eraser')),
          ],
        ),
        if (brush != Brush.fill)
          Row(
            children: [
              const Icon(Icons.circle, size: 8, color: C.soft),
              Expanded(
                child: Slider(value: _size, min: 6, max: 90, onChanged: (v) => setState(() => _size = v)),
              ),
              const Icon(Icons.circle, size: 22, color: C.soft),
            ],
          )
        else
          const SizedBox(height: 10),
        // Even rows of eight, or of four beside the page.
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 8 * (dot + 7)),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 7,
            runSpacing: 7,
            children: [
              for (final c in paintColors)
                Press(
                  label: t('لون', 'Colour'),
                  onTap: () => setState(() {
                    color = c;
                    if (brush == Brush.eraser) brush = Brush.marker;
                  }),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: dot,
                    height: dot,
                    decoration: BoxDecoration(
                      color: c,
                      shape: BoxShape.circle,
                      border: Border.all(color: color == c ? C.deep : C.line, width: color == c ? 4 : 2),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PaintLayer extends CustomPainter {
  _PaintLayer(this.image, this.stroke, this.brush, this.color, Listenable live) : super(repaint: live);
  final ui.Image? image;
  final List<_Dab> stroke;
  final Brush brush;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / ColorScreenState.px);
    const page = Rect.fromLTWH(0, 0, ColorScreenState.px, ColorScreenState.px);
    canvas.clipRect(page);
    canvas.saveLayer(page, Paint());
    if (image != null) canvas.drawImage(image!, Offset.zero, Paint()..filterQuality = FilterQuality.medium);
    ColorScreenState._drawStroke(canvas, stroke, brush, color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PaintLayer o) => o.image != image || o.brush != brush || o.color != color;
}

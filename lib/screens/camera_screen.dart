import 'dart:async';

import 'package:app_settings/app_settings.dart';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/audio.dart';
import '../core/i18n.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../engine/drawing.dart';
import '../engine/library.dart';
import '../engine/paper_camera.dart';
import '../engine/paper_tracker.dart';
import '../engine/trace_painter.dart';
import '../engine/trace_transform.dart';
import '../widgets/common.dart';
import '../widgets/session.dart';
import 'finish_screen.dart';

enum _Tool { opacity, color, width, turn, light }

const lineColors = [Color(0xFFE11D74), Color(0xFF6D28D9), Color(0xFF0369A1), Color(0xFF047857), Color(0xFFEA580C), Color(0xFF111827), Color(0xFFDC2626), Color(0xFFFFFFFF)];

/// Trace a drawing on real paper: live camera behind, adjustable line art on
/// top. Locked art never moves; it is fixed to the screen, or to the sheet
/// itself when paper tracking is on.
class CameraScreen extends StatefulWidget {
  const CameraScreen(this.info, {super.key, this.steps = false, this.daily = false, this.camera});
  final DrawingInfo info;
  final bool steps, daily;

  /// Injected by tests.
  final PaperCamera? camera;
  @override
  State<CameraScreen> createState() => CameraScreenState();
}

class CameraScreenState extends State<CameraScreen> with DrawingSession {
  late final PaperCamera cam = widget.camera ?? PaperCamera();
  late final AppLifecycleListener _cycle;
  final tracker = PaperTracker();
  DrawingArt? _art;

  var transform = const TraceTransform();
  bool locked = false, _hidden = false, _chrome = true, _open = true, _light = false;
  bool _tracking = false, _searching = false, _editing = false, _saving = false;
  _Tool? _tool = _Tool.opacity;
  double _opacity = .7, _width = 4;
  Color _color = lineColors[0];
  int? _step;

  TraceTransform? _g0;
  Offset _f0 = Offset.zero;
  Orientation? _orientation;
  Timer? _giveUp;

  @override
  void initState() {
    super.initState();
    if (widget.steps) _step = 0;
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    library.art(widget.info).then((a) {
      if (mounted) setState(() => _art = a);
    });
    cam.addListener(_changed);
    cam.start(hd: store.hdCamera).then((_) {
      if (mounted && cam.ready) _step == null ? sound.say('paper') : _sayStep();
    });
    // Hidden, not merely inactive: a permission dialog must not restart us.
    _cycle = AppLifecycleListener(
      onHide: cam.stop,
      onShow: () {
        if (!_light) cam.start(hd: store.hdCamera);
      },
    );
  }

  @override
  void dispose() {
    _giveUp?.cancel();
    _cycle.dispose();
    cam.removeListener(_changed);
    if (widget.camera == null) cam.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    sound.hush();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  // ---- geometry ----------------------------------------------------------
  PreviewMapper _mapper(Size view) => PreviewMapper(cam.imageSize ?? view, view);

  PaperPlane? _plane(Size view) {
    final c = tracker.corners;
    if (c == null) return null;
    final m = _mapper(view);
    return PaperPlane.fromCorners([for (final p in c) m.toView(p)]);
  }

  void _scaleStart(ScaleStartDetails d, Size view) {
    if (locked) return;
    _g0 = transform;
    _f0 = _plane(view)?.fromView.apply(d.localFocalPoint) ?? d.localFocalPoint;
  }

  void _scaleUpdate(ScaleUpdateDetails d, Size view) {
    final g = _g0;
    if (locked || g == null) return;
    final plane = _plane(view);
    setState(() => transform = g.gesture(area: plane?.size ?? view, startFocal: _f0, focal: plane?.fromView.apply(d.localFocalPoint) ?? d.localFocalPoint, scaleBy: d.scale, rotateBy: d.rotation));
  }

  // ---- paper -------------------------------------------------------------
  Future<void> _findPaper() async {
    if (_searching || !cam.ready) return;
    setState(() {
      _searching = true;
      _editing = false;
    });
    if (!cam.canStream) {
      final q = await cam.findPaperOnce();
      if (!mounted) return;
      q == null ? _notFound() : _found(q);
      return;
    }
    final t = PaperTracker();
    _giveUp?.cancel();
    _giveUp = Timer(const Duration(seconds: 5), () {
      if (mounted && _searching) _notFound();
    });
    await cam.watchPaper((q) {
      if (mounted && _searching && t.update(q)) _found(t.corners!);
    });
  }

  void _found(List<Offset> q) {
    _giveUp?.cancel();
    tracker.reset(q);
    setState(() {
      _searching = false;
      transform = const TraceTransform();
      locked = true;
      _open = false;
    });
    HapticFeedback.mediumImpact();
    sound.say('found');
    toast(context, t('وجدنا الورقة ووضعنا الرسمة في وسطها', 'Found the paper and centred the drawing on it'));
    cam.watchPaper(_tracking ? _follow : null);
  }

  void _notFound() {
    cam.watchPaper(null);
    setState(() => _searching = false);
    toast(context, t('لم نجد الورقة. حرّك الزوايا الأربع بنفسك.', 'No paper found. Drag the four corners yourself.'));
    _editCorners();
  }

  void _follow(List<Offset>? q) {
    if (!mounted || !_tracking) return;
    if (tracker.update(q)) setState(() {});
  }

  void _editCorners() {
    if (tracker.corners == null) {
      final view = MediaQuery.sizeOf(context), m = _mapper(view);
      final w = view.width * .7, h = view.height * .56;
      final r = Rect.fromCenter(center: view.center(Offset.zero), width: w, height: h);
      tracker.reset([
        for (final p in [r.topLeft, r.topRight, r.bottomRight, r.bottomLeft]) m.toImage(p),
      ]);
      transform = const TraceTransform();
    }
    _setTracking(false);
    setState(() => _editing = true);
  }

  void _setTracking(bool on) {
    if (on == _tracking) return;
    setState(() => _tracking = on);
    cam.watchPaper(on ? _follow : null);
  }

  void _toggleTracking() {
    if (!cam.canStream) {
      toast(context, t('التتبع المباشر غير متوفر على هذا الجهاز', 'Live tracking is not available here'));
      return;
    }
    if (_tracking) {
      _setTracking(false);
      toast(context, t('توقف التتبع، والرسمة ثابتة على الشاشة', 'Tracking off, the drawing stays put on screen'));
    } else {
      _setTracking(true);
      if (tracker.corners == null) _findPaper();
      toast(context, t('الرسمة تتبع الورقة الآن', 'The drawing now follows the paper'));
    }
  }

  void _reset() {
    _setTracking(false);
    tracker.reset();
    setState(() {
      transform = const TraceTransform();
      locked = _editing = _hidden = false;
      _opacity = .7;
      _width = 4;
      _color = lineColors[0];
    });
  }

  void _toggleLock() {
    setState(() {
      locked = !locked;
      _editing = false;
      if (locked) _open = false; // all the room goes to the paper
    });
    HapticFeedback.mediumImpact();
    if (locked) sound.say('locked');
  }

  // ---- steps -------------------------------------------------------------
  int get _stepCount => (_art?.steps.length ?? 0) + 1; // + colouring

  void _sayStep() {
    final a = _art, s = _step;
    if (a == null || s == null) return;
    sound.say(s >= a.steps.length ? 'color' : 'step_${a.steps[s].key}');
  }

  void _goStep(int d) {
    final s = (_step! + d).clamp(0, _stepCount - 1);
    if (s == _step) return;
    setState(() => _step = s);
    _sayStep();
  }

  // ---- finishing -----------------------------------------------------------
  Future<void> _finish() async {
    if (_saving) return;
    setState(() => _saving = true);
    Uint8List? shot;
    if (cam.ready) {
      sound.fx('shutter');
      shot = await cam.photo();
      if (shot == null && mounted) toast(context, t('تعذر التقاط الصورة، لكن الرسمة ستُحتسب', 'Could not take the photo, but the drawing still counts'));
    }
    if (!mounted) return;
    setState(() => _saving = false);
    _setTracking(false);
    await cam.stop();
    if (!mounted) return;
    final again = await Navigator.push<bool>(context, go(FinishScreen(info: widget.info, photo: shot, daily: widget.daily)));
    if (!mounted) return;
    again == true ? cam.start(hd: store.hdCamera) : Navigator.pop(context);
  }

  // ---- UI ------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final view = MediaQuery.sizeOf(context), pad = MediaQuery.paddingOf(context);
    final o = MediaQuery.orientationOf(context);
    if (_orientation != null && _orientation != o && tracker.corners != null) {
      // Corner positions belong to the old picture shape.
      tracker.reset();
      _editing = false;
    }
    _orientation = o;
    final showArt = cam.ready || _light;
    return Scaffold(
      backgroundColor: _light ? Colors.white : const Color(0xFF17112B),
      resizeToAvoidBottomInset: false,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (cam.ready && !_light) _preview(view),
          if (showArt) _overlay(view),
          if (showArt) _gestures(view),
          if (_editing && cam.ready) _corners(view),
          if (!showArt) _state(),
          if (_searching) _banner(t('نبحث عن الورقة…', 'Looking for the paper…')),
          if (showArt && _chrome) ..._controls(view, pad),
          if (!showArt)
            Positioned(
              top: pad.top + 10,
              right: 12,
              child: RoundIcon(Icons.close_rounded, label: t('إغلاق', 'Close'), dark: true, onTap: () => Navigator.pop(context)),
            ),
          if (showArt && !_chrome)
            Positioned(
              top: pad.top + 10,
              right: 12,
              child: RoundIcon(Icons.fullscreen_exit_rounded, label: t('إظهار الأدوات', 'Show tools'), dark: true, onTap: () => setState(() => _chrome = true)),
            ),
          if (_saving)
            const ColoredBox(
              color: Color(0x88000000),
              child: Center(child: CircularProgressIndicator(color: Colors.white)),
            ),
        ],
      ),
    );
  }

  Widget _preview(Size view) {
    final s = cam.imageSize!;
    return RepaintBoundary(
      child: ClipRect(
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(width: s.width, height: s.height, child: CameraPreview(cam.controller!)),
        ),
      ),
    );
  }

  Widget _overlay(Size view) {
    final a = _art;
    if (a == null) return const SizedBox();
    final plane = _light ? null : _plane(view);
    return IgnorePointer(
      child: AnimatedOpacity(
        opacity: _hidden ? 0 : 1,
        duration: const Duration(milliseconds: 140),
        child: RepaintBoundary(
          child: CustomPaint(
            key: const Key('overlay'),
            painter: TracePainter(
              art: a,
              matrix: transform.matrix(DrawingArt.size, plane?.size ?? view),
              plane: plane?.toView.toMatrix4(),
              color: _color,
              highlight: _color == lineColors[0] ? const Color(0xFF7C3AED) : lineColors[0],
              width: _width / transform.scale.clamp(.6, 3),
              opacity: _opacity,
              step: _step,
            ),
          ),
        ),
      ),
    );
  }

  Widget _gestures(Size view) => GestureDetector(
    key: const Key('gestures'),
    behavior: HitTestBehavior.opaque,
    onScaleStart: (d) => _scaleStart(d, view),
    onScaleUpdate: (d) => _scaleUpdate(d, view),
    onScaleEnd: (_) => _g0 = null,
  );

  Widget _corners(Size view) {
    final m = _mapper(view);
    final pts = [for (final c in tracker.corners!) m.toView(c)];
    return Stack(
      children: [
        IgnorePointer(
          child: CustomPaint(size: Size.infinite, painter: _QuadPainter(pts)),
        ),
        for (var i = 0; i < 4; i++)
          Positioned(
            left: pts[i].dx - 34,
            top: pts[i].dy - 34,
            child: GestureDetector(
              key: Key('corner$i'),
              onPanUpdate: (d) {
                final p = pts[i] + d.delta;
                final next = [...tracker.corners!];
                next[i] = m.toImage(Offset(p.dx.clamp(0, view.width).toDouble(), p.dy.clamp(0, view.height).toDouble()));
                if (_convex(next)) setState(() => tracker.reset(next));
              },
              child: Container(
                width: 68,
                height: 68,
                alignment: Alignment.center,
                color: Colors.transparent,
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: C.yellow.withValues(alpha: .55),
                    border: Border.all(color: C.deep, width: 4),
                  ),
                ),
              ),
            ),
          ),
        Positioned(
          left: 24,
          right: 24,
          bottom: MediaQuery.paddingOf(context).bottom + 24,
          child: Center(
            child: BigButton(
              icon: Icons.check_rounded,
              text: t('هذه زوايا ورقتي', 'These are my corners'),
              onTap: () => setState(() {
                _editing = false;
                locked = true;
              }),
            ),
          ),
        ),
      ],
    );
  }

  static bool _convex(List<Offset> q) {
    for (var i = 0; i < 4; i++) {
      final a = q[(i + 1) % 4] - q[i], b = q[(i + 2) % 4] - q[(i + 1) % 4];
      if (a.dx * b.dy - a.dy * b.dx < .002) return false;
    }
    return true;
  }

  Widget _banner(String s) => Center(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
      decoration: BoxDecoration(color: const Color(0xCC241B40), borderRadius: BorderRadius.circular(24)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 3, color: C.yellow)),
          const SizedBox(width: 14),
          Text(
            s,
            style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    ),
  );

  /// Loading, permission refused, or no usable camera.
  Widget _state() {
    final p = cam.problem;
    if (p == null) return const Center(child: CircularProgressIndicator(color: C.yellow));
    final denied = p == CameraProblem.denied;
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              children: [
                const Dima(height: 150),
                const SizedBox(height: 16),
                Text(
                  denied
                      ? t('نحتاج إلى إذن الكاميرا حتى نرى الورقة. لا تُرسل أي صورة خارج الجهاز.', 'We need the camera to see your paper. No picture ever leaves this device.')
                      : t('لم نتمكن من فتح الكاميرا.', 'We could not open the camera.'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 19, height: 1.5, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 22),
                BigButton(
                  icon: Icons.refresh_rounded,
                  text: t('حاول مرة أخرى', 'Try again'),
                  onTap: () => cam.start(hd: store.hdCamera),
                ),
                if (denied && !kIsWeb) ...[
                  const SizedBox(height: 12),
                  BigButton(
                    icon: Icons.settings_rounded,
                    text: t('إعدادات الجهاز (وليّ الأمر)', 'Device settings (parents)'),
                    color: C.sky,
                    onTap: () async {
                      if (await parentGate(context)) await AppSettings.openAppSettings();
                    },
                  ),
                ],
                const SizedBox(height: 12),
                BigButton(icon: Icons.lightbulb_rounded, text: t('ارسم فوق شاشة مضيئة', 'Trace over a bright screen'), filled: false, onTap: () => setState(() => _light = true)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _controls(Size view, EdgeInsets pad) {
    final small = view.shortestSide < 600;
    final b = small ? 46.0 : 56.0;
    Widget icon(IconData i, String l, VoidCallback? f, {bool on = false}) => Padding(
      padding: const EdgeInsets.all(3),
      child: RoundIcon(i, label: l, size: b, dark: true, active: on, color: C.purple, onTap: f),
    );
    void pick(_Tool x) => setState(() => _tool = _tool == x ? null : x);

    final tools = <Widget>[
      icon(Icons.opacity_rounded, t('الشفافية', 'Opacity'), () => pick(_Tool.opacity), on: _tool == _Tool.opacity),
      icon(Icons.palette_rounded, t('لون الخطوط', 'Line colour'), () => pick(_Tool.color), on: _tool == _Tool.color),
      icon(Icons.line_weight_rounded, t('سماكة الخطوط', 'Line thickness'), () => pick(_Tool.width), on: _tool == _Tool.width),
      icon(Icons.rotate_right_rounded, t('تدوير وعكس', 'Turn and flip'), locked ? null : () => pick(_Tool.turn), on: _tool == _Tool.turn && !locked),
      if (!_light) ...[
        icon(Icons.center_focus_strong_rounded, t('اكتشاف الورقة', 'Find the paper'), _findPaper),
        icon(Icons.crop_free_rounded, t('تحديد الزوايا يدويًا', 'Set the corners by hand'), _editCorners),
        if (cam.canStream) icon(Icons.track_changes_rounded, t('تتبع الورقة', 'Follow the paper'), _toggleTracking, on: _tracking),
        icon(Icons.wb_sunny_rounded, t('إضاءة الكاميرا', 'Camera light'), () => pick(_Tool.light), on: _tool == _Tool.light),
      ],
      icon(Icons.restart_alt_rounded, t('إعادة الضبط', 'Reset'), _reset),
      icon(Icons.fullscreen_rounded, t('ملء الشاشة', 'Full screen'), () => setState(() => _chrome = false)),
    ];

    return [
      // Top: leave, hide, lock.
      Positioned(
        top: pad.top + 8,
        left: pad.left + 8,
        right: pad.right + 8,
        child: Row(
          children: [
            icon(Icons.arrow_back_rounded, t('رجوع', 'Back'), () => Navigator.maybePop(context)),
            const Spacer(),
            icon(
              _hidden ? Icons.visibility_off_rounded : Icons.visibility_rounded,
              _hidden ? t('إظهار الرسمة', 'Show drawing') : t('إخفاء الرسمة', 'Hide drawing'),
              () => setState(() => _hidden = !_hidden),
              on: _hidden,
            ),
            Padding(
              padding: const EdgeInsets.all(3),
              child: Press(
                key: const Key('lock'),
                label: locked ? t('مثبّتة', 'Locked') : t('ثبّت الرسمة', 'Lock'),
                onTap: _toggleLock,
                child: Container(
                  height: b,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(color: locked ? C.yellow : const Color(0xB3241B40), borderRadius: BorderRadius.circular(b / 2)),
                  child: Row(
                    children: [
                      Icon(locked ? Icons.lock_rounded : Icons.lock_open_rounded, color: locked ? C.ink : Colors.white, size: b * .5),
                      const SizedBox(width: 6),
                      Text(
                        locked ? t('مثبّتة', 'Locked') : t('ثبّت', 'Lock'),
                        style: TextStyle(color: locked ? C.ink : Colors.white, fontWeight: FontWeight.w800, fontSize: 16),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      // Side: a slim strip that folds away.
      if (!_editing)
        Positioned(
          right: pad.right + 8,
          top: pad.top + b + 24,
          bottom: pad.bottom + (_step == null ? 84 : 148),
          child: Align(
            alignment: Alignment.topCenter,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  icon(_open ? Icons.expand_less_rounded : Icons.tune_rounded, _open ? t('طيّ الأدوات', 'Fold tools') : t('الأدوات', 'Tools'), () => setState(() => _open = !_open)),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 200),
                    child: _open ? Column(children: tools) : const SizedBox(),
                  ),
                ],
              ),
            ),
          ),
        ),
      if (!_editing)
        Positioned(
          left: pad.left + 12,
          right: pad.right + 12,
          bottom: pad.bottom + 12,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_open && _tool != null && !(_tool == _Tool.turn && locked))
                Padding(
                  padding: EdgeInsets.only(bottom: 8, right: b + 10),
                  child: _panel(_tool!),
                ),
              _bottom(),
            ],
          ),
        ),
    ];
  }

  Widget _bottom() {
    final done = BigButton(
      key: const Key('finish'),
      icon: _light ? Icons.check_rounded : Icons.camera_alt_rounded,
      text: t('أكملت الرسمة', 'I finished'),
      height: 54,
      color: const Color(0xFFDB2777),
      onTap: _finish,
    );
    final s = _step, a = _art;
    if (s == null || a == null) return done;
    final last = s >= _stepCount - 1;
    return Container(
      constraints: const BoxConstraints(maxWidth: 560),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: const Color(0xD9241B40), borderRadius: BorderRadius.circular(28)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Press(
                  onTap: _sayStep,
                  label: t('استمع', 'Listen'),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.volume_up_rounded, color: C.yellow),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          library.stepTitle(s >= a.steps.length ? 'color' : a.steps[s].key),
                          style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Text(
                n('${s + 1} / $_stepCount'),
                style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w700),
              ),
              const SizedBox(width: 8),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: BigButton(text: t('السابق', 'Back'), filled: false, height: 48, onTap: s == 0 ? null : () => _goStep(-1)),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: last ? done : BigButton(text: t('الخطوة التالية', 'Next step'), height: 48, onTap: () => _goStep(1)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _panel(_Tool k) {
    Widget slider(IconData i, double v, double lo, double hi, String text, ValueChanged<double> f, {Key? key}) => Row(
      children: [
        Icon(i, color: C.yellow),
        Expanded(
          child: Slider(key: key, value: v.clamp(lo, hi).toDouble(), min: lo, max: hi, onChanged: f),
        ),
        SizedBox(
          width: 52,
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
    Widget btn(IconData i, String l, VoidCallback f, {bool on = false}) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: RoundIcon(i, label: l, size: 46, active: on, onTap: f),
    );
    final child = switch (k) {
      _Tool.opacity => slider(Icons.opacity_rounded, _opacity, 0, 1, n('${(_opacity * 100).round()}٪'), (v) => setState(() => _opacity = v), key: const Key('opacity')),
      _Tool.width => slider(Icons.line_weight_rounded, _width, 1, 12, n(_width.round()), (v) => setState(() => _width = v)),
      _Tool.color => Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final c in lineColors)
            Press(
              onTap: () => setState(() => _color = c),
              label: t('لون', 'Colour'),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: c,
                  shape: BoxShape.circle,
                  border: Border.all(color: _color == c ? C.yellow : Colors.white54, width: _color == c ? 5 : 2),
                ),
              ),
            ),
        ],
      ),
      _Tool.turn => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          btn(Icons.rotate_left_rounded, t('يسارًا', 'Left'), () => setState(() => transform = transform.copyWith(rotation: transform.rotation - .2617993878))),
          btn(Icons.rotate_right_rounded, t('يمينًا', 'Right'), () => setState(() => transform = transform.copyWith(rotation: transform.rotation + .2617993878))),
          btn(Icons.swap_horiz_rounded, t('عكس أفقي', 'Flip sideways'), () => setState(() => transform = transform.copyWith(flipH: !transform.flipH)), on: transform.flipH),
          btn(Icons.swap_vert_rounded, t('عكس عمودي', 'Flip upside down'), () => setState(() => transform = transform.copyWith(flipV: !transform.flipV)), on: transform.flipV),
        ],
      ),
      _Tool.light => Row(
        children: [
          btn(cam.torch ? Icons.flashlight_on_rounded : Icons.flashlight_off_rounded, t('المصباح', 'Torch'), () async {
            if (!await cam.toggleTorch() && mounted) toast(context, t('المصباح غير متوفر على هذا الجهاز', 'This device has no torch'));
          }, on: cam.torch),
          btn(cam.focusLocked ? Icons.filter_center_focus_rounded : Icons.center_focus_weak_rounded, t('تثبيت التركيز', 'Lock focus'), () async {
            if (!await cam.toggleFocusLock() && mounted) toast(context, t('تثبيت التركيز غير مدعوم هنا', 'Focus lock is not supported here'));
          }, on: cam.focusLocked),
          Expanded(
            child: cam.maxExposure > cam.minExposure
                ? slider(Icons.brightness_6_rounded, cam.exposure, cam.minExposure, cam.maxExposure, n(cam.exposure.toStringAsFixed(1)), cam.setExposure)
                : Text(
                    t('ضبط الإضاءة غير متوفر', 'Exposure is fixed'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70),
                  ),
          ),
        ],
      ),
    };
    return Container(
      constraints: const BoxConstraints(maxWidth: 520),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(color: const Color(0xCC241B40), borderRadius: BorderRadius.circular(26)),
      child: child,
    );
  }
}

class _QuadPainter extends CustomPainter {
  _QuadPainter(this.p);
  final List<Offset> p;
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..addPolygon(p, true);
    canvas.drawPath(path, Paint()..color = const Color(0x2238BDF8));
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeJoin = StrokeJoin.round
        ..color = C.yellow,
    );
  }

  @override
  bool shouldRepaint(_QuadPainter o) => !listEquals(o.p, p);
}

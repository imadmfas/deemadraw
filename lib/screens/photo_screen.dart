import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../core/audio.dart';
import '../core/i18n.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../engine/drawing.dart';
import '../engine/line_tracer.dart';
import '../engine/photo_tools.dart';
import '../engine/trace_painter.dart';
import '../widgets/common.dart';
import 'camera_screen.dart';
import 'color_screen.dart';

/// Photo -> vector line drawing, entirely on the device.
class PhotoScreen extends StatefulWidget {
  const PhotoScreen({super.key, this.initial});

  /// Injected by tests.
  final Uint8List? initial;
  @override
  State<PhotoScreen> createState() => _PhotoScreenState();
}

class _PhotoScreenState extends State<PhotoScreen> {
  (Uint8List, int, int)? _pixels;
  Uint8List? _photo;
  String _svg = '';
  DrawingArt? _art;
  bool _busy = false, _again = false, _original = false, _saved = false;
  double _detail = .55, _threshold = .68, _smooth = .6;
  bool _noBg = false, _coloring = false;
  Timer? _wait;

  @override
  void initState() {
    super.initState();
    if (widget.initial != null) _load(widget.initial!);
  }

  @override
  void dispose() {
    _wait?.cancel();
    super.dispose();
  }

  Future<void> _pick(ImageSource s) async {
    try {
      final f = await ImagePicker().pickImage(source: s, maxWidth: 1600, maxHeight: 1600);
      if (f != null) await _load(await f.readAsBytes());
    } on PlatformException catch (e) {
      debugPrint('pick: ${e.code}');
      if (mounted) toast(context, t('لم نستطع فتح الصورة. قد يلزم إذن من وليّ الأمر في إعدادات الجهاز.', 'Could not open it. A parent may need to allow access in device settings.'));
    }
  }

  Future<void> _load(Uint8List b) async {
    setState(() {
      _busy = true;
      _photo = b;
      _saved = false;
    });
    final p = await compute(decodeForTracing, b);
    if (!mounted) return;
    if (p == null) {
      setState(() {
        _busy = false;
        _photo = null;
      });
      toast(context, t('هذه الصورة غير مدعومة، جرّب صورة أخرى', 'This picture is not supported, try another'));
      return;
    }
    _pixels = p;
    _busy = false;
    await _trace();
  }

  Future<void> _trace() async {
    final p = _pixels;
    if (p == null) return;
    if (_busy) {
      _again = true;
      return;
    }
    setState(() => _busy = true);
    do {
      _again = false;
      final o = TraceOptions(detail: _detail, threshold: _threshold, smooth: _smooth, removeBackground: _noBg, coloring: _coloring);
      final svg = await compute(traceLines, TraceJob(p.$1, p.$2, p.$3, o));
      if (!mounted) return;
      _svg = svg;
      _art = DrawingArt.parse(svg);
      _saved = false;
    } while (_again);
    setState(() => _busy = false);
  }

  void _tune(void Function() f) {
    setState(f);
    _wait?.cancel();
    _wait = Timer(const Duration(milliseconds: 180), _trace);
  }

  DrawingInfo _info() {
    final d = DrawingInfo(
      id: 'c${DateTime.now().millisecondsSinceEpoch}',
      ar: 'رسمتي ${store.custom.length + 1}',
      en: 'My drawing ${store.custom.length + 1}',
      cat: 'custom',
      level: 3,
      steps: _art!.steps.length,
      svg: _svg,
    );
    return d;
  }

  DrawingInfo _store() {
    if (_saved) return store.custom.first;
    final d = _info();
    store.addCustom(d);
    _saved = true;
    return d;
  }

  @override
  Widget build(BuildContext context) => AppPage(title: t('صورة تصير رسمة', 'Photo to drawing'), child: _photo == null ? _start() : _work());

  Widget _start() => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(26),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Column(
          children: [
            const Dima(height: 180),
            const SizedBox(height: 14),
            Text(
              t('اختر صورة واضحة لشيء تحبه، ونحوّلها إلى خطوط ترسمها.', 'Pick a clear photo of something you love and we turn it into lines to trace.'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, height: 1.5),
            ),
            const SizedBox(height: 6),
            Text(
              t('الصورة تبقى على هذا الجهاز ولا تُرفع إلى أي مكان.', 'The photo stays on this device.'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: C.soft, fontSize: 15),
            ),
            const SizedBox(height: 22),
            BigButton(icon: Icons.photo_library_rounded, text: t('من معرض الصور', 'From the gallery'), onTap: () => _pick(ImageSource.gallery)),
            const SizedBox(height: 12),
            BigButton(icon: Icons.photo_camera_rounded, text: t('التقاط صورة', 'Take a photo'), color: const Color(0xFFDB2777), onTap: () => _pick(ImageSource.camera)),
          ],
        ),
      ),
    ),
  );

  Widget _work() {
    final a = _art, empty = a != null && a.steps.isEmpty;
    final board = Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: C.line, width: 2),
      ),
      padding: const EdgeInsets.all(12),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_original)
            Image.memory(_photo!, fit: BoxFit.contain)
          else if (empty && !_busy)
            Center(
              child: Text(
                t('لا توجد خطوط كافية. زد عدد الحواف أو اختر صورة أوضح.', 'Not enough lines. Raise the edges or pick a clearer photo.'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 17, height: 1.5),
              ),
            )
          else if (a != null)
            CustomPaint(painter: TracePainter(art: a, width: 2.6)),
          if (_busy) const Center(child: CircularProgressIndicator()),
          PositionedDirectional(
            top: 0,
            end: 0,
            child: RoundIcon(_original ? Icons.gesture_rounded : Icons.image_rounded, label: t('الصورة الأصلية', 'Original photo'), onTap: () => setState(() => _original = !_original)),
          ),
        ],
      ),
    );
    Widget slide(String l, double v, ValueChanged<double> f) => Row(
      children: [
        SizedBox(
          width: 84,
          child: Text(l, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
        ),
        Expanded(
          child: Slider(value: v, onChanged: f),
        ),
      ],
    );
    Widget toggle(String l, IconData i, bool v, VoidCallback f) => FilterChip(
      label: Text(l, style: const TextStyle(fontWeight: FontWeight.w700)),
      avatar: Icon(i, size: 20, color: v ? Colors.white : C.deep),
      selected: v,
      showCheckmark: false,
      selectedColor: C.purple,
      labelStyle: TextStyle(fontFamily: 'Tajawal', color: v ? Colors.white : C.ink),
      backgroundColor: Colors.white,
      side: const BorderSide(color: C.line, width: 2),
      shape: const StadiumBorder(),
      onSelected: (_) => f(),
    );
    final ready = a != null && a.steps.isNotEmpty;
    final panel = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        slide(t('التفاصيل', 'Detail'), _detail, (v) => _tune(() => _detail = v)),
        slide(t('الحواف', 'Edges'), _threshold, (v) => _tune(() => _threshold = v)),
        slide(t('النعومة', 'Smoothness'), _smooth, (v) => _tune(() => _smooth = v)),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          children: [
            toggle(t('إزالة الخلفية', 'Remove background'), Icons.content_cut_rounded, _noBg, () => _tune(() => _noBg = !_noBg)),
            toggle(t('للتلوين', 'For colouring'), Icons.palette_rounded, _coloring, () => _tune(() => _coloring = !_coloring)),
          ],
        ),
        const SizedBox(height: 12),
        BigButton(
          icon: Icons.photo_camera_rounded,
          text: t('أرسمها على الورق', 'Draw it on paper'),
          color: const Color(0xFFDB2777),
          onTap: !ready ? null : () => Navigator.push(context, go(CameraScreen(_store()))),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: BigButton(
                icon: Icons.bookmark_add_rounded,
                text: _saved ? t('محفوظة', 'Saved') : t('حفظ', 'Save'),
                filled: false,
                height: 52,
                onTap: !ready || _saved
                    ? null
                    : () {
                        _store();
                        sound.fx('star');
                        toast(context, t('تجدها في المكتبة: رسوماتي الخاصة', 'Find it in the library: My own drawings'));
                        setState(() {});
                      },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: BigButton(
                icon: Icons.brush_rounded,
                text: t('تلوين', 'Colour'),
                filled: false,
                height: 52,
                onTap: !ready ? null : () => Navigator.push(context, go(ColorScreen(info: _store()))),
              ),
            ),
            const SizedBox(width: 8),
            RoundIcon(Icons.add_photo_alternate_rounded, label: t('صورة أخرى', 'Another photo'), size: 52, onTap: () => setState(() => _photo = null)),
          ],
        ),
      ],
    );
    return LayoutBuilder(
      builder: (_, b) => Padding(
        padding: const EdgeInsets.all(14),
        child: b.maxWidth > 700 && b.maxWidth > b.maxHeight
            ? Row(
                children: [
                  Expanded(flex: 3, child: board),
                  const SizedBox(width: 18),
                  Expanded(
                    flex: 2,
                    child: Center(child: SingleChildScrollView(child: panel)),
                  ),
                ],
              )
            : Column(
                children: [
                  Expanded(child: board),
                  const SizedBox(height: 8),
                  panel,
                ],
              ),
      ),
    );
  }
}

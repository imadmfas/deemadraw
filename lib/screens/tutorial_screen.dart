import 'package:material_ui/material_ui.dart';

import '../core/audio.dart';
import '../core/i18n.dart';
import '../core/theme.dart';
import '../engine/drawing.dart';
import '../engine/library.dart';
import '../engine/trace_painter.dart';
import '../widgets/common.dart';
import '../widgets/session.dart';
import 'camera_screen.dart';
import 'color_screen.dart';

/// Shows how a drawing grows, one animated part at a time.
class TutorialScreen extends StatefulWidget {
  const TutorialScreen(this.info, {super.key, this.daily = false});
  final DrawingInfo info;
  final bool daily;
  @override
  State<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends State<TutorialScreen> with DrawingSession, SingleTickerProviderStateMixin {
  late final _pen = AnimationController(vsync: this, duration: const Duration(milliseconds: 1700));
  DrawingArt? _art;
  int _step = 0;

  @override
  void initState() {
    super.initState();
    library.art(widget.info).then((a) {
      if (!mounted) return;
      setState(() => _art = a);
      _play();
    });
  }

  @override
  void dispose() {
    _pen.dispose();
    sound.hush();
    super.dispose();
  }

  bool get _coloring => _art != null && _step >= _art!.steps.length;

  void _play() {
    _pen.forward(from: 0);
    sound.say(_coloring ? 'color' : 'step_${_art!.steps[_step].key}');
  }

  void _move(int d) {
    setState(() => _step = (_step + d).clamp(0, _art!.steps.length));
    _play();
  }

  @override
  Widget build(BuildContext context) {
    final a = _art;
    return AppPage(
      title: t(widget.info.ar, widget.info.en),
      child: a == null
          ? const Center(child: CircularProgressIndicator())
          : LayoutBuilder(
              builder: (_, box) {
                final wide = box.maxWidth > box.maxHeight && box.maxWidth > 640;
                final board = Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(32),
                    border: Border.all(color: C.line, width: 2),
                  ),
                  padding: const EdgeInsets.all(14),
                  child: AnimatedBuilder(
                    animation: _pen,
                    builder: (_, _) => CustomPaint(
                      size: Size.infinite,
                      painter: TracePainter(art: a, step: _step, progress: Curves.easeInOut.transform(_pen.value), width: 4),
                    ),
                  ),
                );
                final side = Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (var i = 0; i <= a.steps.length; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: i == _step ? 26 : 10,
                            height: 10,
                            decoration: BoxDecoration(color: i <= _step ? C.pink : C.line, borderRadius: BorderRadius.circular(5)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Press(
                      onTap: _play,
                      label: t('أعد الخطوة', 'Replay step'),
                      child: Panel(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.replay_rounded, color: C.purple),
                            const SizedBox(width: 10),
                            Flexible(
                              child: Text(n('${_step + 1}. ') + library.stepTitle(_coloring ? 'color' : a.steps[_step].key), style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_coloring) ...[
                      BigButton(
                        icon: Icons.photo_camera_rounded,
                        text: t('الآن أرسمها على الورق', 'Now draw it on paper'),
                        color: const Color(0xFFDB2777),
                        onTap: () => Navigator.pushReplacement(context, go<void>(CameraScreen(widget.info, steps: true, daily: widget.daily))),
                      ),
                      const SizedBox(height: 10),
                      BigButton(
                        icon: Icons.brush_rounded,
                        text: t('ألوّنها على الشاشة', 'Colour it on screen'),
                        filled: false,
                        onTap: () => Navigator.pushReplacement(context, go<void>(ColorScreen(info: widget.info))),
                      ),
                      const SizedBox(height: 10),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: BigButton(text: t('السابق', 'Back'), filled: false, height: 54, onTap: _step == 0 ? null : () => _move(-1)),
                        ),
                        if (!_coloring) ...[
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: BigButton(text: t('التالي', 'Next'), height: 54, onTap: () => _move(1)),
                          ),
                        ],
                      ],
                    ),
                  ],
                );
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: wide
                      ? Row(
                          children: [
                            Expanded(flex: 3, child: board),
                            const SizedBox(width: 20),
                            Expanded(
                              flex: 2,
                              child: Center(child: SingleChildScrollView(child: side)),
                            ),
                          ],
                        )
                      : Column(
                          children: [
                            Expanded(child: board),
                            const SizedBox(height: 14),
                            side,
                          ],
                        ),
                );
              },
            ),
    );
  }
}

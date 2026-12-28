import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/audio.dart';
import '../core/i18n.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../engine/drawing.dart';
import '../engine/library.dart';
import '../engine/trace_painter.dart';

/// Squishy, rounded tap target used everywhere.
class Press extends StatefulWidget {
  const Press({super.key, required this.child, required this.onTap, this.label, this.onLongPress});
  final Widget child;
  final VoidCallback? onTap, onLongPress;
  final String? label;
  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  bool _down = false;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: widget.label,
    enabled: widget.onTap != null,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null ? null : (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onLongPress: widget.onLongPress,
      onTap: widget.onTap == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              sound.fx('pop');
              widget.onTap!();
            },
      child: AnimatedScale(scale: _down ? .94 : 1, duration: const Duration(milliseconds: 110), curve: Curves.easeOut, child: widget.child),
    ),
  );
}

class BigButton extends StatelessWidget {
  const BigButton({super.key, required this.text, required this.onTap, this.icon, this.color = C.deep, this.filled = true, this.height = 60});
  final String text;
  final IconData? icon;
  final Color color;
  final bool filled;
  final double height;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final fg = filled ? Colors.white : color;
    return Press(
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? .45 : 1,
        child: Container(
          constraints: BoxConstraints(minHeight: height),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
          decoration: BoxDecoration(
            color: filled ? color : Colors.white,
            borderRadius: BorderRadius.circular(height / 2),
            border: filled ? null : Border.all(color: color, width: 2),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[Icon(icon, color: fg, size: 26), const SizedBox(width: 10)],
              Flexible(
                child: Text(
                  text,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: 18, height: 1.25),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RoundIcon extends StatelessWidget {
  const RoundIcon(this.icon, {super.key, required this.label, required this.onTap, this.active = false, this.size = 48, this.color = C.deep, this.dark = false});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool active, dark;
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    child: Press(
      label: label,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: active ? color : (dark ? const Color(0xB3241B40) : Colors.white),
          border: dark ? null : Border.all(color: active ? color : C.line, width: 2),
        ),
        child: Icon(icon, size: size * .5, color: onTap == null ? C.soft.withValues(alpha: .4) : (active || dark ? Colors.white : color)),
      ),
    ),
  );
}

/// Line-art preview of a library drawing, parsed once and cached.
class DrawingView extends StatefulWidget {
  const DrawingView(this.info, {super.key, this.color = C.ink, this.width = 5});
  final DrawingInfo info;
  final Color color;
  final double width;
  @override
  State<DrawingView> createState() => _DrawingViewState();
}

class _DrawingViewState extends State<DrawingView> {
  late Future<DrawingArt> _art = library.art(widget.info);
  @override
  void didUpdateWidget(DrawingView o) {
    super.didUpdateWidget(o);
    if (o.info.id != widget.info.id) _art = library.art(widget.info);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _art,
    builder: (_, s) => s.data == null
        ? const SizedBox.expand()
        : RepaintBoundary(
            child: CustomPaint(
              size: Size.infinite,
              painter: TracePainter(art: s.data!, color: widget.color, width: widget.width),
            ),
          ),
  );
}

class Stars extends StatelessWidget {
  const Stars(this.level, {super.key, this.size = 16});
  final int level;
  final double size;
  @override
  Widget build(BuildContext context) => Semantics(
    label: levelTitle(level),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [for (var i = 0; i < 4; i++) Icon(Icons.star_rounded, size: size, color: i < level ? const Color(0xFFF5B301) : C.line)],
    ),
  );
}

String levelTitle(int l) => [t('مبتدئ', 'Beginner'), t('سهل', 'Easy'), t('متوسط', 'Medium'), t('فنان صغير', 'Little artist')][l - 1];

/// A drawing with whatever the child has painted in it so far.
class ColoredView extends StatefulWidget {
  const ColoredView(this.info, {super.key});
  final DrawingInfo info;
  @override
  State<ColoredView> createState() => _ColoredViewState();
}

class _ColoredViewState extends State<ColoredView> {
  int? _at;
  Future<Uint8List?>? _paint;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (_, _) {
      final at = store.colored[widget.info.id];
      if (at != _at || _paint == null) {
        _at = at;
        _paint = store.coloring(widget.info.id);
      }
      return Stack(
        fit: StackFit.expand,
        children: [
          if (at != null)
            FutureBuilder(
              future: _paint,
              builder: (_, s) => s.data == null ? const SizedBox() : Image.memory(s.data!, cacheWidth: 420, fit: BoxFit.contain, gaplessPlayback: true),
            ),
          DrawingView(widget.info),
        ],
      );
    },
  );
}

class DrawingCard extends StatelessWidget {
  const DrawingCard(this.info, {super.key, required this.onTap, this.color = false});

  /// In the colouring section: shows the paint, and nothing is locked.
  final bool color;
  final DrawingInfo info;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final locked = !color && store.isLocked(info), done = !color && store.done.containsKey(info.id);
    return Press(
      label: info.ar,
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: C.line, width: 2),
        ),
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
        child: Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: color ? ColoredView(info, key: ValueKey(info.id)) : DrawingView(info, color: locked ? C.line : C.ink),
                    ),
                  ),
                  if (locked)
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.lock_rounded, color: C.purple, size: 34),
                          Text(t('بعد ${drawings(info.unlock!)}', 'After ${info.unlock} drawings'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                        ],
                      ),
                    ),
                  if (done) const PositionedDirectional(top: 0, start: 0, child: Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 26)),
                  PositionedDirectional(
                    top: -4,
                    end: -4,
                    child: IconButton(
                      tooltip: t('المفضلة', 'Favourite'),
                      onPressed: () {
                        sound.fx('pop');
                        store.toggleFavorite(info.id);
                      },
                      icon: Icon(store.favorites.contains(info.id) ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: C.pink, size: 26),
                    ),
                  ),
                ],
              ),
            ),
            Text(
              t(info.ar, info.en),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
            const SizedBox(height: 2),
            Stars(info.level),
          ],
        ),
      ),
    );
  }
}

/// Dima herself. She breathes gently and blinks now and then.
class Dima extends StatefulWidget {
  const Dima({super.key, this.pose = 'wave', this.height = 160});
  final String pose;
  final double height;
  @override
  State<Dima> createState() => _DimaState();
}

class _DimaState extends State<Dima> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600))..repeat(reverse: true);
  Timer? _blink;
  bool _shut = false;

  @override
  void initState() {
    super.initState();
    if (widget.pose == 'wave') {
      _blink = Timer.periodic(const Duration(milliseconds: 3400), (_) async {
        if (!mounted) return;
        setState(() => _shut = true);
        await Future<void>.delayed(const Duration(milliseconds: 150));
        if (mounted) setState(() => _shut = false);
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    precacheImage(const AssetImage('assets/images/dima_blink.png'), context);
    if (MediaQuery.disableAnimationsOf(context)) _c.stop();
  }

  @override
  void dispose() {
    _blink?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (_, child) {
      final v = Curves.easeInOut.transform(_c.value);
      return Transform.translate(
        offset: Offset(0, -v * widget.height * .025),
        child: Transform.rotate(angle: (v - .5) * .035, alignment: Alignment.bottomCenter, child: child),
      );
    },
    child: Image.asset('assets/images/dima_${_shut ? 'blink' : widget.pose}.png', height: widget.height, excludeFromSemantics: true, gaplessPlayback: true),
  );
}

/// Burst of paper stars and dots for finished drawings.
class Confetti extends StatefulWidget {
  const Confetti({super.key});
  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200))..forward();
  final _seed = math.Random().nextInt(1 << 20);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedBuilder(
      animation: _c,
      builder: (_, _) => CustomPaint(size: Size.infinite, painter: _ConfettiPainter(_c.value, _seed)),
    ),
  );
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.v, this.seed);
  final double v;
  final int seed;
  @override
  void paint(Canvas canvas, Size s) {
    if (v >= 1) return;
    final r = math.Random(seed);
    final p = Paint();
    for (var i = 0; i < 90; i++) {
      final x0 = s.width * (.5 + (r.nextDouble() - .5) * .25), vx = (r.nextDouble() - .5) * s.width * 1.5;
      final vy = -s.height * (.7 + r.nextDouble() * .8), spin = r.nextDouble() * 12, size = 5 + r.nextDouble() * 8;
      final y = s.height * .55 + vy * v + s.height * 1.6 * v * v;
      p.color = C.brand[i % 5].withValues(alpha: (1 - v) < .25 ? (1 - v) * 4 : 1);
      canvas.save();
      canvas.translate(x0 + vx * v, y);
      canvas.rotate(spin * v * 3);
      if (i % 3 == 0) {
        final star = Path();
        for (var k = 0; k < 10; k++) {
          final a = k * math.pi / 5, q = k.isEven ? size : size * .5;
          k == 0 ? star.moveTo(q, 0) : star.lineTo(q * math.cos(a), q * math.sin(a));
        }
        canvas.drawPath(star..close(), p);
      } else if (i % 3 == 1) {
        canvas.drawCircle(Offset.zero, size * .55, p);
      } else {
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: size * 1.6, height: size * .7), const Radius.circular(2)), p);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter o) => o.v != v;
}

void toast(BuildContext context, String text) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(
    SnackBar(
      content: Text(text, textAlign: TextAlign.center),
      duration: const Duration(milliseconds: 2200),
    ),
  );

Future<bool> confirm(BuildContext context, String title, String body, String yes, {Color color = C.deep}) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        content: Text(body, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, height: 1.5)),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          BigButton(text: t('رجوع', 'Back'), filled: false, height: 48, onTap: () => Navigator.pop(c, false)),
          BigButton(text: yes, color: color, height: 48, onTap: () => Navigator.pop(c, true)),
        ],
      ),
    ) ??
    false;

/// A sum an adult solves in seconds and a small child usually cannot.
Future<bool> parentGate(BuildContext context) async {
  final r = math.Random();
  final a = 12 + r.nextInt(8), b = 6 + r.nextInt(4);
  final ok = await showDialog<bool>(context: context, builder: (_) => _Gate(a, b));
  return ok ?? false;
}

class _Gate extends StatefulWidget {
  const _Gate(this.a, this.b);
  final int a, b;
  @override
  State<_Gate> createState() => _GateState();
}

class _GateState extends State<_Gate> {
  final _c = TextEditingController();
  bool _wrong = false;
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _check() {
    final digits = _c.text.trim().replaceAllMapped(RegExp('[\u0660-\u0669]'), (m) => '${m[0]!.codeUnitAt(0) - 0x660}');
    if (int.tryParse(digits) == widget.a * widget.b) {
      Navigator.pop(context, true);
    } else {
      setState(() => _wrong = true);
      _c.clear();
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      t('لوليّ الأمر فقط', 'Parents only'),
      textAlign: TextAlign.center,
      style: const TextStyle(fontWeight: FontWeight.w800),
    ),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(t('للمتابعة، اكتب ناتج العملية:', 'To continue, type the answer:'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
        const SizedBox(height: 10),
        Text(
          n('${widget.a} × ${widget.b} = ؟'),
          textDirection: TextDirection.ltr,
          style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _c,
          autofocus: true,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          onSubmitted: (_) => _check(),
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
          decoration: InputDecoration(
            filled: true,
            fillColor: C.cream,
            errorText: _wrong ? t('الناتج غير صحيح، حاول مرة أخرى', 'Not quite, try again') : null,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
          ),
        ),
      ],
    ),
    actionsAlignment: MainAxisAlignment.center,
    actions: [
      BigButton(text: t('رجوع', 'Back'), filled: false, height: 48, onTap: () => Navigator.pop(context, false)),
      BigButton(text: t('متابعة', 'Continue'), height: 48, onTap: _check),
    ],
  );
}

/// Keeps a page readable on tablets.
class AppPage extends StatelessWidget {
  const AppPage({super.key, required this.title, required this.child, this.actions, this.maxWidth = 1100});
  final String title;
  final Widget child;
  final List<Widget>? actions;
  final double maxWidth;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title), actions: actions),
    body: SafeArea(
      top: false,
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: child,
        ),
      ),
    ),
  );
}

class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.color = Colors.white, this.padding = const EdgeInsets.all(16)});
  final Widget child;
  final Color color;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(26),
      border: color == Colors.white ? Border.all(color: C.line, width: 2) : null,
    ),
    child: child,
  );
}

class Empty extends StatelessWidget {
  const Empty({super.key, required this.text, this.action, this.onTap, this.pose = 'read'});
  final String text, pose;
  final String? action;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Dima(pose: pose, height: 170),
          const SizedBox(height: 14),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, height: 1.5),
          ),
          if (action != null) ...[const SizedBox(height: 18), BigButton(text: action!, onTap: onTap)],
        ],
      ),
    ),
  );
}

Route<T> go<T>(Widget page) => PageRouteBuilder<T>(
  pageBuilder: (_, _, _) => page,
  transitionDuration: const Duration(milliseconds: 280),
  transitionsBuilder: (_, a, _, child) {
    final c = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: c,
      child: ScaleTransition(scale: Tween(begin: .96, end: 1.0).animate(c), child: child),
    );
  },
);

const drawingGrid = SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 210, mainAxisExtent: 216, crossAxisSpacing: 12, mainAxisSpacing: 12);

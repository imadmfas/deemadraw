import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'core/i18n.dart';
import 'core/store.dart';
import 'core/theme.dart';
import 'engine/library.dart';
import 'screens/home_screen.dart';
import 'widgets/common.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(_bars);
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Tajawal'], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  runApp(const DimaApp());
}

const _bars = SystemUiOverlayStyle(
  statusBarColor: Color(0x00000000),
  statusBarIconBrightness: Brightness.dark,
  statusBarBrightness: Brightness.light,
  systemNavigationBarColor: C.cream,
  systemNavigationBarIconBrightness: Brightness.dark,
  systemNavigationBarContrastEnforced: false,
  systemStatusBarContrastEnforced: false,
);

class DimaApp extends StatefulWidget {
  const DimaApp({super.key, this.home});
  final Widget? home;
  @override
  State<DimaApp> createState() => _DimaAppState();
}

class _DimaAppState extends State<DimaApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didHaveMemoryPressure() => library.trim();

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (_, _) => MaterialApp(
      title: 'DIMA Draw',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      locale: Locale(store.lang),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: widget.home ?? const SplashScreen(),
    ),
  );
}

/// Loads everything behind a short welcome animation.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))..forward();
  bool _failed = false, _ready = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _enter() => unawaited(Navigator.pushReplacement(context, go(const HomeShell())));

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      await Future.wait([store.open(), library.load(), Future<void>.delayed(const Duration(milliseconds: 1700))]);
      if (!mounted) return;
      // Browsers allow sound only after a tap, so the web version asks for one.
      kIsWeb ? setState(() => _ready = true) : _enter();
    } catch (e, s) {
      debugPrint('startup: $e\n$s');
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Animation<double> part(double a, double b, [Curve c = Curves.easeOutBack]) => CurvedAnimation(
      parent: _c,
      curve: Interval(a, b, curve: c),
    );
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ScaleTransition(scale: part(0, .5), child: Image.asset('assets/images/logo.png', width: 150)),
              const SizedBox(height: 16),
              FadeTransition(
                opacity: part(.3, .7, Curves.easeOut),
                child: const Column(
                  children: [
                    Text(
                      'ديمة ترسم',
                      style: TextStyle(fontSize: 42, fontWeight: FontWeight.w800, color: C.deep, height: 1.2),
                    ),
                    Text(
                      'DIMA Draw',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: C.pink),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: 260,
                height: 26,
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (_, _) => CustomPaint(painter: _Squiggle(part(.45, 1, Curves.easeInOut).value)),
                ),
              ),
              FadeTransition(
                opacity: part(.6, 1, Curves.easeOut),
                child: Text(t('خيالك على الورق', 'Your imagination on paper'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w500)),
              ),
              if (kIsWeb) ...[
                const SizedBox(height: 26),
                SizedBox(
                  height: 64,
                  child: _ready
                      ? BigButton(icon: Icons.play_arrow_rounded, text: t('يلا نبدأ', "Let's start"), color: const Color(0xFFDB2777), height: 64, onTap: _enter)
                      : _failed
                      ? null
                      : const Center(child: CircularProgressIndicator()),
                ),
              ],
              if (_failed) ...[
                const SizedBox(height: 20),
                Text(t('تعذر فتح بيانات التطبيق', 'Could not open the app data')),
                const SizedBox(height: 10),
                BigButton(text: t('حاول مرة أخرى', 'Try again'), onTap: _load),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A crayon line drawing itself under the name.
class _Squiggle extends CustomPainter {
  _Squiggle(this.v);
  final double v;
  @override
  void paint(Canvas canvas, Size s) {
    if (v <= 0) return;
    final p = Path()..moveTo(s.width, s.height * .5);
    for (var i = 0; i < 6; i++) {
      final x = s.width * (1 - i / 6), n = s.width * (1 - (i + 1) / 6);
      p.quadraticBezierTo((x + n) / 2, i.isEven ? 0 : s.height, n, s.height * .5);
    }
    final m = p.computeMetrics().first;
    canvas.drawPath(
      m.extractPath(0, m.length * v.clamp(0, 1)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round
        ..color = C.yellow,
    );
  }

  @override
  bool shouldRepaint(_Squiggle o) => o.v != v;
}

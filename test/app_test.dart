import 'dart:io';

import 'package:deemadraw/core/store.dart';
import 'package:deemadraw/engine/drawing.dart';
import 'package:deemadraw/engine/library.dart';
import 'package:deemadraw/engine/trace_painter.dart';
import 'package:deemadraw/main.dart';
import 'package:deemadraw/screens/album_screens.dart';
import 'package:deemadraw/screens/camera_screen.dart';
import 'package:deemadraw/screens/color_screen.dart';
import 'package:deemadraw/screens/finish_screen.dart';
import 'package:deemadraw/screens/home_screen.dart';
import 'package:deemadraw/screens/library_screens.dart';
import 'package:deemadraw/screens/parent_screen.dart';
import 'package:deemadraw/screens/photo_screen.dart';
import 'package:deemadraw/screens/tutorial_screen.dart';
import 'package:deemadraw/widgets/common.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

const sizes = {'small phone': Size(320, 568), 'phone': Size(390, 844), 'phone landscape': Size(844, 390), 'tablet': Size(820, 1180), 'tablet landscape': Size(1180, 820)};

Future<void> settle(WidgetTester t, [int ms = 600]) async {
  for (var i = 0; i < 4; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
    await t.pump(Duration(milliseconds: ms ~/ 4));
  }
}

Future<void> show(WidgetTester t, Widget w, {Size size = const Size(390, 844)}) async {
  t.view.physicalSize = size * 2;
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
  await t.pumpWidget(DimaApp(key: UniqueKey(), home: w));
  await settle(t);
}

/// Each hop of a save or load needs a real delay and then a frame.
Future<void> until(WidgetTester t, bool Function() ok, String why) async {
  for (var i = 0; i < 60 && !ok(); i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    await t.pump(const Duration(milliseconds: 100));
  }
  expect(ok(), isTrue, reason: why);
}

/// Tears the tree down so periodic timers end inside the test.
Future<void> close(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 3));
}

TracePainter overlay(WidgetTester t) => t.widget<CustomPaint>(find.byKey(const Key('overlay'))).painter! as TracePainter;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  setUpAll(() async {
    dir = Directory.systemTemp.createTempSync('dima');
    for (final w in ['Regular', 'Medium', 'Bold', 'ExtraBold']) {
      await (FontLoader('Tajawal')..addFont(File('assets/fonts/Tajawal-$w.ttf').readAsBytes().then((b) => ByteData.sublistView(b)))).load();
    }
    await store.open(path: dir.path);
    store.voice = store.sounds = false;
    await library.load();
  });
  // Writes started under the widget tester's fake clock never settle, so the
  // boxes are left to the process exit instead of being closed here.
  tearDownAll(() => dir.deleteSync(recursive: true));

  setUp(library.trim); // futures cached under one fake clock never fire in the next

  group('library', () {
    test('has 500+ drawings, 22 sections, unique ids, sane metadata', () {
      expect(library.all.length, greaterThanOrEqualTo(500));
      expect({for (final d in library.all) d.id}.length, library.all.length);
      for (final c in categories) {
        expect(library.inCategory(c.id).length, greaterThanOrEqualTo(15), reason: c.id);
        expect(library.byId(c.cover)?.cat, c.id, reason: 'cover of ${c.id}');
      }
      expect({for (final d in library.all) d.level}, {1, 2, 3, 4});
      expect(library.all.map((d) => d.cat).toSet(), categories.map((c) => c.id).toSet());
    });

    test('every drawing parses, fits its page, and every step has a title and both voices', () async {
      final keys = <String>{};
      for (final d in library.all) {
        final a = DrawingArt.parse(File(d.asset).readAsStringSync());
        expect(a.steps.length, d.steps, reason: d.id);
        var b = Rect.zero;
        for (final s in a.steps) {
          keys.add(s.key);
          for (final p in [s.strokes, s.fills]) {
            final r = p.getBounds();
            if (!r.isEmpty || r.longestSide > 0) b = b == Rect.zero ? r : b.expandToInclude(r);
          }
        }
        expect(b.left >= 15 && b.top >= 15 && b.right <= 385 && b.bottom <= 385, isTrue, reason: '${d.id} $b');
        expect(b.longestSide, greaterThan(350), reason: d.id);
      }
      for (final k in keys) {
        expect(library.stepTitle(k), startsWith('نرسم '), reason: k);
        for (final l in ['iq', 'fs']) {
          expect(File('assets/audio/$l/step_$k.mp3').existsSync(), isTrue, reason: '$l/$k');
        }
      }
    });

    test('search forgives hamza and taa marbuta; daily pick is stable and never locked', () {
      expect(library.search('ارنب').map((d) => d.id), contains('rabbit_sit'));
      expect(library.search('قطه').map((d) => d.id), contains('cat_sit'));
      final day = DateTime(2027, 1, 5);
      expect(library.daily(day).id, library.daily(day).id);
      expect({for (var i = 0; i < 60; i++) library.daily(day.add(Duration(days: i))).id}.length, greaterThan(50));
      for (var i = 0; i < 400; i++) {
        expect(library.daily(day.add(Duration(days: i))).unlock, isNull);
      }
    });
  });

  group('progress', () {
    test('rewards, unlocking, persistence and erasing', () async {
      await store.deleteEverything();
      final locked = library.all.firstWhere((d) => d.unlock == 3), cat = library.byId('cat_sit')!;
      expect(store.isLocked(locked), isTrue);
      final r1 = store.complete(cat, isDaily: true, library: library.all);
      expect(r1.stars, cat.level + 3);
      expect(r1.badges.map((b) => b.id), contains('first'));
      expect(store.complete(cat, isDaily: true).daily, isFalse, reason: 'the bonus is once a day');
      final r3 = store.complete(cat, library: library.all);
      expect(r3.unlocked.map((d) => d.id), contains(locked.id));
      expect(store.isLocked(locked), isFalse);
      final a = await store.addArtwork(Uint8List.fromList([1, 2, 3]), 'x', 'paper');
      store.toggleFavorite('cat_sit');
      await store.save();

      final again = Store();
      await again.open(path: dir.path);
      expect(again.total, 3);
      expect(again.stars, store.stars);
      expect(again.favorites, {'cat_sit'});
      expect(await again.artwork(a.id), [1, 2, 3]);

      await store.deleteEverything();
      expect(await store.artwork(a.id), isNull);
      expect([store.total, store.stars, store.album.length, store.earned.length], [0, 0, 0, 0]);
    });
  });

  group('every screen fits every size', () {
    final cat = library;
    for (final e in sizes.entries) {
      for (final lang in ['ar', 'en']) {
        testWidgets('${e.key} $lang', (t) async {
          store.lang = lang;
          addTearDown(() => store.lang = 'ar');
          final d = cat.byId('c_garden')!, simple = cat.byId('circle')!;
          final item = AlbumItem(id: 'none', title: 'قطة', at: DateTime(2026), kind: 'paper');
          store.done = {'cat_sit': 11};
          final reward = Reward()
            ..stars = 7
            ..daily = true
            ..newLevel = store.levelName()
            ..badges = badges.take(2).toList()
            ..unlocked = [d];
          for (final w in <Widget>[
            const SplashScreen(),
            const HomeShell(),
            const Scaffold(body: LibraryTab()),
            CategoryScreen(categories[9]),
            const ColoringScreen(),
            CategoryScreen(categories[9], color: true),
            DetailScreen(d),
            DetailScreen(simple), //
            TutorialScreen(d), ColorScreen(info: d), const ColorScreen(), const PhotoScreen(), const BadgesScreen(), const CertificateScreen(), const SettingsScreen(),
            const ParentScreen(), ArtworkScreen(item), Scaffold(body: AlbumTab(onBrowse: () {})), Scaffold(body: FavoritesTab(onBrowse: () {})), CameraScreen(d, steps: true),
            Scaffold(body: SingleChildScrollView(child: RewardView(reward))), FinishScreen(info: simple),
          ]) {
            await show(t, w, size: e.value);
            expect(t.takeException(), isNull, reason: '$w at ${e.key}');
            if (w is SplashScreen) await t.pump(const Duration(seconds: 2));
            await close(t);
          }
        });
      }
    }
  });

  group('tracing screen', () {
    Future<CameraScreenState> open(WidgetTester t, {bool steps = false, Size size = const Size(390, 844)}) async {
      await show(t, CameraScreen(library.byId('cat_sit')!, steps: steps), size: size);
      // No camera in tests: the app offers the bright-screen mode instead.
      expect(find.text('ارسم فوق شاشة مضيئة'), findsOneWidget);
      await t.ensureVisible(find.text('ارسم فوق شاشة مضيئة'));
      await t.tap(find.text('ارسم فوق شاشة مضيئة'));
      await settle(t);
      return t.state<CameraScreenState>(find.byType(CameraScreen));
    }

    testWidgets('drag, pinch and rotate move the drawing; the lock freezes it', (t) async {
      final s = await open(t);
      final c = t.getCenter(find.byKey(const Key('gestures'))) - const Offset(60, 60);
      await t.dragFrom(c, const Offset(-70, 50));
      await t.pump();
      expect(s.transform.offset, isNot(Offset.zero));

      final a = await t.startGesture(c - const Offset(50, 0)), b = await t.startGesture(c + const Offset(50, 0));
      for (var i = 0; i < 5; i++) {
        await a.moveBy(const Offset(-8, -8));
        await b.moveBy(const Offset(8, 8));
        await t.pump();
      }
      await a.up();
      await b.up();
      await t.pump();
      expect(s.transform.scale, greaterThan(1.2));
      expect(s.transform.rotation.abs(), greaterThan(.1));

      await t.tap(find.byKey(const Key('lock')));
      await settle(t);
      expect(s.locked, isTrue);
      final before = [...overlay(t).matrix!];
      await t.dragFrom(c, const Offset(90, 90));
      final p = await t.startGesture(c - const Offset(40, 0)), q = await t.startGesture(c + const Offset(40, 0));
      await p.moveBy(const Offset(-60, 30));
      await q.moveBy(const Offset(60, -30));
      await p.up();
      await q.up();
      await settle(t);
      expect(overlay(t).matrix, before);
      await close(t);
    });

    testWidgets('opacity runs from 0 to 100% and hiding is instant', (t) async {
      await open(t);
      final slider = find.byKey(const Key('opacity'));
      final r = t.getRect(slider);
      await t.tapAt(Offset(r.left + 10, r.center.dy));
      await t.pump();
      expect(overlay(t).opacity, 1, reason: 'right-to-left slider: left end is full');
      await t.tapAt(Offset(r.right - 10, r.center.dy));
      await t.pump();
      expect(overlay(t).opacity, 0);
      await t.tap(find.byTooltip('إخفاء الرسمة'));
      await settle(t);
      expect(find.byTooltip('إظهار الرسمة'), findsOneWidget);
      await close(t);
    });

    testWidgets('steps advance up to colouring, then finishing counts the drawing', (t) async {
      await open(t, steps: true);
      final n = library.byId('cat_sit')!.steps;
      for (var i = 0; i < n; i++) {
        expect(overlay(t).step, i);
        await t.tap(find.text('الخطوة التالية'));
        await settle(t);
      }
      expect(find.text('لوّن الرسمة'), findsOneWidget);
      final before = store.total;
      await t.tap(find.byKey(const Key('finish')));
      await settle(t, 2000);
      expect(store.total, before + 1);
      expect(find.textContaining('إنجاز جديد'), findsWidgets);
      await close(t);
    });
  });

  testWidgets('painting: strokes, undo, redo, fill and save', (t) async {
    await show(t, ColorScreen(info: library.byId('circle')!));
    final s = t.state<ColorScreenState>(find.byType(ColorScreen));
    final r = t.getRect(find.byKey(const Key('board')));
    expect(s.brush, Brush.fill);
    await t.tap(find.byTooltip('قلم تلوين'));
    await t.pump();
    await t.dragFrom(r.center, const Offset(60, 30));
    await t.pump();
    expect(s.paint, isNotNull);
    expect(s.undo.length, 1);
    await t.tap(find.byTooltip('تراجع'));
    await t.pump();
    expect(s.paint, isNull);
    await t.tap(find.byTooltip('إعادة'));
    await t.pump();
    expect(s.paint, isNotNull);

    await t.tap(find.byTooltip('مسح الكل'));
    await t.pump();
    await t.tap(find.byTooltip('تعبئة'));
    await t.pump();
    await t.tapAt(r.center);
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1500)));
    await settle(t);
    expect(s.paint, isNotNull, reason: 'fill result');
    final px = (await t.runAsync(() async {
      final flat = await s.flatten();
      return img.Image.fromBytes(width: 1200, height: 1200, bytes: (await flat.toByteData())!.buffer, numChannels: 4);
    }))!;
    expect(px.getPixel(600, 600).g, lessThan(120), reason: 'inside is painted');
    expect(px.getPixel(20, 20).g, 255, reason: 'outside is untouched');

    final before = store.album.length;
    await t.tap(find.byTooltip('حفظ'));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1500)));
    await settle(t);
    expect(store.album.length, before + 1);
    // A write still pending when the test ends would block the box for good.
    await until(t, () => store.colored.containsKey('circle'), 'paint kept');
    await settle(t);

    // Coming back later brings the paint back; clearing it forgets it.
    await show(t, ColorScreen(info: library.byId('circle')!));
    await until(t, () => t.state<ColorScreenState>(find.byType(ColorScreen)).paint != null, 'paint comes back');
    await t.tap(find.byTooltip('مسح الكل'));
    await until(t, () => !store.colored.containsKey('circle'), 'cleared');
    await close(t);
  });

  testWidgets('colouring opens every drawing, locked ones too', (t) async {
    final locked = library.all.firstWhere((d) => store.isLocked(d));
    await show(
      t,
      Builder(
        builder: (c) => Scaffold(
          body: TextButton(onPressed: () => openDrawing(c, locked, color: true), child: const Text('x')),
        ),
      ),
    );
    await t.tap(find.text('x'));
    await settle(t);
    expect(find.byType(ColorScreen), findsOneWidget);
    await close(t);
  });

  testWidgets('photo turns into a drawing that can be saved', (t) async {
    final im = img.Image(width: 400, height: 400)..clear(img.ColorRgb8(240, 240, 240));
    img.fillCircle(im, x: 200, y: 200, radius: 120, color: img.ColorRgb8(200, 60, 60));
    await show(t, PhotoScreen(initial: img.encodePng(im)));
    final n = store.custom.length;
    for (var i = 0; i < 16 && find.byType(CircularProgressIndicator).evaluate().isNotEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
      await settle(t);
    }
    await t.tap(find.text('حفظ'));
    await settle(t);
    expect(store.custom.length, n + 1);
    expect(DrawingArt.parse(store.custom.first.svg!).steps, isNotEmpty);
    await close(t);
  });

  testWidgets('parents area opens only with the right answer', (t) async {
    await show(t, const SettingsScreen());
    await t.tap(find.text('قسم وليّ الأمر'));
    await settle(t);
    final sum = t.widget<Text>(find.textContaining('×')).data!.replaceAllMapped(RegExp('[\u0660-\u0669]'), (m) => '${m[0]!.codeUnitAt(0) - 0x660}');
    final f = RegExp(r'(\d+) × (\d+)').firstMatch(sum)!;
    await t.enterText(find.byType(TextField), '1');
    await t.tap(find.text('متابعة'));
    await settle(t);
    expect(find.byType(ParentScreen), findsNothing);
    await t.enterText(find.byType(TextField), '${int.parse(f[1]!) * int.parse(f[2]!)}');
    await t.tap(find.text('متابعة'));
    await settle(t);
    expect(find.byType(ParentScreen), findsOneWidget);
    await close(t);
  });

  test('Dima cheers for her own name only', () {
    store.name = 'سارة';
    expect(store.isDima, isFalse);
    store.name = 'ديمة';
    expect(store.isDima, isTrue);
    expect(levelTitle(4), 'فنان صغير');
  });
}

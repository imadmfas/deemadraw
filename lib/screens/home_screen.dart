import 'package:material_ui/material_ui.dart';

import '../core/audio.dart';
import '../core/i18n.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../engine/library.dart';
import '../widgets/common.dart';
import 'album_screens.dart';
import 'color_screen.dart';
import 'library_screens.dart';
import 'parent_screen.dart';
import 'photo_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => sound.sayName('hello'));
  }

  void _to(int i) => setState(() => _tab = i);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final size = MediaQuery.sizeOf(context), wide = size.width >= 760, short = size.height < 560;
      final items = [
        (Icons.home_rounded, t('الرئيسية', 'Home')),
        (Icons.grid_view_rounded, t('المكتبة', 'Library')),
        (Icons.favorite_rounded, t('المفضلة', 'Favourites')),
        (Icons.emoji_events_rounded, t('إنجازاتي', 'My wins')),
      ];
      final page = switch (_tab) {
        0 => HomeTab(onLibrary: () => _to(1)),
        1 => const LibraryTab(),
        2 => FavoritesTab(onBrowse: () => _to(1)),
        _ => AlbumTab(onBrowse: () => _to(1)),
      };
      final body = AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: KeyedSubtree(
          key: ValueKey(_tab),
          child: Center(
            child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1160), child: page),
          ),
        ),
      );
      return PopScope(
        canPop: _tab == 0,
        onPopInvokedWithResult: (did, _) {
          if (!did) _to(0);
        },
        child: Scaffold(
          body: SafeArea(
            bottom: false,
            child: wide
                ? Row(
                    children: [
                      NavigationRail(
                        backgroundColor: Colors.white,
                        selectedIndex: _tab,
                        onDestinationSelected: _to,
                        labelType: short ? NavigationRailLabelType.none : NavigationRailLabelType.all,
                        minWidth: short ? 72 : 96,
                        leading: short ? null : Padding(padding: const EdgeInsets.symmetric(vertical: 14), child: Image.asset('assets/images/logo.png', width: 58)),
                        indicatorColor: const Color(0xFFE9DFFE),
                        destinations: [
                          for (final (i, l) in items)
                            NavigationRailDestination(
                              icon: Icon(i, size: 30, color: C.soft),
                              selectedIcon: Icon(i, size: 30, color: C.deep),
                              label: Text(l),
                              padding: const EdgeInsets.symmetric(vertical: 6),
                            ),
                        ],
                      ),
                      Expanded(child: body),
                    ],
                  )
                : body,
          ),
          bottomNavigationBar: wide
              ? null
              : NavigationBar(
                  backgroundColor: Colors.white,
                  selectedIndex: _tab,
                  onDestinationSelected: _to,
                  indicatorColor: const Color(0xFFE9DFFE),
                  destinations: [
                    for (final (i, l) in items)
                      NavigationDestination(
                        icon: Icon(i, color: C.soft),
                        selectedIcon: Icon(i, color: C.deep),
                        label: l,
                      ),
                  ],
                ),
        ),
      );
    },
  );
}

class HomeTab extends StatelessWidget {
  const HomeTab({super.key, required this.onLibrary});
  final VoidCallback onLibrary;

  @override
  Widget build(BuildContext context) {
    final daily = library.daily(), done = store.dailyDone.contains(Store.dayKey());
    final hello = store.isArabic ? (store.iraqi ? 'أهلًا ${store.name}، شنو نرسم اليوم؟' : 'أهلًا ${store.name}، ماذا نرسم اليوم؟') : 'Hi ${store.name}, what shall we draw today?';
    final hero = Container(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(34), color: const Color(0xFFE9DFFE)),
      padding: const EdgeInsetsDirectional.fromSTEB(20, 14, 14, 16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(hello, style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w800, height: 1.35)),
              ),
              const Dima(height: 168),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: BigButton(icon: Icons.photo_camera_rounded, text: t('نرسم على الورق', 'Draw on paper'), color: const Color(0xFFDB2777), onTap: onLibrary),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: BigButton(
              icon: Icons.palette_rounded,
              text: t('نلوّن على الشاشة', 'Colour on screen'),
              color: const Color(0xFF0F766E),
              onTap: () => Navigator.push(context, go(const ColoringScreen())),
            ),
          ),
        ],
      ),
    );
    final challenge = Press(
      label: t('تحدي اليوم', "Today's challenge"),
      onTap: () => openDrawing(context, daily, daily: !done),
      child: Container(
        decoration: BoxDecoration(color: C.yellow, borderRadius: BorderRadius.circular(34)),
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 116,
              height: 116,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
              child: DrawingView(daily),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t('تحدي اليوم', "Today's challenge"), style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
                  Text(t(daily.ar, daily.en), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 6),
                  Text(
                    done ? t('أحسنت، أكملته اليوم!', 'Done for today!') : t('ثلاث نجمات إضافية بانتظارك', '3 bonus stars are waiting'),
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    Widget act(IconData i, String l, Color c, Widget page) => Expanded(
      child: Press(
        label: l,
        onTap: () => Navigator.push(context, go(page)),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 10),
          decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(28)),
          child: Column(
            children: [
              Icon(i, size: 40, color: C.ink),
              const SizedBox(height: 8),
              Text(
                l,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, height: 1.2),
              ),
            ],
          ),
        ),
      ),
    );
    final actions = Row(
      children: [
        act(Icons.auto_fix_high_rounded, t('صورة تصير رسمة', 'Photo to drawing'), const Color(0xFFBDE9FD), const PhotoScreen()),
        const SizedBox(width: 12),
        act(Icons.brush_rounded, t('لوحة حرة', 'Free painting'), const Color(0xFFBFF3DC), const ColorScreen()),
      ],
    );
    const quick = ['pets', 'princess', 'arabic', 'flowers', 'dinos', 'space', 'coloring', 'characters'];
    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth > 720;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
          children: [
            Row(
              children: [
                Press(
                  label: t('إنجازاتي', 'My progress'),
                  onTap: () => Navigator.push(context, go(const BadgesScreen())),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: C.line, width: 2),
                    ),
                    child: Row(
                      children: [
                        Text(avatars[store.avatar % avatars.length], style: const TextStyle(fontSize: 20)),
                        const SizedBox(width: 8),
                        Text('⭐ ${n(store.stars)}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                RoundIcon(Icons.shield_rounded, label: t('قسم وليّ الأمر', 'Parents'), size: 46, onTap: () => openParents(context)),
                const SizedBox(width: 8),
                RoundIcon(Icons.settings_rounded, label: t('الإعدادات', 'Settings'), size: 46, onTap: () => Navigator.push(context, go(const SettingsScreen()))),
              ],
            ),
            const SizedBox(height: 12),
            hero,
            const SizedBox(height: 12),
            if (wide)
              Row(
                children: [
                  Expanded(child: challenge),
                  const SizedBox(width: 12),
                  Expanded(child: actions),
                ],
              )
            else ...[
              challenge,
              const SizedBox(height: 12),
              actions,
            ],
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: Text(t('ماذا تحب أن ترسم؟', 'Pick something to draw'), style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
                ),
                TextButton(
                  onPressed: onLibrary,
                  child: Text(t('كل الأقسام', 'All sections'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            GridView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: categoryGrid,
              children: [for (final q in quick) CategoryTile(library.category(q))],
            ),
          ],
        );
      },
    );
  }
}

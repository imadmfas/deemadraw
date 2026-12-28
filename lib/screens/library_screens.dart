import 'package:material_ui/material_ui.dart';

import '../core/i18n.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../engine/drawing.dart';
import '../engine/library.dart';
import '../widgets/common.dart';
import 'camera_screen.dart';
import 'color_screen.dart';
import 'tutorial_screen.dart';

void openDrawing(BuildContext context, DrawingInfo d, {bool daily = false, bool color = false}) {
  if (color) {
    Navigator.push(context, go(ColorScreen(info: d)));
    return;
  }
  if (store.isLocked(d)) {
    final left = d.unlock! - store.total;
    toast(context, t('باقي ${drawings(left)} حتى تنفتح هذه الرسمة', '$left more drawings to unlock this one'));
    return;
  }
  Navigator.push(context, go(DetailScreen(d, daily: daily)));
}

class CategoryTile extends StatelessWidget {
  const CategoryTile(this.c, {super.key, this.color = false});
  final Category c;
  final bool color;
  @override
  Widget build(BuildContext context) {
    final list = library.inCategory(c.id), cover = c.cover.isEmpty ? (list.isEmpty ? null : list.first) : library.byId(c.cover);
    return Press(
      label: c.name,
      onTap: () => Navigator.push(context, go(CategoryScreen(c, color: color))),
      child: Container(
        decoration: BoxDecoration(color: c.color, borderRadius: BorderRadius.circular(28)),
        padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
        child: Column(
          children: [
            Expanded(child: cover == null ? const Icon(Icons.auto_fix_high_rounded, size: 54, color: C.deep) : DrawingView(cover, width: 6)),
            const SizedBox(height: 8),
            Text(
              c.name,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, height: 1.2),
            ),
            Text(
              drawings(list.length),
              style: const TextStyle(fontSize: 13, color: C.soft, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}

const categoryGrid = SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 200, mainAxisExtent: 196, crossAxisSpacing: 12, mainAxisSpacing: 12);

/// Every drawing in the library, ready to be coloured on the screen.
class ColoringScreen extends StatelessWidget {
  const ColoringScreen({super.key});
  @override
  Widget build(BuildContext context) => AppPage(title: t('نلوّن على الشاشة', 'Colour on screen'), child: const LibraryTab(color: true));
}

/// Library tab: search, level filter, and all sections.
class LibraryTab extends StatefulWidget {
  const LibraryTab({super.key, this.color = false});
  final bool color;
  @override
  State<LibraryTab> createState() => _LibraryTabState();
}

class _LibraryTabState extends State<LibraryTab> {
  final _q = TextEditingController();
  int _level = 0;
  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final searching = _q.text.trim().isNotEmpty || _level > 0;
    final found = searching
        ? [
            for (final d in library.search(_q.text))
              if (_level == 0 || d.level == _level) d,
          ]
        : const <DrawingInfo>[];
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
          sliver: SliverToBoxAdapter(
            child: Column(
              children: [
                TextField(
                  controller: _q,
                  onChanged: (_) => setState(() {}),
                  textInputAction: TextInputAction.search,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
                  decoration: InputDecoration(
                    hintText: t('ابحث عن رسمة، مثل: قطة', 'Search, for example: cat'),
                    prefixIcon: const Icon(Icons.search_rounded, color: C.purple),
                    suffixIcon: _q.text.isEmpty ? null : IconButton(tooltip: t('مسح', 'Clear'), icon: const Icon(Icons.close_rounded), onPressed: () => setState(_q.clear)),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(28),
                      borderSide: const BorderSide(color: C.line, width: 2),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(28),
                      borderSide: const BorderSide(color: C.line, width: 2),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                LevelFilter(_level, (v) => setState(() => _level = v)),
              ],
            ),
          ),
        ),
        if (searching && found.isEmpty)
          SliverFillRemaining(hasScrollBody: false, child: Empty(text: t('لم نجد رسمة بهذا الاسم. جرّب كلمة أخرى.', 'No drawing with that name. Try another word.')))
        else if (searching)
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverGrid.builder(
              gridDelegate: drawingGrid,
              itemCount: found.length,
              itemBuilder: (c, i) => DrawingCard(
                found[i],
                color: widget.color,
                onTap: () => openDrawing(c, found[i], color: widget.color),
              ),
            ),
          )
        else ...[
          if (widget.color) const SliverToBoxAdapter(child: _MyColored()),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverGrid(
              gridDelegate: categoryGrid,
              delegate: SliverChildListDelegate([
                if (store.custom.isNotEmpty) CategoryTile(customCategory, color: widget.color),
                for (final c in categories) CategoryTile(c, color: widget.color),
              ]),
            ),
          ),
        ],
      ],
    );
  }
}

/// What the child has coloured, newest first, to carry on with.
class _MyColored extends StatelessWidget {
  const _MyColored();
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final ids = store.colored.keys.toList()..sort((a, b) => store.colored[b]!.compareTo(store.colored[a]!));
      final list = [for (final id in ids) ?library.byId(id)];
      if (list.isEmpty) return const SizedBox();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Text(t('رسومات لوّنتها', 'Coloured so far'), style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
          ),
          SizedBox(
            height: 206,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (c, i) => SizedBox(
                width: 170,
                child: DrawingCard(list[i], key: ValueKey(list[i].id), color: true, onTap: () => openDrawing(c, list[i], color: true)),
              ),
            ),
          ),
        ],
      );
    },
  );
}

class LevelFilter extends StatelessWidget {
  const LevelFilter(this.value, this.onChanged, {super.key});
  final int value;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (var i = 0; i <= 4; i++)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: Press(
              label: i == 0 ? t('الكل', 'All') : levelTitle(i),
              onTap: () => onChanged(value == i ? 0 : i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                decoration: BoxDecoration(
                  color: value == i ? C.deep : Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: value == i ? C.deep : C.line, width: 2),
                ),
                child: Row(
                  children: [
                    Text(
                      i == 0 ? t('الكل', 'All') : levelTitle(i),
                      style: TextStyle(color: value == i ? Colors.white : C.ink, fontWeight: FontWeight.w700),
                    ),
                    if (i > 0) const SizedBox(width: 5),
                    for (var k = 0; k < i; k++) Icon(Icons.star_rounded, size: 16, color: value == i ? Colors.white : const Color(0xFFF5B301)),
                  ],
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class CategoryScreen extends StatefulWidget {
  const CategoryScreen(this.c, {super.key, this.color = false});
  final Category c;
  final bool color;
  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  int _level = 0;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final list = [
        for (final d in library.inCategory(widget.c.id))
          if (_level == 0 || d.level == _level) d,
      ];
      final sorted = widget.c.id == 'custom' || const {'arabic', 'english', 'numbers'}.contains(widget.c.id) ? list : ([...list]..sort((a, b) => a.level.compareTo(b.level)));
      return AppPage(
        title: widget.c.name,
        child: CustomScrollView(
          slivers: [
            if (widget.c.id != 'custom')
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                sliver: SliverToBoxAdapter(child: LevelFilter(_level, (v) => setState(() => _level = v))),
              ),
            if (sorted.isEmpty)
              SliverFillRemaining(hasScrollBody: false, child: Empty(text: t('لا توجد رسومات هنا بهذا المستوى.', 'No drawings at this level here.')))
            else
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverGrid.builder(
                  gridDelegate: drawingGrid,
                  itemCount: sorted.length,
                  itemBuilder: (c, i) => DrawingCard(
                    sorted[i],
                    color: widget.color,
                    onTap: () => openDrawing(c, sorted[i], color: widget.color),
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );
}

/// One drawing and the ways to enjoy it.
class DetailScreen extends StatelessWidget {
  const DetailScreen(this.d, {super.key, this.daily = false});
  final DrawingInfo d;
  final bool daily;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final cat = library.category(d.cat), times = store.done[d.id] ?? 0;
      final art = AspectRatio(
        aspectRatio: 1,
        child: Container(
          decoration: BoxDecoration(color: cat.color, borderRadius: BorderRadius.circular(36)),
          padding: const EdgeInsets.all(14),
          child: Container(
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(26)),
            padding: const EdgeInsets.all(12),
            child: Hero(tag: d.id, child: DrawingView(d, width: 4)),
          ),
        ),
      );
      final info = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            t(d.ar, d.en),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stars(d.level, size: 24),
              const SizedBox(width: 8),
              Text(
                levelTitle(d.level),
                style: const TextStyle(color: C.soft, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            times > 0
                ? t(
                    'رسمتَها من قبل ${times == 1
                            ? 'مرة واحدة'
                            : times == 2
                            ? 'مرتين'
                            : n('$times ${times < 11 ? 'مرات' : 'مرة'}')}'
                        .replaceFirst('رسمتَها', store.girl ? 'رسمتِها' : 'رسمتَها'),
                    'You drew it $times×',
                  )
                : count(d.steps + 1, 'خطوة واحدة', 'خطوتان', 'خطوات', 'خطوة', 'step'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: C.soft, fontSize: 15),
          ),
          const SizedBox(height: 18),
          BigButton(
            icon: Icons.photo_camera_rounded,
            text: t('أرسمها على الورق', 'Draw it on paper'),
            color: const Color(0xFFDB2777),
            height: 66,
            onTap: () => Navigator.push(context, go(CameraScreen(d, daily: daily))),
          ),
          const SizedBox(height: 10),
          BigButton(
            icon: Icons.palette_rounded,
            text: t('ألوّنها على الشاشة', 'Colour it on screen'),
            color: const Color(0xFF0F766E),
            height: 66,
            onTap: () => Navigator.push(context, go(ColorScreen(info: d))),
          ),
          const SizedBox(height: 10),
          BigButton(
            icon: Icons.format_list_numbered_rounded,
            text: t('خطوة بخطوة مع الكاميرا', 'Step by step with the camera'),
            onTap: () => Navigator.push(context, go(CameraScreen(d, steps: true, daily: daily))),
          ),
          const SizedBox(height: 10),
          BigButton(
            icon: Icons.school_rounded,
            text: t('علّمني أولًا', 'Teach me first'),
            filled: false,
            onTap: () => Navigator.push(context, go(TutorialScreen(d, daily: daily))),
          ),
        ],
      );
      return AppPage(
        title: cat.name,
        actions: [
          if (d.cat == 'custom')
            IconButton(
              tooltip: t('حذف', 'Delete'),
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () async {
                if (await confirm(
                      context,
                      t('حذف الرسمة؟', 'Delete drawing?'),
                      t('ستُحذف من مكتبتك نهائيًا.', 'It will be removed from your library for good.'),
                      t('حذف', 'Delete'),
                      color: Colors.red.shade600,
                    ) &&
                    context.mounted) {
                  Navigator.pop(context);
                  store.removeCustom(d);
                }
              },
            ),
          IconButton(
            tooltip: t('المفضلة', 'Favourite'),
            onPressed: () => store.toggleFavorite(d.id),
            icon: Icon(store.favorites.contains(d.id) ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: C.pink, size: 30),
          ),
          const SizedBox(width: 8),
        ],
        child: LayoutBuilder(
          builder: (_, box) {
            final wide = box.maxWidth > 640;
            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: wide
                    ? Row(
                        children: [
                          Expanded(
                            child: ConstrainedBox(
                              constraints: BoxConstraints(maxHeight: box.maxHeight - 36),
                              child: Center(child: art),
                            ),
                          ),
                          const SizedBox(width: 28),
                          Expanded(child: info),
                        ],
                      )
                    : Column(
                        children: [
                          ConstrainedBox(
                            constraints: BoxConstraints(maxHeight: box.maxHeight * .5),
                            child: art,
                          ),
                          const SizedBox(height: 14),
                          info,
                        ],
                      ),
              ),
            );
          },
        ),
      );
    },
  );
}

class FavoritesTab extends StatelessWidget {
  const FavoritesTab({super.key, required this.onBrowse});
  final VoidCallback onBrowse;
  @override
  Widget build(BuildContext context) {
    final list = [for (final id in store.favorites) ?library.byId(id)];
    if (list.isEmpty) {
      return Empty(
        text: t('اضغط على القلب في أي رسمة تحبها، وستجدها هنا.', 'Tap the heart on any drawing you love and find it here.'),
        action: t('إلى المكتبة', 'Open the library'),
        onTap: onBrowse,
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: drawingGrid,
      itemCount: list.length,
      itemBuilder: (c, i) => DrawingCard(list[i], onTap: () => openDrawing(c, list[i])),
    );
  }
}

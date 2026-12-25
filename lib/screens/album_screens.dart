import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../core/export.dart';
import '../core/i18n.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

String dateText(DateTime d) => n('${d.year}/${d.month}/${d.day}');

/// "My achievements": level, badges, certificate and the album.
class AlbumTab extends StatelessWidget {
  const AlbumTab({super.key, required this.onBrowse});
  final VoidCallback onBrowse;
  @override
  Widget build(BuildContext context) => CustomScrollView(
    slivers: [
      SliverPadding(
        padding: const EdgeInsets.all(16),
        sliver: SliverToBoxAdapter(
          child: Column(
            children: [
              const LevelCard(),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _Shortcut('🏅', t('أوسمتي', 'Badges'), n('${store.earned.length} / ${badges.length}'), const Color(0xFFFEF0C3), () => Navigator.push(context, go(const BadgesScreen()))),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: _Shortcut('📜', t('شهادتي', 'Certificate'), store.levelName(), const Color(0xFFE9DFFE), () => Navigator.push(context, go(const CertificateScreen())))),
                ],
              ),
              const SizedBox(height: 18),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(store.isArabic ? 'ألبوم إنجازات ${store.name}' : "${store.name}'s album", style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ),
      ),
      if (store.album.isEmpty)
        SliverToBoxAdapter(
          child: Empty(text: t('صوّر أول رسمة لك وستظهر هنا.', 'Photograph your first drawing and it appears here.'), action: t('نبدأ الرسم', 'Start drawing'), onTap: onBrowse),
        )
      else
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          sliver: SliverGrid.builder(
            gridDelegate: drawingGrid,
            itemCount: store.album.length,
            itemBuilder: (c, i) {
              final a = store.album[i];
              return Press(
                label: a.title,
                onTap: () => Navigator.push(c, go(ArtworkScreen(a))),
                child: Panel(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    children: [
                      Expanded(
                        child: ClipRRect(borderRadius: BorderRadius.circular(18), child: Artwork(a, thumb: true)),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        a.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(dateText(a.at), style: const TextStyle(color: C.soft, fontSize: 12)),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
    ],
  );
}

class _Shortcut extends StatelessWidget {
  const _Shortcut(this.icon, this.title, this.sub, this.color, this.onTap);
  final String icon, title, sub;
  final Color color;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Press(
    label: title,
    onTap: onTap,
    child: Panel(
      color: color,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Row(
        children: [
          Text(icon, style: const TextStyle(fontSize: 30)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                Text(
                  sub,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: C.soft, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class LevelCard extends StatelessWidget {
  const LevelCard({super.key});
  @override
  Widget build(BuildContext context) {
    final top = store.level == Store.levelStars.length - 1;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(colors: [Color(0xFF7C3AED), Color(0xFFB04DD8)]),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  store.levelName(),
                  style: const TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.w800),
                ),
              ),
              Text(
                '⭐ ${n(store.stars)}',
                style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: TweenAnimationBuilder(
              tween: Tween(begin: 0.0, end: store.levelProgress),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOut,
              builder: (_, v, _) => LinearProgressIndicator(value: v, minHeight: 14, color: C.yellow, backgroundColor: Colors.white24),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            top
                ? t('وصلت إلى أعلى مستوى!', 'You reached the top level!')
                : t(
                    'باقي ${starsText(Store.levelStars[store.level + 1] - store.stars)} للوصول إلى: ${store.levelName(store.level + 1)}',
                    '${Store.levelStars[store.level + 1] - store.stars} stars to: ${store.levelName(store.level + 1)}',
                  ),
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500, fontSize: 15),
          ),
        ],
      ),
    );
  }
}

class Artwork extends StatefulWidget {
  const Artwork(this.item, {super.key, this.thumb = false});
  final AlbumItem item;
  final bool thumb;
  @override
  State<Artwork> createState() => _ArtworkState();
}

class _ArtworkState extends State<Artwork> {
  late Future<Uint8List?> _f = store.artwork(widget.item.id);
  @override
  void didUpdateWidget(Artwork o) {
    super.didUpdateWidget(o);
    if (o.item.id != widget.item.id) _f = store.artwork(widget.item.id);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _f,
    builder: (_, s) => s.data == null
        ? ColoredBox(
            color: C.line,
            child: SizedBox.expand(child: s.connectionState == ConnectionState.done ? const Icon(Icons.broken_image_rounded, color: C.soft) : null),
          )
        : Image.memory(s.data!, fit: widget.thumb ? BoxFit.cover : BoxFit.contain, width: double.infinity, cacheWidth: widget.thumb ? 420 : null, gaplessPlayback: true),
  );
}

class ArtworkScreen extends StatelessWidget {
  const ArtworkScreen(this.a, {super.key});
  final AlbumItem a;

  static Future<void> run(BuildContext context, Future<void> Function() f, {String? done}) async {
    if (!await parentGate(context)) return;
    try {
      await f();
      if (done != null && context.mounted) toast(context, done);
    } catch (e) {
      debugPrint('export: $e');
      if (context.mounted) toast(context, t('لم تكتمل العملية. تحقق من الإذن أو مساحة التخزين.', 'That did not work. Check permission or storage.'));
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
    title: a.title,
    actions: [
      IconButton(
        tooltip: t('حذف', 'Delete'),
        icon: const Icon(Icons.delete_outline_rounded),
        onPressed: () async {
          if (await confirm(context, t('حذف الصورة؟', 'Delete picture?'), t('ستُحذف من الألبوم نهائيًا.', 'It will be removed for good.'), t('حذف', 'Delete'), color: Colors.red.shade600)) {
            await store.removeArtwork(a);
            if (context.mounted) Navigator.pop(context);
          }
        },
      ),
    ],
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Expanded(
            child: InteractiveViewer(
              maxScale: 5,
              child: Center(
                child: ClipRRect(borderRadius: BorderRadius.circular(20), child: Artwork(a)),
              ),
            ),
          ),
          const SizedBox(height: 14),
          ExportRow(bytes: () => store.artwork(a.id)),
        ],
      ),
    ),
  );
}

class ExportRow extends StatelessWidget {
  const ExportRow({super.key, required this.bytes, this.landscape = false});
  final Future<Uint8List?> Function() bytes;
  final bool landscape;
  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: 10,
    runSpacing: 10,
    children: [
      if (Export.canSaveToGallery)
        BigButton(
          icon: Icons.download_rounded,
          text: t('إلى معرض الصور', 'To gallery'),
          height: 50,
          onTap: () => ArtworkScreen.run(context, () async => Export.gallery((await bytes())!, 'dima-draw'), done: t('حُفظت في معرض الصور', 'Saved to the gallery')),
        ),
      BigButton(icon: Icons.ios_share_rounded, text: t('مشاركة', 'Share'), filled: false, height: 50, onTap: () => ArtworkScreen.run(context, () async => Export.share((await bytes())!))),
      BigButton(
        icon: Icons.print_rounded,
        text: t('طباعة', 'Print'),
        filled: false,
        height: 50,
        onTap: () => ArtworkScreen.run(context, () async => Export.printImage((await bytes())!, landscape: landscape)),
      ),
    ],
  );
}

class BadgesScreen extends StatelessWidget {
  const BadgesScreen({super.key});
  @override
  Widget build(BuildContext context) => AppPage(
    title: t('أوسمتي', 'My badges'),
    child: GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 210, mainAxisExtent: 224, crossAxisSpacing: 12, mainAxisSpacing: 12),
      itemCount: badges.length,
      itemBuilder: (_, i) {
        final b = badges[i], got = store.earned.contains(b.id), v = b.value(store).clamp(0, b.goal);
        return Panel(
          color: got ? const Color(0xFFFEF0C3) : Colors.white,
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Opacity(
                opacity: got ? 1 : .35,
                child: Text(b.icon, style: const TextStyle(fontSize: 42)),
              ),
              Text(
                t(b.ar, b.en),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              Text(
                t(b.howAr, b.howEn),
                textAlign: TextAlign.center,
                maxLines: 2,
                style: const TextStyle(fontSize: 13.5, color: C.soft, height: 1.3),
              ),
              const SizedBox(height: 6),
              if (!got) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: LinearProgressIndicator(value: v / b.goal, minHeight: 8, color: C.pink, backgroundColor: C.line),
                ),
                Text(n('$v / ${b.goal}'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              ],
            ],
          ),
        );
      },
    ),
  );
}

class CertificateScreen extends StatefulWidget {
  const CertificateScreen({super.key});
  @override
  State<CertificateScreen> createState() => _CertificateScreenState();
}

class _CertificateScreenState extends State<CertificateScreen> {
  final _key = GlobalKey();
  Future<Uint8List?> _render() async {
    final b = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final im = await b.toImage(pixelRatio: 1754 / b.size.width);
    final d = await im.toByteData(format: ui.ImageByteFormat.png);
    im.dispose();
    return d?.buffer.asUint8List();
  }

  @override
  Widget build(BuildContext context) => AppPage(
    title: t('شهادة الفنان الصغير', 'Little artist certificate'),
    child: store.total == 0
        ? Empty(
            text: t('شهادتك بانتظار أول رسمة تكملها.', 'Your certificate is waiting for your first finished drawing.'),
            pose: 'cheer',
            action: t('رجوع', 'Back'),
            onTap: () => Navigator.pop(context),
          )
        : Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  FittedBox(
                    child: RepaintBoundary(
                      key: _key,
                      child: Container(
                        width: 842,
                        height: 595,
                        color: C.cream,
                        padding: const EdgeInsets.all(22),
                        child: Container(
                          decoration: BoxDecoration(
                            border: Border.all(color: C.purple, width: 6),
                            borderRadius: BorderRadius.circular(34),
                          ),
                          padding: const EdgeInsets.all(8),
                          child: Container(
                            decoration: BoxDecoration(
                              border: Border.all(color: C.yellow, width: 3),
                              borderRadius: BorderRadius.circular(26),
                            ),
                            padding: const EdgeInsets.fromLTRB(30, 18, 30, 16),
                            child: Row(
                              children: [
                                Image.asset('assets/images/dima_cheer.png', height: 300),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        store.girl ? t('شهادة الفنانة الصغيرة', 'Little Artist Certificate') : t('شهادة الفنان الصغير', 'Little Artist Certificate'),
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w800, color: C.deep, height: 1.2),
                                      ),
                                      const SizedBox(height: 10),
                                      Text(t('يشهد تطبيق «ديمة ترسم» أن', 'DIMA Draw proudly presents this to'), style: const TextStyle(fontSize: 20)),
                                      FittedBox(
                                        child: Text(
                                          store.name,
                                          style: const TextStyle(fontSize: 58, fontWeight: FontWeight.w800, color: Color(0xFFDB2777), height: 1.35),
                                        ),
                                      ),
                                      Text(
                                        store.girl
                                            ? t(
                                                'أكملت ${drawings(store.total)} وجمعت ${starsText(store.stars)}\nووصلت إلى مستوى «${store.levelName()}»',
                                                'for finishing ${drawings(store.total)} and earning ${starsText(store.stars)}\nLevel: ${store.levelName()}',
                                              )
                                            : t(
                                                'أكمل ${drawings(store.total)} وجمع ${starsText(store.stars)}\nووصل إلى مستوى «${store.levelName()}»',
                                                'for finishing ${drawings(store.total)} and earning ${starsText(store.stars)}\nLevel: ${store.levelName()}',
                                              ),
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(fontSize: 21, height: 1.6, fontWeight: FontWeight.w500),
                                      ),
                                      const SizedBox(height: 14),
                                      Text('⭐ ⭐ ⭐ ⭐ ⭐', style: TextStyle(fontSize: 24, color: Colors.amber.shade700)),
                                      const SizedBox(height: 12),
                                      Text('${dateText(DateTime.now())}   •   DIMA Draw', style: const TextStyle(fontSize: 16, color: C.soft)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  ExportRow(bytes: _render, landscape: true),
                ],
              ),
            ),
          ),
  );
}

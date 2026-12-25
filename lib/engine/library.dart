import 'dart:convert';

import 'package:flutter/services.dart';

import '../core/i18n.dart';
import '../core/store.dart';
import 'drawing.dart';

class Category {
  const Category(this.id, this.ar, this.en, this.cover, this.color);
  final String id, ar, en, cover;
  final Color color;
  String get name => t(ar, en);
}

const _p = Color(0xFFE9DFFE), _k = Color(0xFFFDE0EF), _s = Color(0xFFD9F1FE), _y = Color(0xFFFEF0C3), _m = Color(0xFFD6F8E8);
const categories = [
  Category('pets', 'الحيوانات الأليفة', 'Pets', 'cat_face', _k),
  Category('forest', 'حيوانات الغابة', 'Forest animals', 'lion_face', _y),
  Category('birds', 'الطيور والفراشات', 'Birds & butterflies', 'butterfly1', _s),
  Category('sea', 'الأسماك والبحر', 'Sea life', 'fish1', _m),
  Category('flowers', 'الزهور والأشجار', 'Flowers & trees', 'simple_flower', _p),
  Category('fruits', 'الفواكه والخضراوات', 'Fruit & vegetables', 'strawberry', _k),
  Category('princess', 'الأميرات والقصور', 'Princesses & castles', 'princess_long', _p),
  Category('toys', 'الدمى والألعاب', 'Dolls & toys', 'teddy', _y),
  Category('houses', 'المنازل والمدن', 'Houses & cities', 'house_smile', _s),
  Category('vehicles', 'السيارات والطائرات والقطارات', 'Cars, planes & trains', 'car', _m),
  Category('sky', 'الشمس والقمر والنجوم', 'Sun, moon & stars', 'sun_tri', _y),
  Category('space', 'الفضاء والكواكب', 'Space & planets', 'rocket', _p),
  Category('dinos', 'الديناصورات', 'Dinosaurs', 'trex_baby', _m),
  Category('robots', 'الروبوتات', 'Robots', 'robot1', _s),
  Category('shapes', 'الأشكال الهندسية', 'Shapes', 'heart_happy', _k),
  Category('arabic', 'الحروف العربية', 'Arabic letters', 'arw02', _y),
  Category('english', 'الحروف الإنجليزية', 'English letters', 'enw_A', _s),
  Category('numbers', 'الأرقام', 'Numbers', 'num_ar3', _m),
  Category('ornaments', 'الزخارف الإسلامية', 'Islamic ornaments', 'rosette8', _p),
  Category('occasions', 'المناسبات والأعياد', 'Celebrations', 'lantern', _y),
  Category('characters', 'شخصيات ديمة', "Dima's characters", 'najma', _k),
  Category('coloring', 'رسومات للتلوين', 'Colouring pages', 'c_garden', _s),
];
const customCategory = Category('custom', 'رسوماتي الخاصة', 'My own drawings', '', _k);

class Library {
  List<DrawingInfo> all = [];
  Map<String, DrawingInfo> _byId = {};
  Map<String, (String, String)> _steps = {};
  final _cache = <String, Future<DrawingArt>>{};

  Future<void> load() async {
    final j = jsonDecode(await rootBundle.loadString('assets/drawings/index.json')) as Map;
    all = [for (final d in j['drawings']) DrawingInfo.fromJson(d)];
    _byId = {for (final d in all) d.id: d};
    _steps = {for (final e in (j['steps'] as Map).entries) e.key: (e.value['ar'], e.value['en'])};
  }

  DrawingInfo? byId(String id) {
    final d = _byId[id];
    if (d != null) return d;
    for (final c in store.custom) {
      if (c.id == id) return c;
    }
    return null;
  }

  List<DrawingInfo> inCategory(String c) => c == 'custom'
      ? store.custom
      : [
          for (final d in all)
            if (d.cat == c) d,
        ];

  Category category(String id) => categories.firstWhere((c) => c.id == id, orElse: () => customCategory);

  /// "ارسم الرأس" style title for a step.
  String stepTitle(String key) {
    if (key == 'color') return t('لوّن الرسمة', 'Colour the drawing');
    final s = _steps[key];
    return s == null ? t('ارسم الخطوط', 'Draw the lines') : t('نرسم ${s.$1}', "Let's draw ${s.$2}");
  }

  /// Parsed art, keeping the 80 most recently used drawings in memory.
  Future<DrawingArt> art(DrawingInfo d) {
    final hit = _cache.remove(d.id);
    final f = hit ?? (d.svg != null ? Future.value(DrawingArt.parse(d.svg!)) : rootBundle.loadString(d.asset, cache: false).then(DrawingArt.parse));
    _cache[d.id] = f;
    if (_cache.length > 80) _cache.remove(_cache.keys.first);
    return f;
  }

  /// Drops parsed drawings, for example under memory pressure.
  void trim() => _cache.clear();

  List<DrawingInfo> search(String q) {
    final k = _fold(q);
    if (k.isEmpty) return all;
    return [
      for (final d in all)
        if (_fold(d.ar).contains(k) || d.en.toLowerCase().contains(k)) d,
    ];
  }

  static String _fold(String s) => s.trim().toLowerCase().replaceAll(RegExp('[\u064B-\u0652]'), '').replaceAll(RegExp('[أإآ]'), 'ا').replaceAll('ة', 'ه').replaceAll('ى', 'ي');

  /// The same drawing for everyone on a given day; never a locked one.
  DrawingInfo daily([DateTime? day]) {
    final d = day ?? DateTime.now();
    final pool = [
      for (final x in all)
        if (x.unlock == null && !const {'arabic', 'english', 'numbers', 'shapes'}.contains(x.cat)) x,
    ];
    final k = DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(2026)).inDays;
    return pool[(k * 137) % pool.length];
  }
}

final library = Library();

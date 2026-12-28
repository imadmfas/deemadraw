import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive.dart';
import 'package:path_provider/path_provider.dart';

import '../engine/drawing.dart';

/// One saved artwork. The PNG/JPEG bytes live in the photo box under [id].
class AlbumItem {
  AlbumItem({required this.id, required this.title, required this.at, required this.kind});
  final String id, title, kind; // kind: paper | digital
  final DateTime at;

  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'at': at.millisecondsSinceEpoch, 'kind': kind};
  static AlbumItem fromJson(Map j) => AlbumItem(id: j['id'], title: j['title'], at: DateTime.fromMillisecondsSinceEpoch(j['at']), kind: j['kind']);
}

class Reward {
  int stars = 0;
  bool daily = false;
  String? newLevel;
  List<Badge> badges = [];
  List<DrawingInfo> unlocked = [];
}

class Badge {
  const Badge(this.id, this.icon, this.ar, this.en, this.howAr, this.howEn, this.goal, this.value);
  final String id, icon, ar, en, howAr, howEn;
  final int goal;
  final int Function(Store s) value;
}

final badges = <Badge>[
  Badge('first', '🌱', 'البداية الجميلة', 'Lovely start', 'أكمل أول رسمة', 'Finish your first drawing', 1, (s) => s.total),
  Badge('five', '🖍️', 'خمس رسمات', 'Five drawings', 'أكمل خمس رسمات', 'Finish 5 drawings', 5, (s) => s.total),
  Badge('ten', '🎨', 'عشر رسمات', 'Ten drawings', 'أكمل عشر رسمات', 'Finish 10 drawings', 10, (s) => s.total),
  Badge('twentyfive', '🏅', 'رسّام نشيط', 'Busy artist', 'أكمل خمسًا وعشرين رسمة', 'Finish 25 drawings', 25, (s) => s.total),
  Badge('fifty', '🏆', 'بطل الرسم', 'Drawing champion', 'أكمل خمسين رسمة', 'Finish 50 drawings', 50, (s) => s.total),
  Badge('explorer', '🧭', 'المستكشف', 'Explorer', 'ارسم من خمسة أقسام مختلفة', 'Draw from 5 sections', 5, (s) => s.sectionsTried),
  Badge('daily3', '📅', 'صديق التحدي', 'Challenge friend', 'أكمل تحدي اليوم ثلاث مرات', 'Finish 3 daily challenges', 3, (s) => s.dailyDone.length),
  Badge('daily10', '🔥', 'عاشق التحدي', 'Challenge fan', 'أكمل تحدي اليوم عشر مرات', 'Finish 10 daily challenges', 10, (s) => s.dailyDone.length),
  Badge('letters', '🔤', 'صديق الحروف', 'Letter friend', 'ارسم عشرة حروف أو أرقام', 'Draw 10 letters or numbers', 10, (s) => s.lettersDone),
  Badge('hard', '⭐', 'فنان صغير', 'Little artist', 'أكمل رسمة من المستوى الرابع', 'Finish a level 4 drawing', 1, (s) => s.hardDone),
  Badge('digital', '🖌️', 'ملوّن الشاشة', 'Screen painter', 'احفظ ثلاث لوحات رقمية', 'Save 3 digital paintings', 3, (s) => s.digitalSaved),
  Badge('photo', '📸', 'ساحر الصور', 'Photo wizard', 'حوّل صورة إلى رسمة', 'Turn a photo into a drawing', 1, (s) => s.photosMade),
];

/// Everything the app remembers. It is kept on the device only.
class Store extends ChangeNotifier {
  Box<String>? _box;
  LazyBox<Uint8List>? _photos;

  // settings
  String name = 'ديمة', lang = 'ar';
  int avatar = 0, sessionMinutes = 0;
  bool girl = true, voice = true, iraqi = true, sounds = true, unlockAll = false, hdCamera = false, seenIntro = false;

  // progress
  int stars = 0, digitalSaved = 0, photosMade = 0, secondsDrawn = 0;
  Map<String, int> done = {}; // drawing id -> times finished
  Map<String, int> doneLevel = {}, doneCat = {};
  Set<String> favorites = {}, dailyDone = {}, earned = {};

  /// Drawings coloured on screen: id -> when last touched. The paint itself
  /// lives in the photo box, so it is erased together with the photos.
  Map<String, int> colored = {};
  List<AlbumItem> album = [];
  List<DrawingInfo> custom = [];

  bool get isArabic => lang == 'ar';
  bool get isDima => name.trim() == 'ديمة' || name.trim() == 'ديما' || name.trim().toLowerCase() == 'dima';
  int get total => done.values.fold(0, (a, b) => a + b);
  int get sectionsTried => doneCat.keys.where((k) => k != 'custom').length;
  int get lettersDone => (doneCat['arabic'] ?? 0) + (doneCat['english'] ?? 0) + (doneCat['numbers'] ?? 0);
  int get hardDone => doneLevel['4'] ?? 0;

  static const levelStars = [0, 10, 30, 70, 150];
  int get level => levelStars.lastIndexWhere((s) => stars >= s);
  double get levelProgress {
    if (level == levelStars.length - 1) return 1;
    final a = levelStars[level], b = levelStars[level + 1];
    return (stars - a) / (b - a);
  }

  String levelName([int? l]) {
    final i = l ?? level;
    if (!isArabic) return const ['Little drawer', 'Friend of colours', 'Royal brush', 'Creative artist', 'Drawing star'][i];
    return girl
        ? const ['الرسامة الصغيرة', 'صديقة الألوان', 'أميرة الريشة', 'الفنانة المبدعة', 'نجمة الرسم'][i]
        : const ['الرسام الصغير', 'صديق الألوان', 'أمير الريشة', 'الفنان المبدع', 'نجم الرسم'][i];
  }

  Future<void> open({String? path}) async {
    if (!kIsWeb) Hive.init(path ?? (await getApplicationSupportDirectory()).path);
    _box = await Hive.openBox<String>('app');
    _photos = await Hive.openLazyBox<Uint8List>('photos');
    _load();
  }

  void _load() {
    final raw = _box?.get('state');
    if (raw == null) return;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      name = j['name'] ?? name;
      lang = j['lang'] ?? lang;
      avatar = j['avatar'] ?? 0;
      sessionMinutes = j['session'] ?? 0;
      girl = j['girl'] ?? true;
      voice = j['voice'] ?? true;
      iraqi = j['iraqi'] ?? true;
      sounds = j['sounds'] ?? true;
      unlockAll = j['unlockAll'] ?? false;
      hdCamera = j['hd'] ?? false;
      seenIntro = j['intro'] ?? false;
      stars = j['stars'] ?? 0;
      digitalSaved = j['digital'] ?? 0;
      photosMade = j['photos'] ?? 0;
      secondsDrawn = j['seconds'] ?? 0;
      done = Map<String, int>.from(j['done'] ?? {});
      doneLevel = Map<String, int>.from(j['doneLevel'] ?? {});
      doneCat = Map<String, int>.from(j['doneCat'] ?? {});
      favorites = Set<String>.from(j['fav'] ?? []);
      dailyDone = Set<String>.from(j['daily'] ?? []);
      earned = Set<String>.from(j['badges'] ?? []);
      colored = Map<String, int>.from(j['colored'] ?? {});
      album = [for (final a in j['album'] ?? []) AlbumItem.fromJson(a)];
      custom = [for (final c in j['custom'] ?? []) DrawingInfo.fromJson(c)];
    } catch (e) {
      debugPrint('Stored state unreadable, starting fresh: $e');
    }
  }

  Future<void> save() async {
    notifyListeners();
    await _box?.put(
      'state',
      jsonEncode({
        'name': name, 'lang': lang, 'avatar': avatar, 'session': sessionMinutes, 'girl': girl, 'voice': voice, //
        'iraqi': iraqi, 'sounds': sounds, 'unlockAll': unlockAll, 'hd': hdCamera, 'intro': seenIntro, 'stars': stars,
        'digital': digitalSaved, 'photos': photosMade, 'seconds': secondsDrawn, 'done': done, 'doneLevel': doneLevel,
        'doneCat': doneCat, 'fav': [...favorites], 'daily': [...dailyDone], 'badges': [...earned], 'colored': colored,
        'album': [for (final a in album) a.toJson()], 'custom': [for (final c in custom) c.toJson()],
      }),
    );
  }

  void update(void Function() change) {
    change();
    save();
  }

  void toggleFavorite(String id) => update(() => favorites.contains(id) ? favorites.remove(id) : favorites.add(id));

  bool isLocked(DrawingInfo d) => d.unlock != null && !unlockAll && total < d.unlock!;

  static String dayKey([DateTime? d]) {
    final x = d ?? DateTime.now();
    return '${x.year}-${x.month}-${x.day}';
  }

  /// Records a finished drawing and works out everything it earned.
  Reward complete(DrawingInfo d, {bool isDaily = false, List<DrawingInfo> library = const []}) {
    final r = Reward()..stars = d.level;
    final before = total, lvl = level;
    done[d.id] = (done[d.id] ?? 0) + 1;
    doneLevel['${d.level}'] = (doneLevel['${d.level}'] ?? 0) + 1;
    doneCat[d.cat] = (doneCat[d.cat] ?? 0) + 1;
    if (isDaily && dailyDone.add(dayKey())) {
      r.daily = true;
      r.stars += 3;
    }
    stars += r.stars;
    if (level > lvl) r.newLevel = levelName();
    if (!unlockAll) {
      r.unlocked = [
        for (final x in library)
          if (x.unlock != null && x.unlock! > before && x.unlock! <= total) x,
      ];
    }
    r.badges = _newBadges();
    save();
    return r;
  }

  List<Badge> _newBadges() => [
    for (final b in badges)
      if (b.value(this) >= b.goal && earned.add(b.id)) b,
  ];

  Future<AlbumItem> addArtwork(Uint8List bytes, String title, String kind) async {
    final a = AlbumItem(id: 'a${DateTime.now().microsecondsSinceEpoch}', title: title, at: DateTime.now(), kind: kind);
    await _photos?.put(a.id, bytes);
    album.insert(0, a);
    if (kind == 'digital') digitalSaved++;
    _newBadges();
    await save();
    return a;
  }

  Future<Uint8List?> artwork(String id) async => _photos?.get(id);

  Future<Uint8List?> coloring(String id) async => colored.containsKey(id) ? _photos?.get('c:$id') : null;

  /// Keeps the paint of an unfinished colouring; null forgets it.
  Future<void> saveColoring(String id, Uint8List? png) async {
    if (png == null) {
      if (colored.remove(id) == null) return;
      await _photos?.delete('c:$id');
    } else {
      await _photos?.put('c:$id', png);
      colored[id] = DateTime.now().millisecondsSinceEpoch;
    }
    await save();
  }

  Future<void> removeArtwork(AlbumItem a) async {
    album.remove(a);
    await _photos?.delete(a.id);
    await save();
  }

  void addCustom(DrawingInfo d) => update(() {
    custom.insert(0, d);
    photosMade++;
    _newBadges();
  });

  void removeCustom(DrawingInfo d) => update(() {
    custom.remove(d);
    favorites.remove(d.id);
    if (colored.remove(d.id) != null) _photos?.delete('c:${d.id}');
  });

  Future<void> deletePhotos() async {
    album = [];
    colored = {};
    await _photos?.clear();
    await _photos?.compact();
    await save();
  }

  Future<void> deleteEverything() async {
    await deletePhotos();
    stars = digitalSaved = photosMade = secondsDrawn = 0;
    done = {};
    doneLevel = {};
    doneCat = {};
    favorites = {};
    dailyDone = {};
    earned = {};
    custom = [];
    await save();
    await _box?.compact();
  }
}

final store = Store();

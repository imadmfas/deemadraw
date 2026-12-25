import 'store.dart';

/// Inline bilingual strings: both languages stay next to where they are used.
String t(String ar, String en) => store.isArabic ? ar : en;

/// Digits in the script the child reads at school.
String n(Object v) {
  final s = '$v';
  if (!store.isArabic) return s;
  return s.replaceAllMapped(RegExp(r'\d'), (m) => String.fromCharCode(0x660 + int.parse(m[0]!)));
}

/// Arabic counted noun: 1, 2, 3-10, 11+.
String count(int v, String one, String two, String few, String many, String en) {
  if (!store.isArabic) return '$v $en${v == 1 ? '' : 's'}';
  final r = v % 100;
  return switch (v) {
    1 => one,
    2 => two,
    _ => r >= 3 && r <= 10 ? '${n(v)} $few' : '${n(v)} $many',
  };
}

String drawings(int v) => count(v, 'رسمة واحدة', 'رسمتان', 'رسمات', 'رسمة', 'drawing');
String starsText(int v) => count(v, 'نجمة واحدة', 'نجمتان', 'نجمات', 'نجمة', 'star');
String minutes(int v) => count(v, 'دقيقة واحدة', 'دقيقتان', 'دقائق', 'دقيقة', 'minute');

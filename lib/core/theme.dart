import 'package:material_ui/material_ui.dart';

abstract final class C {
  static const purple = Color(0xFF8B5CF6), pink = Color(0xFFF472B6), sky = Color(0xFF38BDF8);
  static const yellow = Color(0xFFFCD34D), mint = Color(0xFF6EE7B7), cream = Color(0xFFFFF9F2);
  static const ink = Color(0xFF3B2F63), soft = Color(0xFF6F6494), deep = Color(0xFF6D3FE0);
  static const line = Color(0xFFEDE4F7);
  static const brand = [purple, pink, sky, yellow, mint];
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'Tajawal',
    scaffoldBackgroundColor: C.cream,
    colorScheme: ColorScheme.fromSeed(seedColor: C.purple, primary: C.deep, secondary: C.pink, surface: Colors.white, onSurface: C.ink),
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: C.ink, displayColor: C.ink, fontFamily: 'Tajawal'),
    appBarTheme: const AppBarTheme(
      backgroundColor: C.cream,
      foregroundColor: C.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.w800, fontSize: 21, color: C.ink),
    ),
    sliderTheme: const SliderThemeData(activeTrackColor: C.purple, inactiveTrackColor: C.line, thumbColor: C.deep, trackHeight: 8),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: C.ink,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      contentTextStyle: const TextStyle(fontFamily: 'Tajawal', fontSize: 16, fontWeight: FontWeight.w500, color: Colors.white),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
  );
}

import 'package:flutter/material.dart';

const amber = Color(0xFFFEB11F);
const muted = Color(0xFFAFB1B9);
const ink = Color(0xFF0D1017);
const greenAccent = Color(0xFF3FE2A3);
const redAccent = Color(0xFFFE5153);

final themeMode = ValueNotifier<ThemeMode>(ThemeMode.dark);

ThemeData buildTheme(Brightness b) {
  final d = b == Brightness.dark;
  final bg = d ? ink : const Color(0xFFF6F7F9);
  final cardColor = d ? const Color(0xFF1C2029) : Colors.white;
  return ThemeData(
    useMaterial3: true,
    brightness: b,
    scaffoldBackgroundColor: bg,
    colorScheme: ColorScheme.fromSeed(seedColor: amber, brightness: b).copyWith(
      primary: amber,
      onPrimary: ink,
      surface: bg,
      secondaryContainer: amber,
      onSecondaryContainer: ink,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: bg,
      surfaceTintColor: Colors.transparent,
    ),
    cardTheme: CardThemeData(
      color: cardColor,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: d ? const Color(0xFF20242F) : const Color(0xFFE9EBF0),
      border: OutlineInputBorder(
        borderSide: BorderSide.none,
        borderRadius: BorderRadius.circular(24),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(46),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: d ? const Color(0xFF161A23) : Colors.white,
      indicatorColor: amber,
    ),
  );
}

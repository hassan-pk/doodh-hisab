import 'package:flutter/material.dart';

abstract final class DairyColors {
  static const cream = Color(0xFFFFF9EF);
  static const green = Color(0xFF24594C);
  static const ink = Color(0xFF243F35);
  static const sage = Color(0xFFE7EFE3);
  static const gold = Color(0xFFF6CA68);
}

ThemeData dairyTheme() => ThemeData(
  useMaterial3: true,
  fontFamilyFallback: const ['Urdu'],
  scaffoldBackgroundColor: DairyColors.cream,
  colorScheme: ColorScheme.fromSeed(
    seedColor: DairyColors.green,
    primary: DairyColors.green,
    surface: DairyColors.cream,
  ),
  textTheme: const TextTheme(
    bodyLarge: TextStyle(fontSize: 18, color: DairyColors.ink),
    bodyMedium: TextStyle(fontSize: 16, color: DairyColors.ink),
    titleLarge: TextStyle(
      fontSize: 24,
      fontWeight: FontWeight.w700,
      color: DairyColors.ink,
    ),
    headlineMedium: TextStyle(
      fontSize: 28,
      fontWeight: FontWeight.w800,
      color: DairyColors.ink,
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size(56, 64),
      textStyle: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(56, 56),
      textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
    contentPadding: const EdgeInsets.all(18),
  ),
  navigationBarTheme: const NavigationBarThemeData(
    backgroundColor: Colors.white,
    indicatorColor: DairyColors.sage,
    labelTextStyle: WidgetStatePropertyAll(
      TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
    ),
  ),
);

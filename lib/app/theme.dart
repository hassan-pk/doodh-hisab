import 'package:flutter/material.dart';
import '../shared/truck_art.dart';

/// Screens are teal and paint their own text. Sheets and dialogs are cream,
/// which is what the default text colour is chosen for.
ThemeData truckTheme() => ThemeData(
  useMaterial3: true,
  fontFamily: 'Baloo',
  fontFamilyFallback: const ['Urdu'],
  scaffoldBackgroundColor: TruckColors.teal,
  colorScheme: ColorScheme.fromSeed(
    seedColor: TruckColors.teal,
    primary: TruckColors.teal,
    onPrimary: TruckColors.cream,
    secondary: TruckColors.rose,
    surface: TruckColors.cream,
    onSurface: TruckColors.teal,
  ),
  textTheme: const TextTheme(
    bodyLarge: TextStyle(fontSize: 18, color: TruckColors.teal),
    bodyMedium: TextStyle(fontSize: 16, color: TruckColors.teal),
  ),
  bottomSheetTheme: const BottomSheetThemeData(
    backgroundColor: TruckColors.cream,
    modalBackgroundColor: TruckColors.cream,
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size(56, 60),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
  ),
);

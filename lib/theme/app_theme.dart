import 'package:flutter/material.dart';

class AppTheme {
  static const cream = Color(0xFFF7F2EA);
  static const navy = Color(0xFF1C2B5A);
  static const orange = Color(0xFFFF7A1A);

  static final ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    colorScheme: const ColorScheme(
      brightness: Brightness.light,
      primary: navy,
      onPrimary: Colors.white,
      secondary: orange,
      onSecondary: Colors.white,
      error: Color(0xFFB3261E),
      onError: Colors.white,
      surface: cream,
      onSurface: navy,
    ),
    scaffoldBackgroundColor: cream,
    appBarTheme: const AppBarTheme(
      centerTitle: false,
      backgroundColor: cream,
      foregroundColor: navy,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: orange,
      foregroundColor: Colors.white,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: cream,
      indicatorColor: navy.withValues(alpha: 0.10),
      labelTextStyle: WidgetStateProperty.all(
        const TextStyle(color: navy, fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      labelStyle: const TextStyle(color: navy),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE4DACE)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE4DACE)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: orange, width: 1.6),
      ),
    ),
    cardTheme: const CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
    ),
  );
}

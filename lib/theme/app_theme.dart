import 'package:flutter/material.dart';

class AppTheme {
  static const cream = Color(0xFFF7F2EA);
  static const navy = Color(0xFF1C2B5A);
  static const orange = Color(0xFFFF7A1A);
  static const muted = Color(0xFF85899A);
  static const line = Color(0xFFECE5DB);

  static final ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    fontFamily: 'Roboto',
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
      titleTextStyle: TextStyle(color: navy, fontSize: 19, fontWeight: FontWeight.w900, letterSpacing: -.3),
    ),
    textTheme: const TextTheme(
      headlineLarge: TextStyle(color: navy, fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: -.8),
      headlineMedium: TextStyle(color: navy, fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: -.6),
      titleLarge: TextStyle(color: navy, fontSize: 18, fontWeight: FontWeight.w900),
      titleMedium: TextStyle(color: navy, fontSize: 15, fontWeight: FontWeight.w800),
      bodyLarge: TextStyle(color: navy, fontSize: 14),
      bodyMedium: TextStyle(color: navy, fontSize: 13),
      bodySmall: TextStyle(color: muted, fontSize: 11),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: orange,
      foregroundColor: Colors.white,
      elevation: 4,
      shape: StadiumBorder(),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: orange.withValues(alpha: .13),
      labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
        color: navy,
        fontSize: 11,
        fontWeight: states.contains(WidgetState.selected) ? FontWeight.w900 : FontWeight.w600,
      )),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
      labelStyle: const TextStyle(color: navy, fontSize: 13, fontWeight: FontWeight.w600),
      hintStyle: const TextStyle(color: muted, fontSize: 13),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: line)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: line)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: orange, width: 1.7)),
      errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFB3261E))),
      focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFB3261E), width: 1.5)),
    ),
    cardTheme: const CardThemeData(color: Colors.white, elevation: 0, margin: EdgeInsets.zero),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: navy,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: navy,
        side: const BorderSide(color: line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        minimumSize: const Size.fromHeight(48),
      ),
    ),
  );

  static final ThemeData darkTheme = lightTheme.copyWith(
    brightness: Brightness.dark,
    colorScheme: const ColorScheme(
      brightness: Brightness.dark,
      primary: Color(0xFFFFA45C),
      onPrimary: Color(0xFF1B2442),
      secondary: orange,
      onSecondary: Colors.white,
      error: Color(0xFFFF8A80),
      onError: Color(0xFF3B0808),
      surface: Color(0xFF20283D),
      onSurface: Color(0xFFF7F2EA),
    ),
    scaffoldBackgroundColor: const Color(0xFF111827),
    appBarTheme: const AppBarTheme(
      centerTitle: false,
      backgroundColor: Color(0xFF111827),
      foregroundColor: Color(0xFFF7F2EA),
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(color: Color(0xFFF7F2EA), fontSize: 19, fontWeight: FontWeight.w900),
    ),
    textTheme: const TextTheme(
      headlineLarge: TextStyle(color: Color(0xFFF7F2EA), fontSize: 28, fontWeight: FontWeight.w900),
      headlineMedium: TextStyle(color: Color(0xFFF7F2EA), fontSize: 24, fontWeight: FontWeight.w900),
      titleLarge: TextStyle(color: Color(0xFFF7F2EA), fontSize: 18, fontWeight: FontWeight.w900),
      titleMedium: TextStyle(color: Color(0xFFF7F2EA), fontSize: 15, fontWeight: FontWeight.w800),
      bodyLarge: TextStyle(color: Color(0xFFF7F2EA), fontSize: 14),
      bodyMedium: TextStyle(color: Color(0xFFE0E5EF), fontSize: 13),
      bodySmall: TextStyle(color: Color(0xFFADB5C7), fontSize: 11),
    ),
    cardTheme: const CardThemeData(color: Color(0xFF20283D), elevation: 0, margin: EdgeInsets.zero),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFF20283D),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
      labelStyle: const TextStyle(color: Color(0xFFF7F2EA), fontSize: 13, fontWeight: FontWeight.w600),
      hintStyle: const TextStyle(color: Color(0xFFADB5C7), fontSize: 13),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFF3B4660))),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFF3B4660))),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: orange, width: 1.7)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: const Color(0xFF20283D),
      indicatorColor: orange.withValues(alpha: .2),
      labelTextStyle: WidgetStateProperty.all(const TextStyle(color: Color(0xFFF7F2EA), fontSize: 11, fontWeight: FontWeight.w700)),
    ),
  );
}

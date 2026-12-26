import 'package:flutter/material.dart';

/// Token visual dari design.md (feature-agnostic).
abstract final class ValuaTheme {
  static const Color bgBase = Color(0xFF050608);
  static const Color nav = Color(0xFF0B0C10);
  static const Color card = Color(0xFF101116);
  static const Color raised = Color(0xFF16171D);
  static const Color border = Color(0x14FFFFFF);
  static const Color inset = Color(0x0FFFFFFF);
  static const Color main = Color(0xFFF5F5F7);
  static const Color secondary = Color(0xA3F5F5F7);
  static const Color subtle = Color(0x94F5F5F7);
  static const Color inverseInk = Color(0xFF050608);
  static const Color link = Color(0xFF7FB2FF);
  static const Color focus = Color(0xFF7FB2FF);
  static const Color success = Color(0xFF30D158);
  static const Color warning = Color(0xFFFF9F0A);
  static const Color danger = Color(0xFFFF453A);
  static const Color step = Color(0xFF4A58F0);
  static const Color safeTint = Color(0xFF12301D);
  static const Color blueTint = Color(0xFF182B52);

  static const double radiusCard = 28;
  static const double radiusTile = 24;
  static const double radiusControl = 14;
  static const double gap = 16;
  static const double sectionGap = 24;

  static ThemeData get data => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bgBase,
        colorScheme: const ColorScheme.dark(
          surface: card,
          primary: link,
          onPrimary: inverseInk,
          error: danger,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: nav,
          foregroundColor: main,
          elevation: 0,
          scrolledUnderElevation: 0,
          toolbarHeight: 64,
          titleTextStyle: TextStyle(
            color: main,
            fontSize: 19,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.02,
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: nav,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          hintStyle: const TextStyle(color: subtle, fontSize: 15),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(radiusControl),
            borderSide: const BorderSide(color: Color(0x24FFFFFF)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(radiusControl),
            borderSide: const BorderSide(color: Color(0x24FFFFFF)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(radiusControl),
            borderSide: const BorderSide(color: focus, width: 1.5),
          ),
        ),
        textTheme: const TextTheme(
          headlineLarge: TextStyle(
            color: main,
            fontSize: 32,
            fontWeight: FontWeight.w800,
            height: 1.05,
            letterSpacing: -0.04,
          ),
          headlineMedium: TextStyle(
            color: main,
            fontSize: 24,
            fontWeight: FontWeight.w800,
            height: 1.1,
            letterSpacing: -0.03,
          ),
          titleLarge: TextStyle(
            color: main,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            height: 1.2,
            letterSpacing: -0.02,
          ),
          titleMedium: TextStyle(
            color: main,
            fontSize: 16,
            fontWeight: FontWeight.w600,
            height: 1.35,
          ),
          bodyLarge: TextStyle(color: main, fontSize: 16, height: 1.5),
          bodyMedium: TextStyle(color: secondary, fontSize: 15, height: 1.5),
          bodySmall: TextStyle(color: subtle, fontSize: 13, height: 1.4),
          labelLarge: TextStyle(color: main, fontSize: 15, fontWeight: FontWeight.w600),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: main,
            foregroundColor: inverseInk,
            minimumSize: const Size.fromHeight(52),
            shape: const StadiumBorder(),
            textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            backgroundColor: Color(0x1AFFFFFF),
            foregroundColor: main,
            side: BorderSide.none,
            minimumSize: const Size.fromHeight(52),
            shape: const StadiumBorder(),
            textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
        switchTheme: SwitchThemeData(
          thumbColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.selected) ? main : secondary),
          trackColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.selected) ? step : raised),
        ),
      );

  static BoxDecoration cardDecoration({Color? borderColor, double width = 1}) => BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(radiusCard),
        border: Border.all(color: borderColor ?? inset, width: width),
      );

  static String rupiah(num value) {
    final rounded = value.round();
    final sign = rounded < 0 ? '-' : '';
    final digits = rounded.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
      buffer.write(digits[i]);
    }
    return 'Rp $sign$buffer';
  }

  static String rupiahDesimal(double value) {
    final hasFraction = (value - value.round()).abs() > 0.005;
    return hasFraction ? '${rupiah(value)},${((value - value.truncate()) * 100).round().toString().padLeft(2, '0')}' : rupiah(value);
  }
}

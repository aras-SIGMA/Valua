import 'package:flutter/material.dart';

abstract final class ValuaTheme {
  static const Color canvas = Color(0xFFF6F8F5);
  static const Color card = Color(0xFFFFFFFF);
  static const Color inset = Color(0xFFEFF3EE);
  static const Color insetBorder = Color(0xFFDCE6DC);
  static const Color ink = Color(0xFF101612);
  static const Color muted = Color(0xFF5A665E);
  static const Color green = Color(0xFF0B8A5B);
  static const Color greenDeep = Color(0xFF076B46);
  static const Color greenSoft = Color(0xFFE2F4EA);
  static const Color greenBright = Color(0xFF16C47F);
  static const Color danger = Color(0xFFD43F3A);
  static const Color warning = Color(0xFF9A570C);
  static const Color warningSoft = Color(0xFFFDF2DF);

  static const double radiusCard = 24;
  static const double radiusControl = 12;
  static const double spaceXs = 4;
  static const double spaceSm = 8;
  static const double spaceMd = 12;
  static const double spaceLg = 16;
  static const double spaceXl = 24;
  static const double gap = 16;
  static const double sectionGap = 24;

  static ThemeData get data => ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: canvas,
        colorScheme: const ColorScheme.light(
          surface: card,
          primary: green,
          onPrimary: Colors.white,
          error: danger,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: canvas,
          foregroundColor: ink,
          elevation: 0,
          scrolledUnderElevation: 0,
          toolbarHeight: 56,
          titleTextStyle: TextStyle(
            color: ink,
            fontSize: 19,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.02,
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: inset,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          hintStyle: const TextStyle(color: muted, fontSize: 15),
          labelStyle: const TextStyle(color: greenDeep, fontSize: 13, fontWeight: FontWeight.w700),
          floatingLabelStyle: const TextStyle(color: greenDeep, fontSize: 13, fontWeight: FontWeight.w700),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(radiusControl),
            borderSide: const BorderSide(color: insetBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(radiusControl),
            borderSide: const BorderSide(color: insetBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(radiusControl),
            borderSide: const BorderSide(color: green, width: 1.5),
          ),
        ),
        textTheme: const TextTheme(
          headlineLarge: TextStyle(
            color: ink,
            fontSize: 32,
            fontWeight: FontWeight.w800,
            height: 1.06,
            letterSpacing: -0.04,
          ),
          headlineMedium: TextStyle(
            color: ink,
            fontSize: 26,
            fontWeight: FontWeight.w800,
            height: 1.1,
            letterSpacing: -0.03,
          ),
          titleLarge: TextStyle(
            color: ink,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            height: 1.2,
            letterSpacing: -0.02,
          ),
          titleMedium: TextStyle(color: ink, fontSize: 16, fontWeight: FontWeight.w700, height: 1.35),
          bodyLarge: TextStyle(color: ink, fontSize: 16, height: 1.5),
          bodyMedium: TextStyle(color: muted, fontSize: 14, height: 1.5),
          bodySmall: TextStyle(color: muted, fontSize: 12, height: 1.4),
          labelLarge: TextStyle(color: ink, fontSize: 15, fontWeight: FontWeight.w700),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: green,
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(54),
            shape: const StadiumBorder(),
            textStyle: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            backgroundColor: inset,
            foregroundColor: greenDeep,
            side: const BorderSide(color: insetBorder),
            minimumSize: const Size.fromHeight(50),
            shape: const StadiumBorder(),
            textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: card,
          indicatorColor: greenSoft,
          labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
                color: states.contains(WidgetState.selected) ? greenDeep : muted,
                fontSize: 12,
                fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w600,
              )),
          iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
                color: states.contains(WidgetState.selected) ? greenDeep : muted,
                size: 22,
              )),
          height: 70,
          elevation: 0,
        ),
        switchTheme: SwitchThemeData(
          thumbColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.selected) ? Colors.white : muted),
          trackColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.selected) ? green : insetBorder),
        ),
      );

  static BoxDecoration cardDecoration({Color? borderColor, double width = 1}) => BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(radiusCard),
        border: Border.all(color: borderColor ?? const Color(0xFFE5ECE4), width: width),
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
    return hasFraction
        ? '${rupiah(value)},${((value - value.truncate()) * 100).round().toString().padLeft(2, '0')}'
        : rupiah(value);
  }
}

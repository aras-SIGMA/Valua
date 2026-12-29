import 'package:flutter/material.dart';

@immutable
class ValuaColors extends ThemeExtension<ValuaColors> {
  final Color canvasTop;
  final Color canvasBottom;
  final Color orbPrimary;
  final Color orbSecondary;
  final Color card;
  final Color cardSolid;
  final Color cardBorder;
  final Color cardShadow;
  final Color heroStart;
  final Color heroEnd;
  final Color inset;
  final Color insetBorder;
  final Color ink;
  final Color muted;
  final Color green;
  final Color greenDeep;
  final Color greenSoft;
  final Color onGreen;
  final Color danger;
  final Color dangerSoft;
  final Color warning;
  final Color warningSoft;
  final Color navBar;
  final Color navBarBorder;

  const ValuaColors({
    required this.canvasTop,
    required this.canvasBottom,
    required this.orbPrimary,
    required this.orbSecondary,
    required this.card,
    required this.cardSolid,
    required this.cardBorder,
    required this.cardShadow,
    required this.heroStart,
    required this.heroEnd,
    required this.inset,
    required this.insetBorder,
    required this.ink,
    required this.muted,
    required this.green,
    required this.greenDeep,
    required this.greenSoft,
    required this.onGreen,
    required this.danger,
    required this.dangerSoft,
    required this.warning,
    required this.warningSoft,
    required this.navBar,
    required this.navBarBorder,
  });

  static const light = ValuaColors(
    canvasTop: Color(0xFFF2FAF5),
    canvasBottom: Color(0xFFE4F2EA),
    orbPrimary: Color(0x88A7E8C6),
    orbSecondary: Color(0x77C8F0DA),
    card: Color(0xCCFFFFFF),
    cardSolid: Color(0xFFFFFFFF),
    cardBorder: Color(0xE6FFFFFF),
    cardShadow: Color(0x180F442C),
    heroStart: Color(0xE0D4F2E1),
    heroEnd: Color(0xD8F2FBF6),
    inset: Color(0xC2E6F3EB),
    insetBorder: Color(0x280E8A5C),
    ink: Color(0xFF102119),
    muted: Color(0xFF4B6357),
    green: Color(0xFF0E8A5C),
    greenDeep: Color(0xFF096845),
    greenSoft: Color(0x240E8A5C),
    onGreen: Color(0xFFFFFFFF),
    danger: Color(0xFFC93632),
    dangerSoft: Color(0x1FC93632),
    warning: Color(0xFF9A570C),
    warningSoft: Color(0xE6FDF0D9),
    navBar: Color(0xCCFAFEFB),
    navBarBorder: Color(0x240E8A5C),
  );

  static const dark = ValuaColors(
    canvasTop: Color(0xFF0B140F),
    canvasBottom: Color(0xFF0F1C15),
    orbPrimary: Color(0x3318A86E),
    orbSecondary: Color(0x29117D52),
    card: Color(0xBF16241C),
    cardSolid: Color(0xFF17261E),
    cardBorder: Color(0x22A7F3D0),
    cardShadow: Color(0x66000000),
    heroStart: Color(0xD9153D2B),
    heroEnd: Color(0xCC16261E),
    inset: Color(0xB80D1712),
    insetBorder: Color(0x24A7F3D0),
    ink: Color(0xFFEDF6F1),
    muted: Color(0xFF98B2A4),
    green: Color(0xFF22C582),
    greenDeep: Color(0xFF6EE7B7),
    greenSoft: Color(0x2922C582),
    onGreen: Color(0xFF072015),
    danger: Color(0xFFFF7068),
    dangerSoft: Color(0x29FF7068),
    warning: Color(0xFFFFB84D),
    warningSoft: Color(0x26FF9F0A),
    navBar: Color(0xCC111E17),
    navBarBorder: Color(0x22A7F3D0),
  );

  static ValuaColors of(BuildContext context) =>
      Theme.of(context).extension<ValuaColors>() ?? light;

  @override
  ValuaColors copyWith({
    Color? canvasTop,
    Color? canvasBottom,
    Color? orbPrimary,
    Color? orbSecondary,
    Color? card,
    Color? cardSolid,
    Color? cardBorder,
    Color? cardShadow,
    Color? heroStart,
    Color? heroEnd,
    Color? inset,
    Color? insetBorder,
    Color? ink,
    Color? muted,
    Color? green,
    Color? greenDeep,
    Color? greenSoft,
    Color? onGreen,
    Color? danger,
    Color? dangerSoft,
    Color? warning,
    Color? warningSoft,
    Color? navBar,
    Color? navBarBorder,
  }) =>
      ValuaColors(
        canvasTop: canvasTop ?? this.canvasTop,
        canvasBottom: canvasBottom ?? this.canvasBottom,
        orbPrimary: orbPrimary ?? this.orbPrimary,
        orbSecondary: orbSecondary ?? this.orbSecondary,
        card: card ?? this.card,
        cardSolid: cardSolid ?? this.cardSolid,
        cardBorder: cardBorder ?? this.cardBorder,
        cardShadow: cardShadow ?? this.cardShadow,
        heroStart: heroStart ?? this.heroStart,
        heroEnd: heroEnd ?? this.heroEnd,
        inset: inset ?? this.inset,
        insetBorder: insetBorder ?? this.insetBorder,
        ink: ink ?? this.ink,
        muted: muted ?? this.muted,
        green: green ?? this.green,
        greenDeep: greenDeep ?? this.greenDeep,
        greenSoft: greenSoft ?? this.greenSoft,
        onGreen: onGreen ?? this.onGreen,
        danger: danger ?? this.danger,
        dangerSoft: dangerSoft ?? this.dangerSoft,
        warning: warning ?? this.warning,
        warningSoft: warningSoft ?? this.warningSoft,
        navBar: navBar ?? this.navBar,
        navBarBorder: navBarBorder ?? this.navBarBorder,
      );

  @override
  ValuaColors lerp(ThemeExtension<ValuaColors>? other, double t) {
    if (other is! ValuaColors) return this;
    return ValuaColors(
      canvasTop: Color.lerp(canvasTop, other.canvasTop, t)!,
      canvasBottom: Color.lerp(canvasBottom, other.canvasBottom, t)!,
      orbPrimary: Color.lerp(orbPrimary, other.orbPrimary, t)!,
      orbSecondary: Color.lerp(orbSecondary, other.orbSecondary, t)!,
      card: Color.lerp(card, other.card, t)!,
      cardSolid: Color.lerp(cardSolid, other.cardSolid, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
      cardShadow: Color.lerp(cardShadow, other.cardShadow, t)!,
      heroStart: Color.lerp(heroStart, other.heroStart, t)!,
      heroEnd: Color.lerp(heroEnd, other.heroEnd, t)!,
      inset: Color.lerp(inset, other.inset, t)!,
      insetBorder: Color.lerp(insetBorder, other.insetBorder, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      green: Color.lerp(green, other.green, t)!,
      greenDeep: Color.lerp(greenDeep, other.greenDeep, t)!,
      greenSoft: Color.lerp(greenSoft, other.greenSoft, t)!,
      onGreen: Color.lerp(onGreen, other.onGreen, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerSoft: Color.lerp(dangerSoft, other.dangerSoft, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSoft: Color.lerp(warningSoft, other.warningSoft, t)!,
      navBar: Color.lerp(navBar, other.navBar, t)!,
      navBarBorder: Color.lerp(navBarBorder, other.navBarBorder, t)!,
    );
  }
}

abstract final class ValuaTheme {
  static const double radiusCard = 26;
  static const double radiusControl = 14;
  static const double spaceXs = 4;
  static const double spaceSm = 8;
  static const double spaceMd = 12;
  static const double spaceLg = 16;
  static const double spaceXl = 24;
  static const double gap = 16;
  static const double sectionGap = 24;

  static ThemeData get data => light;
  static ThemeData get light => _buildTheme(Brightness.light, ValuaColors.light);
  static ThemeData get dark => _buildTheme(Brightness.dark, ValuaColors.dark);

  static ThemeData _buildTheme(Brightness brightness, ValuaColors c) => ThemeData(
        useMaterial3: true,
        brightness: brightness,
        fontFamily: 'Manrope',
        scaffoldBackgroundColor: Colors.transparent,
        extensions: <ThemeExtension<dynamic>>[c],
        colorScheme: ColorScheme(
          brightness: brightness,
          primary: c.green,
          onPrimary: c.onGreen,
          secondary: c.greenDeep,
          onSecondary: c.onGreen,
          error: c.danger,
          onError: Colors.white,
          surface: c.cardSolid,
          onSurface: c.ink,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: c.inset,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          hintStyle: TextStyle(color: c.muted, fontSize: 14),
          labelStyle: TextStyle(color: c.greenDeep, fontSize: 12, fontWeight: FontWeight.w700),
          floatingLabelStyle: TextStyle(color: c.greenDeep, fontSize: 12, fontWeight: FontWeight.w700),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(radiusControl),
            borderSide: BorderSide(color: c.insetBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(radiusControl),
            borderSide: BorderSide(color: c.insetBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(radiusControl),
            borderSide: BorderSide(color: c.green, width: 1.5),
          ),
        ),
        textTheme: TextTheme(
          headlineLarge: TextStyle(
            color: c.ink,
            fontSize: 28,
            fontWeight: FontWeight.w800,
            height: 1.1,
            letterSpacing: -0.03,
          ),
          headlineMedium: TextStyle(
            color: c.ink,
            fontSize: 22,
            fontWeight: FontWeight.w800,
            height: 1.15,
            letterSpacing: -0.025,
          ),
          titleLarge: TextStyle(
            color: c.ink,
            fontSize: 20,
            fontWeight: FontWeight.w800,
            height: 1.2,
            letterSpacing: -0.02,
          ),
          titleMedium: TextStyle(color: c.ink, fontSize: 16, fontWeight: FontWeight.w700, height: 1.35),
          bodyLarge: TextStyle(color: c.ink, fontSize: 15, height: 1.5),
          bodyMedium: TextStyle(color: c.muted, fontSize: 14, height: 1.5),
          bodySmall: TextStyle(color: c.muted, fontSize: 12, height: 1.4),
          labelLarge: TextStyle(color: c.ink, fontSize: 14, fontWeight: FontWeight.w700),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: c.green,
            foregroundColor: c.onGreen,
            minimumSize: const Size.fromHeight(52),
            shape: const StadiumBorder(),
            textStyle: const TextStyle(fontFamily: 'Manrope', fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            backgroundColor: c.inset,
            foregroundColor: c.greenDeep,
            side: BorderSide(color: c.insetBorder),
            minimumSize: const Size.fromHeight(48),
            shape: const StadiumBorder(),
            textStyle: const TextStyle(fontFamily: 'Manrope', fontSize: 14, fontWeight: FontWeight.w700),
          ),
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: c.cardSolid,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusCard)),
          titleTextStyle: TextStyle(fontFamily: 'Manrope', color: c.ink, fontSize: 18, fontWeight: FontWeight.w800),
          contentTextStyle: TextStyle(fontFamily: 'Manrope', color: c.muted, fontSize: 14, height: 1.5),
        ),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: brightness == Brightness.dark ? c.ink : const Color(0xFF102119),
          contentTextStyle: TextStyle(
            fontFamily: 'Manrope',
            color: brightness == Brightness.dark ? c.canvasTop : Colors.white,
            fontWeight: FontWeight.w600,
          ),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          indicatorColor: c.greenSoft,
          labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
                fontFamily: 'Manrope',
                color: states.contains(WidgetState.selected) ? c.greenDeep : c.muted,
                fontSize: 11,
                fontWeight: states.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w600,
              )),
          iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
                color: states.contains(WidgetState.selected) ? c.greenDeep : c.muted,
                size: 22,
              )),
          height: 68,
          elevation: 0,
        ),
        switchTheme: SwitchThemeData(
          thumbColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.selected) ? c.onGreen : c.muted),
          trackColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.selected) ? c.green : c.insetBorder),
        ),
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

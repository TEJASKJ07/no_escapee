import 'package:flutter/material.dart';

class HorizonColors {
  static const Color mistBg = Color(0xFFCDD5D6);
  static const Color cream = Color(0xFFF6EFE3);
  static const Color creamDeep = Color(0xFFEAE1D2);
  static const Color creamLight = Color(0xFFFAF6EF);
  static const Color creamLine = Color(0xFFD5C8B5);
  static const Color slate = Color(0xFF21333B);
  static const Color slateMid = Color(0xFF344A54);
  static const Color slateSoft = Color(0xFF556B73);
  static const Color sage = Color(0xFF7D9492);
  static const Color peach = Color(0xFFE5B488);
  static const Color apricot = Color(0xFFD98752);
  static const Color terracotta = Color(0xFFB84C35);
  static const Color umber = Color(0xFF7B4337);
  static const Color pine = Color(0xFF1A282E);
  static const Color inkDark = Color(0xFF1C2C33);
  static const Color inkMuted = Color(0xFF58666A);
  static const Color inkLight = Color(0xFFF7F0E4);
  static const Color inkLightMuted = Color(0xFFC8D2CF);
}

ThemeData buildHorizonTheme() {
  const ColorScheme scheme = ColorScheme.light(
    primary: HorizonColors.terracotta,
    onPrimary: HorizonColors.inkLight,
    secondary: HorizonColors.slate,
    onSecondary: HorizonColors.inkLight,
    surface: HorizonColors.cream,
    onSurface: HorizonColors.inkDark,
    error: HorizonColors.terracotta,
    onError: HorizonColors.inkLight,
    outline: HorizonColors.creamLine,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: HorizonColors.mistBg,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: HorizonColors.inkDark,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: HorizonColors.terracotta),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: HorizonColors.slate,
        foregroundColor: HorizonColors.inkLight,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: HorizonColors.slate,
        side: const BorderSide(color: HorizonColors.creamLine),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: HorizonColors.creamLight.withValues(alpha: 0.72),
      selectedColor: HorizonColors.slate,
      secondarySelectedColor: HorizonColors.slate,
      disabledColor: HorizonColors.creamDeep,
      side: BorderSide(color: Colors.white.withValues(alpha: 0.55)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      labelStyle: const TextStyle(
        color: HorizonColors.inkDark,
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
      ),
      secondaryLabelStyle: const TextStyle(
        color: HorizonColors.inkLight,
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
      ),
      checkmarkColor: HorizonColors.inkLight,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
        return states.contains(WidgetState.selected)
            ? HorizonColors.cream
            : HorizonColors.slateSoft;
      }),
      trackColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
        return states.contains(WidgetState.selected)
            ? HorizonColors.terracotta
            : HorizonColors.creamDeep;
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith((
        Set<WidgetState> states,
      ) {
        return states.contains(WidgetState.selected)
            ? Colors.transparent
            : HorizonColors.creamLine;
      }),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: HorizonColors.creamLight,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: HorizonColors.creamLine),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: HorizonColors.creamLine),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: HorizonColors.slate, width: 1.4),
      ),
      labelStyle: const TextStyle(color: HorizonColors.inkMuted),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: HorizonColors.slate,
      contentTextStyle: const TextStyle(color: HorizonColors.inkLight),
      actionTextColor: HorizonColors.peach,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dividerTheme: const DividerThemeData(
      color: HorizonColors.creamLine,
      thickness: 1,
    ),
  );
}

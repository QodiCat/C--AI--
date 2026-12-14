import "package:flutter/material.dart";

abstract final class ClosetColors {
  static const ink = Color(0xFF191C21);
  static const muted = Color(0xFF626B77);
  static const line = Color(0xFFE4E8ED);
  static const mist = Color(0xFFF4F6F8);
  static const silver = Color(0xFFCFD5DD);
}

const _fonts = ["Noto Sans CJK SC", "sans-serif"];

ThemeData buildAppTheme() {
  const ink = ClosetColors.ink;
  const muted = ClosetColors.muted;
  const mist = ClosetColors.mist;
  const line = ClosetColors.line;
  const radius = BorderRadius.all(Radius.circular(14));
  const field =
      OutlineInputBorder(borderRadius: radius, borderSide: BorderSide.none);
  const button = RoundedRectangleBorder(borderRadius: radius);
  const scheme = ColorScheme.light(
    primary: ink,
    onPrimary: Colors.white,
    primaryContainer: line,
    onPrimaryContainer: ink,
    secondary: muted,
    onSecondary: Colors.white,
    secondaryContainer: line,
    onSecondaryContainer: ink,
    tertiary: muted,
    tertiaryContainer: mist,
    onTertiaryContainer: ink,
    surface: Colors.white,
    onSurface: ink,
    onSurfaceVariant: muted,
    surfaceTint: Colors.transparent,
    surfaceDim: line,
    surfaceBright: Colors.white,
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: mist,
    surfaceContainer: mist,
    surfaceContainerHigh: line,
    surfaceContainerHighest: line,
    outline: muted,
    outlineVariant: line,
    inverseSurface: ink,
    onInverseSurface: Colors.white,
    inversePrimary: line,
  );

  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: Colors.white,
    fontFamilyFallback: _fonts,
    textTheme: const TextTheme(
      headlineMedium: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w700,
          letterSpacing: .5,
          color: ink),
      titleLarge:
          TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: ink),
      bodyLarge: TextStyle(fontSize: 16, height: 1.5, color: ink),
    ),
    appBarTheme: const AppBarThemeData(
      backgroundColor: Colors.white,
      foregroundColor: ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
          fontFamilyFallback: _fonts,
          fontSize: 19,
          fontWeight: FontWeight.w600,
          color: ink),
    ),
    cardTheme: const CardThemeData(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(18)),
          side: BorderSide(color: line)),
    ),
    dialogTheme: const DialogThemeData(backgroundColor: Colors.white),
    bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.white, modalBackgroundColor: Colors.white),
    dividerTheme: const DividerThemeData(color: line, thickness: 1),
    inputDecorationTheme: const InputDecorationThemeData(
      filled: true,
      fillColor: mist,
      border: field,
      enabledBorder: field,
      focusedBorder: OutlineInputBorder(
          borderRadius: radius, borderSide: BorderSide(color: ink, width: 1.4)),
      errorBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: Color(0xFFBA1A1A))),
      hintStyle: TextStyle(fontSize: 14, color: muted),
    ),
    chipTheme: const ChipThemeData(
      shape: StadiumBorder(),
      side: BorderSide.none,
      backgroundColor: mist,
      selectedColor: line,
      secondarySelectedColor: line,
      labelStyle: TextStyle(
          fontFamilyFallback: _fonts, color: ink, fontWeight: FontWeight.w500),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 72,
      elevation: 0,
      backgroundColor: Colors.white,
      indicatorColor: ink,
      indicatorShape: const StadiumBorder(),
      iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
          size: 22,
          color: states.contains(WidgetState.selected) ? Colors.white : muted)),
      labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
            fontFamilyFallback: _fonts,
            fontSize: 11,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected) ? ink : muted,
          )),
    ),
    filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
            minimumSize: const Size(0, 50),
            shape: button,
            textStyle: const TextStyle(
                fontFamilyFallback: _fonts,
                fontSize: 15,
                fontWeight: FontWeight.w600))),
    outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
            shape: button, side: const BorderSide(color: ClosetColors.silver))),
  );
}

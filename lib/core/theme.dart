import 'package:flutter/material.dart';

const _accent = Color(0xFF2E6B5A);
const _accentDark = Color(0xFF8CC7B2);

/// Neutral surfaces with one accent for actions and selection.
ThemeData appTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final accent = dark ? _accentDark : _accent;
  final onAccent = dark ? const Color(0xFF00382A) : Colors.white;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: Colors.grey,
        brightness: brightness,
        dynamicSchemeVariant: DynamicSchemeVariant.monochrome,
      ).copyWith(
        primary: accent,
        onPrimary: onAccent,
        secondaryContainer: dark
            ? const Color(0xFF23473C)
            : const Color(0xFFD5E9E1),
        onSecondaryContainer: dark
            ? const Color(0xFFD5E9E1)
            : const Color(0xFF0F3327),
      );
  const shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(8)),
  );
  return ThemeData(
    colorScheme: scheme,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      titleTextStyle: TextStyle(
        color: scheme.onSurface,
        fontSize: 20,
        fontWeight: FontWeight.w700,
      ),
    ),
    cardTheme: const CardThemeData(margin: EdgeInsets.zero, shape: shape),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: shape,
        minimumSize: const Size(64, 48),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: shape,
        minimumSize: const Size(64, 48),
      ),
    ),
    segmentedButtonTheme: const SegmentedButtonThemeData(
      style: ButtonStyle(shape: WidgetStatePropertyAll(shape)),
    ),
  );
}

import 'package:material_ui/material_ui.dart';

import '../game/engine.dart';

abstract final class Palette {
  static const night = Color(0xFF0E1117);
  static const surface = Color(0xFF171C26);
  static const surfaceHigh = Color(0xFF212838);
  static const line = Color(0xFF2E3647);
  static const text = Color(0xFFE8ECF2);
  static const muted = Color(0xFF8C95A8);
  static const agent = Color(0xFF36C9A7);
  static const infiltrator = Color(0xFFF0435A);
  static const signal = Color(0xFFF2B84B);

  static Color of(Role role) => role == Role.agent ? agent : infiltrator;
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Palette.signal,
    brightness: Brightness.dark,
    surface: Palette.surface,
    primary: Palette.signal,
    onPrimary: Palette.night,
    secondary: Palette.agent,
    error: Palette.infiltrator,
  );
  final base = ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    brightness: Brightness.dark,
  );
  final text = base.textTheme.apply(
    bodyColor: Palette.text,
    displayColor: Palette.text,
  );
  return base.copyWith(
    scaffoldBackgroundColor: Palette.night,
    textTheme: text.copyWith(
      displaySmall: text.displaySmall?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: 4,
      ),
      headlineMedium: text.headlineMedium?.copyWith(
        fontWeight: FontWeight.w700,
      ),
      headlineSmall: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
      labelLarge: text.labelLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: 1.2,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          letterSpacing: 1,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        foregroundColor: Palette.text,
        side: const BorderSide(color: Palette.line, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Palette.surfaceHigh,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
  );
}

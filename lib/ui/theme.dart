import 'package:material_ui/material_ui.dart';

/// Direction « Affiches placardées »: a concrete wall, Party posters in
/// red, black and cream, and the Network's answers sprayed in khaki stencil.
abstract final class Palette {
  static const wall = Color(0xFF1A1A17);
  static const paper = Color(0xFFEDE4CF);
  static const ink = Color(0xFF141414);
  static const text = paper;
  static const soft = Color(0xFFC2B9A3);
  static const muted = Color(0xFF9C947F);
  static const dim = Color(0xFF6E6857);
  static const line = Color(0xFF4A4A40);
  static const paperMuted = Color(0xFF5A5546);

  /// The Party: infiltrators. Solid red blocks and an eye.
  static const party = Color(0xFFE8291E);

  /// Red text on the dark wall, readable at small sizes.
  static const partyText = Color(0xFFFF6B5E);

  /// The Network: resistants. Khaki outline and an antenna.
  static const network = Color(0xFF9FC27F);

  /// Danger tape, leader and rejections.
  static const danger = Color(0xFFE2B53C);
}

abstract final class Fonts {
  static const anton = 'Anton';
  static const stencil = 'SairaStencil';
  static const archivo = 'Archivo';
}

/// Propaganda headline: Anton capitals.
TextStyle anton(
  double size, {
  Color color = Palette.text,
  double spacing = 0,
  double? height,
}) => TextStyle(
  fontFamily: Fonts.anton,
  fontSize: size,
  color: color,
  letterSpacing: spacing,
  height: height,
);

/// The resistance's spray-painted stencil.
TextStyle stencil(
  double size, {
  Color color = Palette.network,
  double spacing = 1,
  double? height,
}) => TextStyle(
  fontFamily: Fonts.stencil,
  fontSize: size,
  color: color,
  letterSpacing: spacing,
  height: height,
);

/// Small spaced-out capitals, as on official notices.
TextStyle label({
  Color color = Palette.muted,
  double size = 12,
  double spacing = 3,
}) => TextStyle(
  fontFamily: Fonts.archivo,
  fontSize: size,
  fontWeight: FontWeight.w800,
  letterSpacing: spacing,
  color: color,
);

/// Running text.
TextStyle body({
  Color color = Palette.soft,
  double size = 15,
  FontWeight weight = FontWeight.w600,
}) => TextStyle(
  fontFamily: Fonts.archivo,
  fontSize: size,
  fontWeight: weight,
  height: 1.45,
  color: color,
);

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Palette.network,
    brightness: Brightness.dark,
    surface: Palette.wall,
    primary: Palette.paper,
    onPrimary: Palette.ink,
    secondary: Palette.network,
    error: Palette.party,
  );
  final base = ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    brightness: Brightness.dark,
    fontFamily: Fonts.archivo,
  );
  return base.copyWith(
    scaffoldBackgroundColor: Palette.wall,
    textTheme: base.textTheme.apply(
      bodyColor: Palette.text,
      displayColor: Palette.text,
      fontFamily: Fonts.archivo,
    ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: Palette.network,
      selectionColor: Color(0x559FC27F),
      selectionHandleColor: Palette.network,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: Palette.ink,
      hintStyle: TextStyle(color: Palette.dim, fontWeight: FontWeight.w600),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: Palette.line, width: 2),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: Palette.line, width: 2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: Palette.paper, width: 2),
      ),
      contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Palette.ink : Palette.muted,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Palette.network : Palette.ink,
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Palette.line),
    ),
    expansionTileTheme: const ExpansionTileThemeData(
      iconColor: Palette.soft,
      collapsedIconColor: Palette.soft,
      shape: Border(),
      collapsedShape: Border(),
    ),
  );
}

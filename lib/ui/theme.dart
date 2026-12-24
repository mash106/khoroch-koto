import 'package:flutter/material.dart';

/// Colours taken from a shapla pond: mist, deep water, and one lily.
/// Change a colour here and it changes on every page.
class Palette {
  final Color page, sheet, ink, soft, line, water, deep, lily, warn;

  /// One quiet colour per category, used for the leaf marks and bars.
  final List<Color> leaves;

  const Palette({
    required this.page,
    required this.sheet,
    required this.ink,
    required this.soft,
    required this.line,
    required this.water,
    required this.deep,
    required this.lily,
    required this.warn,
    required this.leaves,
  });

  static const day = Palette(
    page: Color(0xFFE1EAE6),
    sheet: Color(0xFFF0F5F2),
    ink: Color(0xFF1D302E),
    soft: Color(0xFF526560),
    line: Color(0xFFC0CFC9),
    water: Color(0xFF84AEA8),
    deep: Color(0xFF2B625D),
    lily: Color(0xFF9E4262),
    warn: Color(0xFF85540F),
    leaves: [
      Color(0xFF5E8C6A), Color(0xFF4C7F96), Color(0xFF8A7BA8),
      Color(0xFFB08A3E), Color(0xFFB56B82), Color(0xFF6FA3A0),
      Color(0xFFA06A4C), Color(0xFF82918C),
    ],
  );

  static const night = Palette(
    page: Color(0xFF13201F),
    sheet: Color(0xFF1C2D2B),
    ink: Color(0xFFD9E5E0),
    soft: Color(0xFF94A8A2),
    line: Color(0xFF2C413E),
    water: Color(0xFF2F5C58),
    deep: Color(0xFF8CC2BA),
    lily: Color(0xFFDC92AA),
    warn: Color(0xFFD8AE68),
    leaves: [
      Color(0xFF86B391), Color(0xFF7BAAC0), Color(0xFFAFA2CB),
      Color(0xFFCFAE6A), Color(0xFFD194A8), Color(0xFF8FBFBC),
      Color(0xFFC79679), Color(0xFFA2B0AB),
    ],
  );

  Color leaf(int categoryId) => leaves[(categoryId - 1) % leaves.length];
}

extension PaletteContext on BuildContext {
  Palette get c => Theme.of(this).brightness == Brightness.dark
      ? Palette.night
      : Palette.day;
}

/// The leaf shape: two round corners and two sharp ones.
const leafShape = BorderRadius.only(
  topLeft: Radius.circular(18),
  topRight: Radius.circular(4),
  bottomRight: Radius.circular(18),
  bottomLeft: Radius.circular(4),
);

ThemeData buildTheme(Palette p, Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: Palette.day.deep,
    brightness: brightness,
  ).copyWith(
    primary: p.deep,
    onPrimary: dark ? p.page : Colors.white,
    surface: p.page,
    onSurface: p.ink,
    onSurfaceVariant: p.soft,
    outline: p.soft,
    outlineVariant: p.line,
    error: p.lily,
    surfaceContainerLow: p.sheet,
    surfaceContainer: p.sheet,
    surfaceContainerHigh: p.sheet,
    surfaceContainerHighest: p.sheet,
  );

  TextStyle style(double size, FontWeight weight, Color color, double height) =>
      TextStyle(
        fontFamily: 'HindSiliguri',
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
      );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: 'HindSiliguri',
    scaffoldBackgroundColor: p.page,
    textTheme: TextTheme(
      displayMedium: style(50, FontWeight.w500, p.ink, 1.1),
      headlineSmall: style(26, FontWeight.w500, p.ink, 1.25),
      titleLarge: style(21, FontWeight.w600, p.ink, 1.3),
      titleMedium: style(17, FontWeight.w600, p.ink, 1.35),
      bodyLarge: style(17, FontWeight.w400, p.ink, 1.4),
      bodyMedium: style(15, FontWeight.w400, p.ink, 1.45),
      bodySmall: style(14, FontWeight.w400, p.soft, 1.4),
      labelLarge: style(16, FontWeight.w600, p.ink, 1.3),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(72, 48),
        shape: const RoundedRectangleBorder(borderRadius: leafShape),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: p.deep,
        minimumSize: const Size(48, 48),
      ),
    ),
  );
}

/// The same look for every text box.
InputDecoration fieldLook(BuildContext context, {String? label, String? hint}) {
  final c = context.c;
  OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
        borderRadius: leafShape,
        borderSide: BorderSide(color: color, width: width),
      );
  return InputDecoration(
    labelText: label,
    hintText: hint,
    hintStyle: TextStyle(color: c.soft),
    labelStyle: TextStyle(color: c.soft),
    filled: true,
    fillColor: c.sheet,
    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
    enabledBorder: border(c.line, 1),
    focusedBorder: border(c.deep, 1.5),
    errorBorder: border(c.lily, 1),
    focusedErrorBorder: border(c.lily, 1.5),
  );
}

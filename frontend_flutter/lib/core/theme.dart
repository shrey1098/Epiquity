import 'package:material_ui/material_ui.dart';

/// Indigo dye and marigold.
///
/// [up] and [down] are only for price moves, and always come with an arrow or a sign,
/// because red and green look alike to colour-blind people. [cold] and [hot] are only
/// for "fell too fast" and "rose too fast".
class Palette extends ThemeExtension<Palette> {
  const Palette({
    required this.ground,
    required this.surface,
    required this.raised,
    required this.line,
    required this.text,
    required this.muted,
    required this.accent,
    required this.cold,
    required this.hot,
    required this.coldSoft,
    required this.coldStrong,
    required this.hotSoft,
    required this.hotStrong,
    required this.up,
    required this.down,
  });

  final Color ground, surface, raised, line, text, muted, accent, cold, hot, up, down;

  /// Backgrounds, mixed by hand: orange over indigo at low opacity turns to mud.
  final Color coldSoft, coldStrong, hotSoft, hotStrong;

  /// Text on [accent], in both themes.
  static const ink = Color(0xFF10163D);

  static const dark = Palette(
    ground: Color(0xFF0D1230),
    surface: Color(0xFF161C45),
    raised: Color(0xFF212959),
    line: Color(0xFF2E3769),
    text: Color(0xFFF3F4FF),
    muted: Color(0xFFA7AED8),
    accent: Color(0xFFFFA726),
    cold: Color(0xFF7391FF),
    hot: Color(0xFFFF8F3A),
    coldSoft: Color(0xFF1B2766),
    coldStrong: Color(0xFF3F5BD9),
    hotSoft: Color(0xFF43234A),
    hotStrong: Color(0xFFC2512B),
    up: Color(0xFF35CDA0),
    down: Color(0xFFFF7088),
  );

  static const light = Palette(
    ground: Color(0xFFF1F3FA),
    surface: Color(0xFFFFFFFF),
    raised: Color(0xFFE5E9F6),
    line: Color(0xFFD5DAEC),
    text: Color(0xFF10163D),
    muted: Color(0xFF565E8A),
    accent: Color(0xFFFFA726),
    cold: Color(0xFF3B5BDB),
    hot: Color(0xFFC96A00),
    coldSoft: Color(0xFFDDE4FF),
    coldStrong: Color(0xFF93A9FF),
    hotSoft: Color(0xFFFFE6CC),
    hotStrong: Color(0xFFFFAE66),
    up: Color(0xFF08805F),
    down: Color(0xFFC4224A),
  );

  Color move(num change) => change < 0 ? down : up;

  @override
  Palette copyWith() => this;

  @override
  Palette lerp(Palette? other, double t) => t < 0.5 || other == null ? this : other;
}

extension PaletteOf on BuildContext {
  Palette get c => Theme.of(this).extension<Palette>()!;

  /// False when the phone is set to reduce motion.
  bool get moves => !MediaQuery.disableAnimationsOf(this);
}

/// Anek, one typeface drawn for both Latin and Devanagari.
abstract final class Type {
  static TextStyle _style(double size, double weight, double width, double height, [bool figures = false]) => TextStyle(
        fontFamily: 'Anek',
        fontSize: size,
        height: height,
        fontWeight: FontWeight.values[(weight / 100).round().clamp(1, 9) - 1],
        fontVariations: [FontVariation('wght', weight), FontVariation('wdth', width)],
        fontFeatures: figures ? const [FontFeature.tabularFigures()] : null,
      );

  static final price = _style(68, 640, 78, 1, true);
  static final display = _style(38, 700, 84, 1.1);
  static final title = _style(25, 680, 88, 1.2);
  static final heading = _style(19, 660, 94, 1.3);
  static final body = _style(16.5, 430, 100, 1.45);
  static final strong = _style(16.5, 620, 98, 1.4);
  static final figure = _style(17, 600, 92, 1.3, true);
  static final small = _style(14, 460, 100, 1.4);
}

ThemeData themeFor(Brightness brightness) {
  final p = brightness == Brightness.dark ? Palette.dark : Palette.light;
  return ThemeData(
    brightness: brightness,
    fontFamily: 'Anek',
    scaffoldBackgroundColor: p.ground,
    colorScheme: ColorScheme.fromSeed(seedColor: p.accent, brightness: brightness).copyWith(
      primary: p.accent,
      onPrimary: Palette.ink,
      surface: p.surface,
      onSurface: p.text,
      error: p.down,
    ),
    extensions: [p],
    textTheme: TextTheme(bodyMedium: Type.body.copyWith(color: p.text)),
    textSelectionTheme: TextSelectionThemeData(cursorColor: p.accent, selectionHandleColor: p.accent),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
    }),
  );
}

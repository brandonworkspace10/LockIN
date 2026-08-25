import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Locked In — light base, ember accent.
class LI {
  static const bg = Color(0xFFF5F6F3);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceAlt = Color(0xFFEDEFEA);
  static const thumb = Color(0xFFE4E7E0);
  static const ink = Color(0xFF15171C);
  static const accent = Color(0xFFFF6B4A);
  static const accentHi = Color(0xFFFF8567);
  static const accentDeep = Color(0xFFC2410C);
  static const accentSoft = Color(0xFFFFF0EA);
  static const violet = Color(0xFF6A58E0);
  static const amber = Color(0xFFA9690C);
  static const green = Color(0xFF1E9E5A);

  static Color inkA(double o) => Color.fromRGBO(21, 23, 28, o);
  static Color accentA(double o) => Color.fromRGBO(255, 107, 74, o);

  static Color get border => inkA(0.10);
  static Color get borderStrong => inkA(0.12);

  static TextStyle display(double size, {FontWeight w = FontWeight.w600, Color? c}) =>
      GoogleFonts.spaceGrotesk(
        fontSize: size,
        fontWeight: w,
        letterSpacing: -size * 0.02,
        color: c ?? ink,
      );

  static TextStyle text(double size, {FontWeight w = FontWeight.w500, Color? c, double? h}) =>
      GoogleFonts.manrope(fontSize: size, fontWeight: w, color: c ?? ink, height: h);

  static ThemeData theme() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: bg,
      colorScheme: ColorScheme.fromSeed(seedColor: accent, primary: accent),
    );
    return base.copyWith(textTheme: GoogleFonts.manropeTextTheme(base.textTheme));
  }

  /// Standard card container used across every screen.
  static BoxDecoration card({Color? bg, Color? borderColor, double radius = 16}) => BoxDecoration(
        color: bg ?? surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor ?? border),
      );
}

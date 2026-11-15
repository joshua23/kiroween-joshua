import 'package:flutter/material.dart';

import '../domain/models.dart';

/// The single shared theme definition. Colors are inspired by the CaptainDash
/// look: deep navy space, gold glow, electric blue HUD lines, plus comic ink
/// and paper for panels and balloons.
class Palette {
  static const deepNavy = Color(0xFF060E24);
  static const navy = Color(0xFF0E1E46);
  static const navyLight = Color(0xFF1B3270);
  static const gold = Color(0xFFF5B82E);
  static const goldDeep = Color(0xFFC98A0C);
  static const electricBlue = Color(0xFF2EA8FF);
  static const cyanGlow = Color(0xFF8BE3FF);
  static const ink = Color(0xFF0A0A12);
  static const paper = Color(0xFFFFF4DC);
  static const signalRed = Color(0xFFE63946);
  static const mint = Color(0xFF3DDC97);
  static const ashGrey = Color(0xFF8A93A6);
  static const skin = Color(0xFFF2C29B);

  static const outline = 3.0;

  static Color category(RuleCategory c) => switch (c) {
        RuleCategory.legal => signalRed,
        RuleCategory.cultural => gold,
        RuleCategory.educational => electricBlue,
      };

  static Color theme(LevelTheme t) => switch (t) {
        LevelTheme.creation => gold,
        LevelTheme.speech => electricBlue,
        LevelTheme.movement => mint,
        LevelTheme.combined => signalRed,
      };

  static const titleFonts = ['Impact', 'Arial Black', 'Helvetica Neue', 'PingFang SC', 'Noto Sans SC', 'sans-serif'];
  static const bodyFonts = ['Helvetica Neue', 'Arial', 'PingFang SC', 'Noto Sans SC', 'Microsoft YaHei', 'sans-serif'];

  static TextStyle title(double size, {Color color = gold}) => TextStyle(
        fontSize: size,
        fontWeight: FontWeight.w900,
        fontStyle: FontStyle.italic,
        letterSpacing: 1.2,
        color: color,
        fontFamilyFallback: titleFonts,
        shadows: const [Shadow(color: ink, offset: Offset(3, 3))],
      );

  static ThemeData themeData() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme.dark(
        primary: gold,
        onPrimary: ink,
        secondary: electricBlue,
        onSecondary: ink,
        surface: navy,
        onSurface: paper,
        error: signalRed,
      ),
      scaffoldBackgroundColor: deepNavy,
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(
        fontFamilyFallback: bodyFonts,
        bodyColor: paper,
        displayColor: paper,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: gold,
          foregroundColor: ink,
          textStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(4),
            side: const BorderSide(color: ink, width: outline),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: paper,
          side: const BorderSide(color: electricBlue, width: 2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        ),
      ),
      focusColor: cyanGlow.withValues(alpha: 0.35),
    );
  }
}

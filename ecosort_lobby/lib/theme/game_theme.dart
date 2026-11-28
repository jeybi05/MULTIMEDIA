import 'package:flutter/material.dart';

import '../models/lobby_data.dart';

abstract final class GameColors {
  static const deep = Color(0xFF091C23);
  static const surface = Color(0xFF0E292D);
  static const raised = Color(0xFF14383B);
  static const edge = Color(0xFF34605A);
  static const ink = OutpostColors.cream;
  static const muted = OutpostColors.mist;
  static const mint = Color(0xFFC9F29C);
  static const gold = Color(0xFFFFCB79);
  static const orange = Color(0xFFFFB777);
  static const lavender = Color(0xFFE1C7FF);

  static Color forMode(GameMode mode) => switch (mode) {
    GameMode.catcher => orange,
    GameMode.maze => mint,
    GameMode.quiz => lavender,
  };
}

abstract final class OutpostColors {
  static const ink = Color(0xff061d26);
  static const cream = Color(0xfffff4dd);
  static const lime = Color(0xffcafa58);
  static const mist = Color(0xffcde1df);
  static const metal = Color(0xff88adad);
  static const well = Color(0xff173b47);
  static const panel = Color(0xff0e303b);
  static const glassLight = Color(0xff315560);
  static const glassDark = Color(0xff061f2a);
  static const selected = Color(0xff284b22);
  static const divider = Color(0xff53787c);
  static const actionText = Color(0xfff9ffe8);

  static const action = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xffb9e84e),
      Color(0xff4d8717),
      Color(0xff317607),
      Color(0xff75b81c),
    ],
    stops: [0, .16, .83, 1],
  );
}

abstract final class GameAssets {
  static const welcomeScene = 'assets/art/auth/outpost.jpg';
  static const logo = 'assets/branding/ecosort_logo.png';
  static const world = 'assets/art/tideglass.webp';
  static const avatar = 'assets/art/mika.webp';
  static const trainingBay = 'assets/art/tutorial/training-bay.webp';
  static const depotCampaign = 'assets/art/stations/campaign-depot.webp';

  static String stationArt(GameMode mode) => switch (mode) {
    GameMode.catcher => 'assets/art/stations/catcher.webp',
    GameMode.maze => 'assets/art/stations/maze.webp',
    GameMode.quiz => 'assets/art/stations/quiz.webp',
  };
}

abstract final class GameType {
  static TextStyle text(
    double size, {
    double weight = 500,
    Color color = GameColors.ink,
    double height = 1.15,
    double spacing = 0,
  }) => TextStyle(
    fontFamily: 'Outfit',
    fontVariations: [FontVariation('wght', weight)],
    color: color,
    fontSize: size,
    height: height,
    letterSpacing: spacing,
  );

  static TextStyle label(double size, {Color color = GameColors.muted}) =>
      TextStyle(
        fontFamily: 'Barlow Condensed',
        fontWeight: FontWeight.w700,
        color: color,
        fontSize: size,
        height: 1,
        letterSpacing: 1.45,
      );
}

abstract final class GameTheme {
  static ThemeData get data => themeFor(highContrast: false);

  static ThemeData themeFor({required bool highContrast}) => ThemeData(
    brightness: Brightness.dark,
    fontFamily: 'Outfit',
    scaffoldBackgroundColor: highContrast
        ? const Color(0xFF041015)
        : GameColors.deep,
    colorScheme: ColorScheme.dark(
      primary: GameColors.mint,
      surface: highContrast ? const Color(0xFF081C20) : GameColors.surface,
      onSurface: GameColors.ink,
      outline: highContrast ? GameColors.mint : GameColors.edge,
    ),
    dividerColor: highContrast
        ? GameColors.mint.withValues(alpha: 0.45)
        : const Color(0x287EC2CD),
    textSelectionTheme: const TextSelectionThemeData(
      selectionColor: GameColors.edge,
    ),
  );
}

String compactNumber(int number) {
  final digits = number.toString();
  return digits.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
}

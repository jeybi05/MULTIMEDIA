import 'package:flutter/material.dart';

import '../../economy/cosmetic_catalog.dart';
import '../../models/lobby_data.dart';
import '../../theme/game_theme.dart';

const hqHeroAsset = 'assets/art/profile/hq_hero.jpg';

BoxDecoration profileCardDecoration({Color? edge, Color? tint}) =>
    BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          tint ?? OutpostColors.glassLight,
          OutpostColors.panel,
          OutpostColors.glassDark,
        ],
        stops: const [0, .46, 1],
      ),
      border: Border.all(color: edge ?? OutpostColors.metal),
    );

class ProfileArtBackdrop extends StatelessWidget {
  const ProfileArtBackdrop(
    this.asset, {
    this.shade = 0.88,
    this.alignment = Alignment.center,
    super.key,
  });

  final String asset;
  final double shade;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const ColoredBox(color: GameColors.surface),
      Image(
        image: cosmeticImage(asset),
        fit: BoxFit.cover,
        alignment: alignment,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => const ColoredBox(color: GameColors.surface),
      ),
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              GameColors.deep.withValues(alpha: 0.14),
              GameColors.deep.withValues(alpha: shade),
            ],
            stops: const [0.06, 1.0],
          ),
        ),
      ),
    ],
  );
}

class ExplorerPortrait extends StatelessWidget {
  const ExplorerPortrait({
    required this.asset,
    this.size = 64,
    this.borderColor = GameColors.gold,
    this.radius = 18,
    this.frame,
    super.key,
  });

  final String asset;
  final double size;
  final Color borderColor;
  final double radius;
  final String? frame;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor, width: 1.6),
      boxShadow: [
        BoxShadow(
          color: borderColor.withValues(alpha: 0.18),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    clipBehavior: Clip.antiAlias,
    child: PlayerPortraitArtwork(asset: asset, frame: frame),
  );
}

class PlayerPortraitArtwork extends StatelessWidget {
  const PlayerPortraitArtwork({required this.asset, this.frame, super.key});

  final String asset;
  final String? frame;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Image(
        image: cosmeticImage(asset),
        fit: BoxFit.cover,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) =>
            Image.asset(GameAssets.avatar, fit: BoxFit.cover),
      ),
      if (frame case final artwork?)
        Image(
          image: cosmeticImage(artwork),
          fit: BoxFit.fill,
          excludeFromSemantics: true,
          errorBuilder: (_, _, _) => const SizedBox.shrink(),
        ),
    ],
  );
}

String modeLabel(GameMode mode) => switch (mode) {
  GameMode.catcher => 'Waste Catcher',
  GameMode.maze => 'Living Maze',
  GameMode.quiz => 'Eco Quiz',
};

String formatProfileDate(DateTime dt) {
  final local = dt.toUtc().add(const Duration(hours: 8));
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final ampm = local.hour >= 12 ? 'PM' : 'AM';
  final min = local.minute.toString().padLeft(2, '0');
  return '${months[local.month - 1]} ${local.day}, ${local.year} · $hour:$min $ampm';
}

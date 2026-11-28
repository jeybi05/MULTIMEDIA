import 'package:flutter/material.dart';

import '../models/level_definition.dart';
import '../theme/game_theme.dart';

const binArtworkAssets = [
  'assets/art/arena/bin_green.png',
  'assets/art/arena/bin_blue.png',
  'assets/art/arena/bin_amber.png',
  'assets/art/arena/bin_red.png',
];

Color wasteBinColor(WasteClassification category) => switch (category) {
  WasteClassification.biodegradable => const Color(0xFFBAE795),
  WasteClassification.recyclable => const Color(0xFFA2DFFD),
  WasteClassification.residual => GameColors.gold,
  WasteClassification.special => const Color(0xFFF8ADA3),
};

/// The label, tint and identifying mark follow each category across screens.
class WasteBinBadge extends StatelessWidget {
  const WasteBinBadge(this.category, {super.key});

  final WasteClassification category;

  @override
  Widget build(BuildContext context) {
    final color = wasteBinColor(category);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: .095),
        border: Border.all(color: color.withValues(alpha: .32)),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(3, 6, 3, 5),
        child: Column(
          children: [
            WasteBinMark(category),
            const SizedBox(height: 3),
            Text(
              category.label,
              textAlign: TextAlign.center,
              style: GameType.text(11, color: color, weight: 690, height: 1.1),
            ),
          ],
        ),
      ),
    );
  }
}

class WasteBinMark extends StatelessWidget {
  const WasteBinMark(this.category, {this.size = 38, super.key});
  final WasteClassification category;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: size,
      width: size,
      child: Image.asset(
        binArtworkAssets[category.index],
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        excludeFromSemantics: true,
      ),
    );
  }
}

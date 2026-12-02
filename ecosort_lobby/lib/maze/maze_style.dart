import 'package:flutter/material.dart';

import '../economy/cosmetic_catalog.dart';

import '../models/maze_material.dart';
import '../theme/game_theme.dart';

const mazeDark = OutpostColors.ink;
const mazeEdge = OutpostColors.divider;
const mazeCream = Color(0xFFFFE5B9);
const mazeCoral = Color(0xFFFFAD99);
const mazeDisabledTint = Color(0xFF82927E);
const mazeChipSelection = OutpostColors.selected;

Color materialTint(MazeMaterial material) => switch (material) {
  MazeMaterial.paper => const Color(0xFF9DCBFF),
  MazeMaterial.organic => GameColors.mint,
  MazeMaterial.plastic => GameColors.gold,
  MazeMaterial.glass => const Color(0xFF92E6DB),
  MazeMaterial.metal => GameColors.lavender,
};

IconData materialIcon(MazeMaterial material) => switch (material) {
  MazeMaterial.paper => Icons.description_outlined,
  MazeMaterial.organic => Icons.eco_outlined,
  MazeMaterial.plastic => Icons.local_drink_outlined,
  MazeMaterial.glass => Icons.wine_bar_outlined,
  MazeMaterial.metal => Icons.inventory_2_outlined,
};

String materialArt(MazeMaterial material) =>
    'assets/art/maze/bin-${material.name}.png';

class MaterialLabel extends StatelessWidget {
  const MaterialLabel(this.material, {super.key});
  final MazeMaterial material;

  @override
  Widget build(BuildContext context) {
    final tint = materialTint(material);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tint.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tint.withValues(alpha: .36)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Wrap(
          spacing: 5,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Icon(materialIcon(material), size: 15, color: tint),
            Text(
              material.label,
              style: GameType.text(13, color: tint, weight: 640),
            ),
          ],
        ),
      ),
    );
  }
}

class MazeScenery extends StatelessWidget {
  const MazeScenery(this.asset, {this.fallback, super.key});
  final String asset;
  final String? fallback;
  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const ColoredBox(color: Color(0xFF1E3824)),
      Image(
        image: cosmeticImage(asset),
        fit: BoxFit.cover,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => fallback == null || fallback == asset
            ? const SizedBox.shrink()
            : Image.asset(fallback!, fit: BoxFit.cover),
      ),
      const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x05061d26), Color(0x22061d26), Color(0xee061d26)],
            stops: [0, .35, 1],
          ),
        ),
      ),
    ],
  );
}

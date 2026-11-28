import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../profile/widgets/profile_widgets.dart';
import '../../theme/game_theme.dart';
import '../models/achievement_models.dart';

Color rarityColor(AchievementRarity rarity) => switch (rarity) {
  AchievementRarity.common => const Color(0xFFD29B6E),
  AchievementRarity.rare => const Color(0xFF7AD7F0),
  AchievementRarity.epic => GameColors.lavender,
  AchievementRarity.legendary => GameColors.gold,
};

Color raritySecondaryColor(AchievementRarity rarity) => switch (rarity) {
  AchievementRarity.common => const Color(0xFF8C5A37),
  AchievementRarity.rare => const Color(0xFF2E7C94),
  AchievementRarity.epic => const Color(0xFF6B48B8),
  AchievementRarity.legendary => const Color(0xFFB37B1B),
};

IconData rarityShapeIcon(AchievementRarity rarity) => switch (rarity) {
  AchievementRarity.common => Icons.circle_outlined,
  AchievementRarity.rare => Icons.hexagon_outlined,
  AchievementRarity.epic => Icons.diamond_outlined,
  AchievementRarity.legendary => Icons.auto_awesome_rounded,
};

IconData emblemIconForKey(String key) => switch (key) {
  'compass' => Icons.explore_rounded,
  'sprout' => Icons.spa_rounded,
  'map' => Icons.map_rounded,
  'shield' => Icons.shield_rounded,
  'star' => Icons.star_rounded,
  'stars' => Icons.auto_awesome_rounded,
  'basket' => Icons.shopping_basket_rounded,
  'recycle' => Icons.recycling_rounded,
  'target' => Icons.track_changes_rounded,
  'bolt' => Icons.bolt_rounded,
  'medal' => Icons.military_tech_rounded,
  'trophy' => Icons.emoji_events_rounded,
  'route' => Icons.route_rounded,
  'leaf' => Icons.eco_rounded,
  'navigation' => Icons.near_me_rounded,
  'layers' => Icons.layers_rounded,
  'flask' => Icons.science_rounded,
  'book' => Icons.menu_book_rounded,
  'award' => Icons.workspace_premium_rounded,
  'science' => Icons.biotech_rounded,
  'search' => Icons.manage_search_rounded,
  'archive' => Icons.inventory_2_rounded,
  'verified' => Icons.verified_rounded,
  'gem' => Icons.diamond_rounded,
  'eco' => Icons.compost_rounded,
  'hazard' => Icons.warning_amber_rounded,
  'history' => Icons.history_rounded,
  'crown' => Icons.workspace_premium_rounded,
  'trifecta' => Icons.hub_rounded,
  'constellation' => Icons.nights_stay_rounded,
  'legend' => Icons.emoji_events_rounded,
  _ => Icons.military_tech_rounded,
};

class AchievementMedallion extends StatelessWidget {
  const AchievementMedallion({
    required this.definition,
    required this.unlocked,
    this.size = 56,
    super.key,
  });

  final AchievementDefinition definition;
  final bool unlocked;
  final double size;

  @override
  Widget build(BuildContext context) {
    final primary = unlocked
        ? rarityColor(definition.rarity)
        : const Color(0xFF475C5B);
    final secondary = unlocked
        ? raritySecondaryColor(definition.rarity)
        : const Color(0xFF233232);

    return Semantics(
      label:
          '${definition.title} ${definition.rarity.label} ${unlocked ? 'unlocked' : 'locked'} badge',
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: Size.square(size),
              painter: _MedallionPainter(
                primary: primary,
                secondary: secondary,
                rarity: definition.rarity,
                unlocked: unlocked,
                isTrophy: definition.isTrophy,
              ),
            ),
            Icon(
              emblemIconForKey(definition.iconKey),
              size: size * 0.44,
              color: unlocked
                  ? GameColors.deep
                  : GameColors.muted.withValues(alpha: 0.55),
            ),
            if (!unlocked)
              Positioned(
                right: 1,
                bottom: 1,
                child: Container(
                  padding: const EdgeInsets.all(2.5),
                  decoration: BoxDecoration(
                    color: GameColors.deep,
                    shape: BoxShape.circle,
                    border: Border.all(color: GameColors.edge),
                  ),
                  child: Icon(
                    Icons.lock_outline_rounded,
                    size: math.max(10, size * 0.2),
                    color: GameColors.muted,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MedallionPainter extends CustomPainter {
  const _MedallionPainter({
    required this.primary,
    required this.secondary,
    required this.rarity,
    required this.unlocked,
    required this.isTrophy,
  });

  final Color primary;
  final Color secondary;
  final AchievementRarity rarity;
  final bool unlocked;
  final bool isTrophy;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    if (unlocked &&
        (rarity == AchievementRarity.epic ||
            rarity == AchievementRarity.legendary ||
            isTrophy)) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = primary.withValues(
            alpha: rarity == AchievementRarity.legendary || isTrophy
                ? 0.28
                : 0.16,
          )
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }

    // Outer metallic bevel rim with multi-stop specular highlight
    final rimRect = Rect.fromCircle(center: center, radius: radius - 1.5);
    final rimPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: unlocked
            ? [
                Color.lerp(primary, Colors.white, 0.52)!,
                primary,
                secondary,
                Color.lerp(secondary, Colors.black, 0.28)!,
              ]
            : [
                const Color(0xFF475C5B),
                const Color(0xFF2B3E3D),
                const Color(0xFF1B2928),
              ],
        stops: unlocked ? const [0.0, 0.35, 0.72, 1.0] : const [0.0, 0.5, 1.0],
      ).createShader(rimRect);
    canvas.drawCircle(center, radius - 1.5, rimPaint);

    // Subtle dark recessed groove between rim and face
    canvas.drawCircle(
      center,
      radius * 0.82,
      Paint()
        ..color = Colors.black.withValues(alpha: unlocked ? 0.36 : 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    // Inner metallic disc with directional radial sheen
    final innerRadius = radius * 0.78;
    final innerPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.38, -0.38),
        radius: 1.15,
        colors: unlocked
            ? [
                Color.lerp(primary, Colors.white, 0.58)!,
                Color.lerp(primary, Colors.white, 0.18)!,
                primary,
                secondary,
              ]
            : [
                const Color(0xFF314645),
                const Color(0xFF223332),
                const Color(0xFF152221),
              ],
        stops: unlocked
            ? const [0.0, 0.28, 0.65, 1.0]
            : const [0.0, 0.55, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: innerRadius));
    canvas.drawCircle(center, innerRadius, innerPaint);

    // Trophy / Legendary laurel notch ring
    if (unlocked && (isTrophy || rarity == AchievementRarity.legendary)) {
      final notchPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.45)
        ..strokeCap = StrokeCap.round
        ..strokeWidth = math.max(1.0, size.width * 0.022);
      const count = 12;
      for (var i = 0; i < count; i++) {
        final angle = (i * 2 * math.pi) / count;
        final p1 = Offset(
          center.dx + math.cos(angle) * (radius * 0.86),
          center.dy + math.sin(angle) * (radius * 0.86),
        );
        final p2 = Offset(
          center.dx + math.cos(angle) * (radius * 0.92),
          center.dy + math.sin(angle) * (radius * 0.92),
        );
        canvas.drawLine(p1, p2, notchPaint);
      }
    }

    // Engraved inner highlight ring
    canvas.drawCircle(
      center,
      radius * 0.74,
      Paint()
        ..color = Colors.white.withValues(alpha: unlocked ? 0.34 : 0.08)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
  }

  @override
  bool shouldRepaint(_MedallionPainter oldDelegate) =>
      oldDelegate.primary != primary ||
      oldDelegate.unlocked != unlocked ||
      oldDelegate.rarity != rarity;
}

class RarityPill extends StatelessWidget {
  const RarityPill(this.rarity, {super.key});
  final AchievementRarity rarity;

  @override
  Widget build(BuildContext context) {
    final color = rarityColor(rarity);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(rarityShapeIcon(rarity), size: 11, color: color),
          const SizedBox(width: 4),
          Text(
            rarity.label.toUpperCase(),
            style: GameType.label(9.5, color: color),
          ),
        ],
      ),
    );
  }
}

class LifecyclePill extends StatelessWidget {
  const LifecyclePill(this.lifecycle, {super.key});
  final AchievementLifecycle lifecycle;

  @override
  Widget build(BuildContext context) {
    final Color color = switch (lifecycle) {
      AchievementLifecycle.locked => GameColors.muted,
      AchievementLifecycle.inProgress => const Color(0xFFA2DFFD),
      AchievementLifecycle.unlocked => GameColors.mint,
      AchievementLifecycle.rewardAvailable => GameColors.gold,
      AchievementLifecycle.rewardClaimed => GameColors.mint,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.42)),
      ),
      child: Text(
        lifecycle.label.toUpperCase(),
        style: GameType.label(9.5, color: color),
      ),
    );
  }
}

class AchievementProgressCard extends StatelessWidget {
  const AchievementProgressCard({
    required this.item,
    required this.onTap,
    this.isFeatured = false,
    super.key,
  });

  final AchievementItemState item;
  final VoidCallback onTap;
  final bool isFeatured;

  @override
  Widget build(BuildContext context) {
    final def = item.definition;
    final tint = item.isUnlocked
        ? rarityColor(def.rarity)
        : GameColors.edge;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: ValueKey('achievement-card-${def.id}'),
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Ink(
          decoration: profileCardDecoration(
            edge: tint.withValues(alpha: item.isUnlocked ? 0.52 : 0.75),
          ),
          padding: const EdgeInsets.all(13),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AchievementMedallion(
                definition: def,
                unlocked: item.isUnlocked,
                size: 56,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        RarityPill(def.rarity),
                        LifecyclePill(item.lifecycle),
                        if (isFeatured)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: GameColors.gold.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'FEATURED',
                              style: GameType.label(9, color: GameColors.gold),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      def.title,
                      style: GameType.text(15.5, weight: 780),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      def.requirementText,
                      style: GameType.text(12.5, color: GameColors.muted),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: item.fraction,
                              minHeight: 6,
                              backgroundColor: GameColors.deep,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                item.isUnlocked
                                    ? rarityColor(def.rarity)
                                    : GameColors.mint,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${item.current}/${item.target}',
                          style: GameType.text(
                            12,
                            weight: 760,
                            color: item.isUnlocked
                                ? rarityColor(def.rarity)
                                : GameColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Padding(
                padding: EdgeInsets.only(top: 18),
                child: Icon(
                  Icons.chevron_right_rounded,
                  color: GameColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

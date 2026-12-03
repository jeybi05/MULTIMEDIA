import 'package:flutter/material.dart';

import '../../models/level_definition.dart';
import '../../theme/game_theme.dart';
import '../../ui/game_controls.dart';
import '../../ui/waste_bin_badge.dart';
import '../../ui/waste_artwork.dart';
import '../models/archive_models.dart';

BoxDecoration archiveCardDecoration({Color? edge, Color? tint}) =>
    BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [tint ?? GameColors.raised, GameColors.surface],
      ),
      border: Border.all(color: edge ?? GameColors.edge),
    );

class ArchiveSpecimenImage extends StatelessWidget {
  const ArchiveSpecimenImage({
    required this.specimen,
    this.thumbnail = false,
    super.key,
  });

  final ArchiveSpecimen specimen;
  final bool thumbnail;

  @override
  Widget build(BuildContext context) {
    final bundled = Image(
      image: ResizeImage.resizeIfNeeded(
        thumbnail ? 140 : null,
        null,
        wasteArtworkProvider(specimen.item.asset),
      ),
      fit: BoxFit.contain,
      semanticLabel: specimen.name,
      excludeFromSemantics: thumbnail,
      errorBuilder: (_, _, _) => Icon(classificationIcon(specimen.category)),
    );
    final artwork = specimen.education['image'];
    if (artwork == null) return bundled;
    return Image.network(
      artwork,
      fit: BoxFit.contain,
      cacheWidth: thumbnail ? 140 : 600,
      semanticLabel: specimen.name,
      excludeFromSemantics: thumbnail,
      errorBuilder: (_, _, _) => bundled,
    );
  }
}

class ArchiveArtBackdrop extends StatelessWidget {
  const ArchiveArtBackdrop(
    this.asset, {
    this.shade = 0.85,
    this.alignment = Alignment.center,
    this.publishedUrl,
    super.key,
  });

  final String asset;
  final double shade;
  final Alignment alignment;
  final String? publishedUrl;

  Widget _fallback() => Image.asset(
    asset, fit: BoxFit.cover, alignment: alignment, excludeFromSemantics: true,
    errorBuilder: (_, _, _) => const ColoredBox(color: GameColors.surface),
  );

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const ColoredBox(color: GameColors.surface),
      if (publishedUrl case final url?)
        Image.network(url, fit: BoxFit.cover, alignment: alignment,
          excludeFromSemantics: true, errorBuilder: (_, _, _) => _fallback())
      else
        _fallback(),
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              GameColors.deep.withValues(alpha: 0.16),
              GameColors.deep.withValues(alpha: shade),
            ],
            stops: const [0.08, 1.0],
          ),
        ),
      ),
    ],
  );
}

class DiscoveryBadge extends StatelessWidget {
  const DiscoveryBadge(this.state, {this.compact = false, super.key});

  final DiscoveryState state;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (state) {
      DiscoveryState.mastered => (
        GameColors.gold,
        Icons.workspace_premium_rounded,
      ),
      DiscoveryState.learning => (GameColors.mint, Icons.science_outlined),
      DiscoveryState.discovered => (
        const Color(0xFFA2DFFD),
        Icons.visibility_outlined,
      ),
      DiscoveryState.undiscovered => (
        GameColors.muted,
        Icons.lock_outline_rounded,
      ),
    };
    return Semantics(
      label: 'Discovery status: ${state.label}',
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 7 : 9,
          vertical: compact ? 3 : 4,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.45)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: compact ? 12 : 14, color: color),
            const SizedBox(width: 4),
            Text(
              state.label,
              style: GameType.text(
                compact ? 11 : 12,
                weight: 720,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ClassificationChipLabel extends StatelessWidget {
  const ClassificationChipLabel(
    this.category, {
    this.showBin = false,
    super.key,
  });

  final WasteClassification category;
  final bool showBin;

  @override
  Widget build(BuildContext context) {
    final color = wasteBinColor(category);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.38)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showBin) ...[
            WasteBinMark(category, size: 16),
            const SizedBox(width: 5),
          ] else ...[
            Icon(classificationIcon(category), size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              category.label,
              overflow: TextOverflow.ellipsis,
              style: GameType.text(11.5, weight: 710, color: color),
            ),
          ),
        ],
      ),
    );
  }
}

IconData classificationIcon(WasteClassification category) => switch (category) {
  WasteClassification.biodegradable => Icons.eco_outlined,
  WasteClassification.recyclable => Icons.recycling_rounded,
  WasteClassification.residual => Icons.inventory_2_outlined,
  WasteClassification.special => Icons.warning_amber_rounded,
};

class SpecimenInventoryCard extends StatelessWidget {
  const SpecimenInventoryCard({
    required this.specimen,
    required this.onTap,
    this.subtitle,
    this.trailing,
    super.key,
  });

  final ArchiveSpecimen specimen;
  final VoidCallback onTap;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final color = wasteBinColor(specimen.category);
    return Semantics(
      button: true,
      label:
          '${specimen.name}, ${specimen.category.label}, ${specimen.discoveryState.label}',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: ValueKey('specimen-card-${specimen.id}'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(15),
          child: Ink(
            decoration: archiveCardDecoration(
              edge: specimen.isMastered
                  ? GameColors.gold.withValues(alpha: 0.6)
                  : color.withValues(alpha: 0.34),
            ),
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: GameColors.deep.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: color.withValues(alpha: 0.35)),
                  ),
                  padding: const EdgeInsets.all(6),
                  child: ArchiveSpecimenImage(
                    specimen: specimen,
                    thumbnail: true,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              specimen.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: GameType.text(15, weight: 740),
                            ),
                          ),
                          if (specimen.isBookmarked) ...[
                            const SizedBox(width: 6),
                            Icon(
                              Icons.bookmark_rounded,
                              size: 16,
                              color: GameColors.gold,
                              semanticLabel: 'Bookmarked',
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 5),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          ClassificationChipLabel(specimen.category),
                          DiscoveryBadge(
                            specimen.discoveryState,
                            compact: true,
                          ),
                        ],
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 5),
                        Text(
                          subtitle!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GameType.text(
                            12.5,
                            color: GameColors.muted,
                            height: 1.25,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                trailing ??
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: GameColors.muted,
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ArchiveEmptyState extends StatelessWidget {
  const ArchiveEmptyState({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Container(
    decoration: archiveCardDecoration(),
    padding: const EdgeInsets.all(18),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 34, color: GameColors.mint),
        const SizedBox(height: 10),
        Text(
          title,
          textAlign: TextAlign.center,
          style: GameType.text(16, weight: 760),
        ),
        const SizedBox(height: 6),
        Text(
          message,
          textAlign: TextAlign.center,
          style: GameType.text(13.5, color: GameColors.muted, height: 1.3),
        ),
        if (actionLabel != null && onAction != null) ...[
          const SizedBox(height: 12),
          GameAction(actionLabel!, onPressed: onAction),
        ],
      ],
    ),
  );
}

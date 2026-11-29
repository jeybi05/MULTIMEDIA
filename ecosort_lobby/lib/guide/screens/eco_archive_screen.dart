import 'package:flutter/material.dart';

import '../../theme/game_theme.dart';
import '../../ui/game_controls.dart';
import '../../ui/game_glyph.dart';
import '../../ui/outpost_style.dart';
import '../../ui/waste_bin_badge.dart';
import '../data/archive_catalog_data.dart';
import '../models/archive_models.dart';
import '../widgets/archive_widgets.dart';

class EcoArchiveScreen extends StatelessWidget {
  const EcoArchiveScreen({
    required this.snapshot,
    required this.onRefresh,
    required this.onOpenSearch,
    required this.onOpenClassifications,
    required this.onOpenSpecimens,
    required this.onOpenCollection,
    required this.onOpenJournal,
    required this.onOpenQuickReference,
    required this.onOpenArticles,
    required this.onInspectSpecimen,
    super.key,
  });

  final ArchiveSnapshot snapshot;
  final Future<void> Function() onRefresh;
  final VoidCallback onOpenSearch;
  final VoidCallback onOpenClassifications;
  final VoidCallback onOpenSpecimens;
  final VoidCallback onOpenCollection;
  final VoidCallback onOpenJournal;
  final VoidCallback onOpenQuickReference;
  final VoidCallback onOpenArticles;
  final ValueChanged<ArchiveSpecimen> onInspectSpecimen;

  void _showHelp(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: GameColors.surface,
        title: Text('About Eco Archive', style: GameType.text(19, weight: 800)),
        content: Text(
          'Inspect all ${snapshot.totalCount} Tideglass Outpost waste specimens, compare Waste Catcher classifications with Living Maze materials, bookmark items to study, and track discovery and mastery from real gameplay runs.\n\n'
          'Mastery requires at least ${snapshot.policy.minAttempts} recorded attempts, ${snapshot.policy.minCorrect}+ correct sorts, and ${snapshot.policy.minAccuracyPercent.round()}%+ accuracy.',
          style: GameType.text(14, color: GameColors.muted, height: 1.35),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final featured = snapshot.featuredSpecimen;
    final completion = snapshot.completionPercent.round();
    return OutpostBackdrop(
      child: RefreshIndicator(
        onRefresh: onRefresh,
        color: OutpostColors.lime,
        backgroundColor: OutpostColors.ink,
        child: ListView(
          key: const ValueKey('eco-archive-list'),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          children: [
            // Header
            Row(
              children: [
                const IconTile(Glyph.guide, GameColors.mint),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'TIDEGLASS OUTPOST',
                        style: outpostLabel(11, color: GameColors.mint),
                      ),
                      const OutpostTitle('Eco Archive'),
                    ],
                  ),
                ),
                IconButton(
                  key: const ValueKey('archive-search-btn'),
                  tooltip: 'Search specimens',
                  onPressed: onOpenSearch,
                  icon: const Icon(Icons.search_rounded, color: GameColors.ink),
                ),
                IconButton(
                  key: const ValueKey('archive-help-btn'),
                  tooltip: 'Archive help',
                  onPressed: () => _showHelp(context),
                  icon: const Icon(
                    Icons.help_outline_rounded,
                    color: OutpostColors.mist,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Immersive Hero Environment
            OutpostFrame(
              padding: EdgeInsets.zero,
              child: Stack(
                children: [
                  const Positioned.fill(
                    child: ArchiveArtBackdrop(archiveHeroAsset, shade: 0.9),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 76, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'SPECIMEN CONSERVATORY',
                          style: outpostLabel(11, color: GameColors.gold),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Explore coastal waste science, proper segregation, and specimen mastery.',
                          style: GameType.text(15, weight: 650, height: 1.28),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: GameAction(
                                branded: true,
                                'Browse Specimens',
                                key: const ValueKey('archive-browse-specimens'),
                                onPressed: onOpenSpecimens,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Player Collection Overview
            Container(
              decoration: outpostGlass(context),
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'COLLECTION OVERVIEW',
                          style: outpostLabel(11.5, color: GameColors.mint),
                        ),
                      ),
                      Text(
                        '$completion% discovered',
                        style: GameType.text(
                          13,
                          weight: 760,
                          color: GameColors.gold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  AnimatedMeter(
                    value: snapshot.totalCount == 0
                        ? 0
                        : snapshot.discoveredCount / snapshot.totalCount,
                    tint: OutpostColors.lime,
                    height: 7,
                    label: 'Eco Archive discovery progress',
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _StatTile(
                        'TOTAL',
                        '${snapshot.totalCount}',
                        GameColors.ink,
                      ),
                      _StatTile(
                        'DISCOVERED',
                        '${snapshot.discoveredCount}',
                        const Color(0xFFA2DFFD),
                      ),
                      _StatTile(
                        'UNDISCOVERED',
                        '${snapshot.undiscoveredCount}',
                        OutpostColors.mist,
                      ),
                      _StatTile(
                        'MASTERED',
                        '${snapshot.masteredCount}',
                        GameColors.gold,
                      ),
                      _StatTile(
                        'BOOKMARKED',
                        '${snapshot.bookmarkedCount}',
                        GameColors.lavender,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    snapshot.hasRecordedGameplay
                        ? 'Based on your recorded gameplay encounters across EcoSort modes.'
                        : snapshot.isDemoProfile
                        ? 'Showing Tideglass Archive baseline. Play Waste Catcher, Living Maze, or Field Laboratory to log discoveries.'
                        : 'Play any game mode to discover and master specimens.',
                    style: GameType.text(
                      12,
                      color: OutpostColors.mist,
                      height: 1.28,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Featured Specimen
            if (featured != null) ...[
              Text(
                featured.stats.incorrect > 0
                    ? 'NEEDS ATTENTION · FEATURED SPECIMEN'
                    : 'FEATURED SPECIMEN',
                style: outpostLabel(11.5, color: GameColors.gold),
              ),
              const SizedBox(height: 8),
              Container(
                decoration: outpostGlass(
                  context,
                  edge: wasteBinColor(featured.category)
                      .withValues(alpha: 0.45),
                ),
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 68,
                          height: 68,
                          decoration: BoxDecoration(
                            color: GameColors.deep.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: wasteBinColor(featured.category)
                                  .withValues(alpha: 0.45),
                            ),
                          ),
                          padding: const EdgeInsets.all(8),
                          child: Image.asset(
                            featured.item.asset,
                            fit: BoxFit.contain,
                            excludeFromSemantics: true,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                featured.name,
                                style: GameType.text(17, weight: 800),
                              ),
                              const SizedBox(height: 5),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  ClassificationChipLabel(featured.category),
                                  DiscoveryBadge(
                                    featured.discoveryState,
                                    compact: true,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                featured.item.explanation,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: GameType.text(
                                  13,
                                  color: OutpostColors.mist,
                                  height: 1.28,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    GameAction(
                      branded: true,
                      'Inspect Specimen',
                      key: const ValueKey('archive-inspect-featured'),
                      tint: wasteBinColor(featured.category),
                      onPressed: () => onInspectSpecimen(featured),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Main Archive Destinations
            Text(
              'ARCHIVE SECTIONS',
              style: outpostLabel(11.5, color: GameColors.mint),
            ),
            const SizedBox(height: 8),
            _DestinationTile(
              key: const ValueKey('archive-dest-classifications'),
              icon: Icons.category_outlined,
              tint: GameColors.orange,
              title: 'Waste Classifications',
              subtitle: '4 official streams · Biodegradable, Recyclable, Residual & Special Waste',
              onTap: onOpenClassifications,
            ),
            const SizedBox(height: 8),
            _DestinationTile(
              key: const ValueKey('archive-dest-specimens'),
              icon: Icons.inventory_2_outlined,
              tint: GameColors.mint,
              title: 'All Waste Specimens',
              subtitle:
                  'Search & filter all ${snapshot.totalCount} cataloged waste items',
              onTap: onOpenSpecimens,
            ),
            const SizedBox(height: 8),
            _DestinationTile(
              key: const ValueKey('archive-dest-collection'),
              icon: Icons.workspace_premium_outlined,
              tint: GameColors.gold,
              title: 'Discovery Collection',
              subtitle:
                  '${snapshot.discoveredCount} discovered · ${snapshot.masteredCount} mastered',
              onTap: onOpenCollection,
            ),
            const SizedBox(height: 8),
            _DestinationTile(
              key: const ValueKey('archive-dest-journal'),
              icon: Icons.menu_book_rounded,
              tint: GameColors.lavender,
              title: 'Learning Journal',
              subtitle:
                  '${snapshot.bookmarkedCount} bookmarked · Personalized recommendations',
              onTap: onOpenJournal,
            ),
            const SizedBox(height: 8),
            _DestinationTile(
              key: const ValueKey('archive-dest-reference'),
              icon: Icons.fact_check_outlined,
              tint: const Color(0xFFA2DFFD),
              title: 'Quick Reference Guide',
              subtitle: 'Compare Waste Catcher bins & Living Maze materials',
              onTap: onOpenQuickReference,
            ),
            const SizedBox(height: 8),
            _DestinationTile(
              key: const ValueKey('archive-dest-articles'),
              icon: Icons.article_outlined,
              tint: GameColors.mint,
              title: 'Learning Articles',
              subtitle: 'Read published guides and their sources',
              onTap: onOpenArticles,
            ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile(this.label, this.value, this.color);
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 82),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: BoxDecoration(
      color: GameColors.deep.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(11),
      border: Border.all(color: GameColors.edge.withValues(alpha: 0.7)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GameType.label(10)),
        const SizedBox(height: 3),
        Text(value, style: GameType.text(17, weight: 820, color: color)),
      ],
    ),
  );
}

class _DestinationTile extends StatelessWidget {
  const _DestinationTile({
    required this.icon,
    required this.tint,
    required this.title,
    required this.subtitle,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final Color tint;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Ink(
        decoration: outpostGlass(context, edge: OutpostColors.metal),
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: tint.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: tint.withValues(alpha: 0.42)),
              ),
              child: Icon(icon, color: tint, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: GameType.text(15.5, weight: 760)),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: GameType.text(
                      12.5,
                      color: GameColors.muted,
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: GameColors.muted),
          ],
        ),
      ),
    ),
  );
}

import 'package:flutter/material.dart';

import '../../models/level_definition.dart';
import '../../theme/game_theme.dart';
import '../../ui/game_controls.dart';
import '../../ui/waste_bin_badge.dart';
import '../models/archive_models.dart';
import '../widgets/archive_widgets.dart';

class DiscoveryCollectionScreen extends StatelessWidget {
  const DiscoveryCollectionScreen({
    required this.snapshot,
    required this.onInspectSpecimen,
    super.key,
  });

  final ArchiveSnapshot snapshot;
  final ValueChanged<ArchiveSpecimen> onInspectSpecimen;

  @override
  Widget build(BuildContext context) {
    final recent = snapshot.recentlyDiscovered;
    final mastered = snapshot.specimens.where((s) => s.isMastered).toList();

    return Scaffold(
      backgroundColor: GameColors.deep,
      appBar: AppBar(
        backgroundColor: GameColors.deep,
        title: Text('Discovery Collection', style: GameType.text(20, weight: 810)),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Container(
              decoration: archiveCardDecoration(
                edge: GameColors.gold.withValues(alpha: 0.45),
              ),
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'FIELD DISCOVERY PROGRESS',
                    style: GameType.label(11, color: GameColors.gold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${snapshot.discoveredCount} of ${snapshot.totalCount} Specimens Discovered',
                    style: GameType.text(19, weight: 810),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${snapshot.masteredCount} mastered · ${snapshot.undiscoveredCount} undiscovered',
                    style: GameType.text(13.5, color: GameColors.muted),
                  ),
                  const SizedBox(height: 10),
                  AnimatedMeter(
                    value: snapshot.totalCount == 0
                        ? 0
                        : snapshot.discoveredCount / snapshot.totalCount,
                    tint: GameColors.gold,
                    height: 7,
                    label: 'Overall specimen discovery',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'BY CLASSIFICATION',
              style: GameType.label(11.5, color: GameColors.mint),
            ),
            const SizedBox(height: 8),
            for (final category in WasteClassification.values) ...[
              () {
                final items = snapshot.forCategory(category);
                final disc = items.where((s) => s.isDiscovered).length;
                final mast = items.where((s) => s.isMastered).length;
                final color = wasteBinColor(category);
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: archiveCardDecoration(
                    edge: color.withValues(alpha: 0.36),
                  ),
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          WasteBinMark(category, size: 28),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              category.label,
                              style: GameType.text(15, weight: 760, color: color),
                            ),
                          ),
                          Text(
                            '$disc/${items.length} · $mast★',
                            style: GameType.text(
                              13,
                              weight: 700,
                              color: GameColors.ink,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      AnimatedMeter(
                        value: items.isEmpty ? 0 : disc / items.length,
                        tint: color,
                        height: 5,
                        label: '${category.label} discovery',
                      ),
                    ],
                  ),
                );
              }(),
            ],
            const SizedBox(height: 12),
            Text(
              'RECENTLY DISCOVERED',
              style: GameType.label(11.5, color: GameColors.mint),
            ),
            const SizedBox(height: 8),
            if (recent.isEmpty)
              const ArchiveEmptyState(
                icon: Icons.explore_outlined,
                title: 'No discoveries logged yet',
                message:
                    'Encounter waste specimens in Sorting Depot, Living Maze, or Field Laboratory to log them here.',
              )
            else
              for (final item in recent.take(8)) ...[
                SpecimenInventoryCard(
                  specimen: item,
                  onTap: () => onInspectSpecimen(item),
                ),
                const SizedBox(height: 8),
              ],
            const SizedBox(height: 12),
            Text(
              'MASTERED SPECIMENS (${mastered.length})',
              style: GameType.label(11.5, color: GameColors.gold),
            ),
            const SizedBox(height: 8),
            if (mastered.isEmpty)
              ArchiveEmptyState(
                icon: Icons.workspace_premium_outlined,
                title: 'No mastered specimens yet',
                message:
                    'Sort a specimen accurately (${snapshot.policy.minAttempts}+ attempts at ${snapshot.policy.minAccuracyPercent.round()}%+ accuracy) to earn mastery.',
              )
            else
              for (final item in mastered) ...[
                SpecimenInventoryCard(
                  specimen: item,
                  onTap: () => onInspectSpecimen(item),
                ),
                const SizedBox(height: 8),
              ],
          ],
        ),
      ),
    );
  }
}

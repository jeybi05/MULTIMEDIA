import 'package:flutter/material.dart';

import '../../models/level_definition.dart';
import '../../theme/game_theme.dart';
import '../models/archive_models.dart';
import '../services/archive_evidence.dart';
import '../widgets/archive_widgets.dart';

class LearningJournalScreen extends StatelessWidget {
  const LearningJournalScreen({
    required this.snapshot,
    required this.onInspectSpecimen,
    required this.onOpenClassification,
    super.key,
  });

  final ArchiveSnapshot snapshot;
  final ValueChanged<ArchiveSpecimen> onInspectSpecimen;
  final ValueChanged<WasteClassification> onOpenClassification;

  @override
  Widget build(BuildContext context) {
    final bookmarked = snapshot.specimens.where((s) => s.isBookmarked).toList();
    final recentViews = snapshot.recentlyViewed;
    final misclassified = snapshot.frequentlyMisclassified;
    final recentDiscovered = snapshot.recentlyDiscovered;
    final mastered = snapshot.specimens.where((s) => s.isMastered).toList();
    final recs = const ArchiveEvidenceExtractor().recommendations(snapshot);

    return Scaffold(
      backgroundColor: GameColors.deep,
      appBar: AppBar(
        backgroundColor: GameColors.deep,
        title: Text('Learning Journal', style: GameType.text(20, weight: 810)),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Text(
              'RECOMMENDED LEARNING TOPICS',
              style: GameType.label(11.5, color: GameColors.gold),
            ),
            const SizedBox(height: 8),
            for (final rec in recs) ...[
              _RecommendationCard(
                recommendation: rec,
                onTap: rec.specimenId != null &&
                        snapshot.byId(rec.specimenId!) != null
                    ? () => onInspectSpecimen(snapshot.byId(rec.specimenId!)!)
                    : rec.category != null
                    ? () => onOpenClassification(rec.category!)
                    : null,
              ),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 12),

            Text(
              'BOOKMARKED SPECIMENS (${bookmarked.length})',
              style: GameType.label(11.5, color: GameColors.lavender),
            ),
            const SizedBox(height: 8),
            if (bookmarked.isEmpty)
              const ArchiveEmptyState(
                icon: Icons.bookmark_border_rounded,
                title: 'No bookmarked specimens',
                message:
                    'Tap the bookmark icon on any specimen inspection screen to save it here for quick review.',
              )
            else
              for (final specimen in bookmarked) ...[
                SpecimenInventoryCard(
                  specimen: specimen,
                  onTap: () => onInspectSpecimen(specimen),
                ),
                const SizedBox(height: 8),
              ],
            const SizedBox(height: 12),

            Text(
              'FREQUENTLY MISCLASSIFIED (${misclassified.length})',
              style: GameType.label(11.5, color: const Color(0xFFF8ADA3)),
            ),
            const SizedBox(height: 8),
            if (misclassified.isEmpty)
              const ArchiveEmptyState(
                icon: Icons.check_circle_outline_rounded,
                title: 'No misclassifications recorded',
                message:
                    'Items you sort incorrectly in Waste Catcher, Living Maze, or Eco Quiz will appear here with targeted review guidance.',
              )
            else
              for (final specimen in misclassified.take(6)) ...[
                SpecimenInventoryCard(
                  specimen: specimen,
                  subtitle:
                      '${specimen.stats.incorrect} incorrect · ${specimen.stats.accuracy?.round() ?? 0}% accuracy',
                  onTap: () => onInspectSpecimen(specimen),
                ),
                const SizedBox(height: 8),
              ],
            const SizedBox(height: 12),

            Text(
              'RECENTLY VIEWED (${recentViews.length})',
              style: GameType.label(11.5, color: GameColors.mint),
            ),
            const SizedBox(height: 8),
            if (recentViews.isEmpty)
              const ArchiveEmptyState(
                icon: Icons.history_rounded,
                title: 'No recently viewed specimens',
                message:
                    'Specimens you open in the Eco Archive appear here for fast follow-up.',
              )
            else
              for (final specimen in recentViews.take(6)) ...[
                SpecimenInventoryCard(
                  specimen: specimen,
                  onTap: () => onInspectSpecimen(specimen),
                ),
                const SizedBox(height: 8),
              ],
            const SizedBox(height: 12),

            Text(
              'RECENTLY DISCOVERED (${recentDiscovered.length})',
              style: GameType.label(11.5, color: const Color(0xFFA2DFFD)),
            ),
            const SizedBox(height: 8),
            if (recentDiscovered.isEmpty)
              const ArchiveEmptyState(
                icon: Icons.travel_explore_rounded,
                title: 'No recent discoveries',
                message: 'Play any game mode to log newly encountered waste items.',
              )
            else
              for (final specimen in recentDiscovered.take(5)) ...[
                SpecimenInventoryCard(
                  specimen: specimen,
                  onTap: () => onInspectSpecimen(specimen),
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
              const ArchiveEmptyState(
                icon: Icons.workspace_premium_outlined,
                title: 'No mastered specimens yet',
                message:
                    'Keep sorting consistently across campaigns to master specimens.',
              )
            else
              for (final specimen in mastered.take(6)) ...[
                SpecimenInventoryCard(
                  specimen: specimen,
                  onTap: () => onInspectSpecimen(specimen),
                ),
                const SizedBox(height: 8),
              ],
          ],
        ),
      ),
    );
  }
}

class _RecommendationCard extends StatelessWidget {
  const _RecommendationCard({
    required this.recommendation,
    this.onTap,
  });

  final LearningRecommendation recommendation;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Ink(
        decoration: archiveCardDecoration(
          edge: GameColors.gold.withValues(alpha: 0.4),
        ),
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const Icon(Icons.lightbulb_outline_rounded, color: GameColors.gold),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    recommendation.title,
                    style: GameType.text(15, weight: 770),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    recommendation.description,
                    style: GameType.text(
                      13,
                      color: GameColors.muted,
                      height: 1.28,
                    ),
                  ),
                ],
              ),
            ),
            if (onTap != null)
              const Icon(Icons.chevron_right_rounded, color: GameColors.muted),
          ],
        ),
      ),
    ),
  );
}

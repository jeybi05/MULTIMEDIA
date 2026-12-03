import 'package:flutter/material.dart';

import '../../models/level_definition.dart';
import '../../theme/game_theme.dart';
import '../../ui/game_controls.dart';
import '../../ui/waste_bin_badge.dart';
import '../data/archive_catalog_data.dart';
import '../models/archive_models.dart';
import '../widgets/archive_widgets.dart';

class ClassificationLibraryScreen extends StatelessWidget {
  const ClassificationLibraryScreen({
    required this.snapshot,
    required this.onSelectCategory,
    super.key,
  });

  final ArchiveSnapshot snapshot;
  final ValueChanged<WasteClassification> onSelectCategory;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: GameColors.deep,
      appBar: AppBar(
        backgroundColor: GameColors.deep,
        title: Text('Waste Classifications', style: GameType.text(20, weight: 810)),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          children: [
            Text(
              'Explore the four official waste streams used in Waste Catcher and Philippine RA 9003 source segregation.',
              style: GameType.text(14, color: GameColors.muted, height: 1.3),
            ),
            const SizedBox(height: 14),
            for (final category in WasteClassification.values) ...[
              _ClassificationCard(
                guide: classificationGuides[category]!,
                published: snapshot.content.classifications[category.name],
                specimens: snapshot.forCategory(category),
                onTap: () => onSelectCategory(category),
              ),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }
}

class _ClassificationCard extends StatelessWidget {
  const _ClassificationCard({
    required this.guide,
    required this.published,
    required this.specimens,
    required this.onTap,
  });

  final ClassificationGuide guide;
  final Map<String, String>? published;
  final List<ArchiveSpecimen> specimens;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final category = guide.category;
    final color = wasteBinColor(category);
    final total = specimens.length;
    final discovered = specimens.where((s) => s.isDiscovered).length;
    final mastered = specimens.where((s) => s.isMastered).length;
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: ValueKey('classification-card-${category.name}'),
          onTap: onTap,
          child: Stack(
            children: [
              Positioned.fill(
                child: ArchiveArtBackdrop(guide.artAsset, shade: 0.92, publishedUrl: published?['artwork']),
              ),
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: color.withValues(alpha: 0.48)),
                ),
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        WasteBinMark(category, size: 42),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                category.label,
                                style: GameType.text(
                                  20,
                                  weight: 820,
                                  color: color,
                                ),
                              ),
                              Text(
                                guide.tagline,
                                style: GameType.text(
                                  13,
                                  color: GameColors.ink,
                                  height: 1.25,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    AnimatedMeter(
                      value: total == 0 ? 0 : discovered / total,
                      tint: color,
                      height: 6,
                      label: '${category.label} discovery progress',
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '$discovered / $total discovered · $mastered mastered',
                            style: GameType.text(
                              12.5,
                              color: GameColors.muted,
                              weight: 640,
                            ),
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Explore',
                              style: GameType.text(
                                13,
                                weight: 760,
                                color: color,
                              ),
                            ),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 16,
                              color: color,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

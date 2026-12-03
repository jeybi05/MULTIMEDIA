import 'package:flutter/material.dart';

import '../../models/level_definition.dart';
import '../../theme/game_theme.dart';
import '../../ui/game_controls.dart';
import '../../ui/waste_bin_badge.dart';
import '../data/archive_catalog_data.dart';
import '../models/archive_models.dart';
import '../widgets/archive_widgets.dart';

class ClassificationDetailScreen extends StatelessWidget {
  const ClassificationDetailScreen({
    required this.category,
    required this.snapshot,
    required this.onInspectSpecimen,
    super.key,
  });

  final WasteClassification category;
  final ArchiveSnapshot snapshot;
  final ValueChanged<ArchiveSpecimen> onInspectSpecimen;

  @override
  Widget build(BuildContext context) {
    final guide = classificationGuides[category]!;
    final published = snapshot.content.classifications[category.name];
    final color = wasteBinColor(category);
    final specimens = snapshot.forCategory(category);
    final discovered = specimens.where((s) => s.isDiscovered).length;

    return Scaffold(
      backgroundColor: GameColors.deep,
      appBar: AppBar(
        backgroundColor: GameColors.deep,
        title: Text(category.label, style: GameType.text(20, weight: 810)),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ArchiveArtBackdrop(guide.artAsset, shade: 0.92, publishedUrl: published?['artwork']),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 56, 16, 16),
                    child: Row(
                      children: [
                        WasteBinMark(category, size: 50),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'OFFICIAL CLASSIFICATION',
                                style: GameType.label(11, color: color),
                              ),
                              Text(
                                category.label,
                                style: GameType.text(26, weight: 840),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '$discovered of ${specimens.length} specimens discovered',
                                style: GameType.text(
                                  13,
                                  color: GameColors.gold,
                                  weight: 680,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            AnimatedMeter(
              value: specimens.isEmpty ? 0 : discovered / specimens.length,
              tint: color,
              height: 6,
              label: '${category.label} progress',
            ),
            const SizedBox(height: 14),
            _InfoCard(
              title: 'DEFINITION',
              body: published?['description'] ?? guide.definition,
              edge: color.withValues(alpha: 0.4),
            ),
            const SizedBox(height: 10),
            _BulletCard(
              title: 'WHAT BELONGS HERE',
              items:
                  snapshot.content.classificationExamples(
                    category,
                    'examples',
                  ) ??
                  guide.belongs,
              icon: Icons.check_circle_outline_rounded,
              tint: GameColors.mint,
            ),
            const SizedBox(height: 10),
            _BulletCard(
              title: 'DOES NOT BELONG',
              items:
                  snapshot.content.classificationExamples(
                    category,
                    'nonexamples',
                  ) ??
                  guide.doesNotBelong,
              icon: Icons.cancel_outlined,
              tint: const Color(0xFFF8ADA3),
            ),
            const SizedBox(height: 10),
            _InfoCard(
              title: 'PREPARATION & DISPOSAL GUIDANCE',
              body:
                  '${published?['preparation'] ?? guide.preparation}\n\n${published?['guidance'] ?? guide.disposalGuidance}',
            ),
            const SizedBox(height: 10),
            _InfoCard(
              title: 'ENVIRONMENTAL SIGNIFICANCE',
              body: guide.environmentalSignificance,
            ),
            const SizedBox(height: 10),
            _InfoCard(
              title: 'COMMON MISTAKES & SAFETY',
              body:
                  '${guide.commonMistakes}\n\n${published?['safety'] ?? guide.safetyConsiderations}',
            ),
            const SizedBox(height: 10),
            _InfoCard(
              title: 'LOCAL POLICY NOTE (RA 9003 / DENR-EMB)',
              body: guide.localPolicyNote,
            ),
            if (published?['sources'] case final sources?) ...[
              const SizedBox(height: 10),
              SelectionArea(
                child: _InfoCard(title: 'EDUCATIONAL SOURCES', body: sources),
              ),
            ],
            const SizedBox(height: 16),
            Text(
              'SPECIMENS IN ${category.label.toUpperCase()} (${specimens.length})',
              style: GameType.label(11.5, color: color),
            ),
            const SizedBox(height: 8),
            for (final specimen in specimens) ...[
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

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.title, required this.body, this.edge});
  final String title;
  final String body;
  final Color? edge;

  @override
  Widget build(BuildContext context) => Container(
    decoration: archiveCardDecoration(edge: edge),
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: GameType.label(11, color: GameColors.gold)),
        const SizedBox(height: 6),
        Text(body, style: GameType.text(14, height: 1.35)),
      ],
    ),
  );
}

class _BulletCard extends StatelessWidget {
  const _BulletCard({
    required this.title,
    required this.items,
    required this.icon,
    required this.tint,
  });

  final String title;
  final List<String> items;
  final IconData icon;
  final Color tint;

  @override
  Widget build(BuildContext context) => Container(
    decoration: archiveCardDecoration(edge: tint.withValues(alpha: 0.36)),
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: GameType.label(11, color: tint)),
        const SizedBox(height: 8),
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 17, color: tint),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(item, style: GameType.text(13.5, height: 1.3)),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

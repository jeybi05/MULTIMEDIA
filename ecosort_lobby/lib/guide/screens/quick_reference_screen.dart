import 'package:flutter/material.dart';

import '../../models/level_definition.dart';
import '../../models/maze_material.dart';
import '../../theme/game_theme.dart';
import '../../ui/waste_bin_badge.dart';
import '../models/archive_models.dart';
import '../widgets/archive_widgets.dart';

class QuickReferenceScreen extends StatelessWidget {
  const QuickReferenceScreen({
    this.content = const PublishedArchiveContent(),
    super.key,
  });

  final PublishedArchiveContent content;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: GameColors.deep,
      appBar: AppBar(
        backgroundColor: GameColors.deep,
        title: Text('Quick Reference', style: GameType.text(20, weight: 810)),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Container(
              decoration: archiveCardDecoration(
                edge: GameColors.mint.withValues(alpha: 0.45),
              ),
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'WHY TWO SORTING SYSTEMS?',
                    style: GameType.label(11, color: GameColors.mint),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Waste Catcher uses four primary waste classifications (Biodegradable, Recyclable, Residual, Special Waste).\n\n'
                    'Living Maze uses five material-specific destinations (Paper, Organic, Plastic, Glass, Metal). Both games share the same waste catalog, and not every waste specimen is eligible for Maze gameplay (for example, residual hygiene items and hazardous electronics stay out of Maze material bays).',
                    style: GameType.text(14, height: 1.35),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'FOUR WASTE CATCHER CLASSIFICATIONS',
              style: GameType.label(11.5, color: GameColors.gold),
            ),
            const SizedBox(height: 8),
            for (final category in WasteClassification.values)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: archiveCardDecoration(
                  edge: wasteBinColor(category).withValues(alpha: 0.35),
                ),
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    WasteBinMark(category, size: 34),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            category.label,
                            style: GameType.text(
                              15,
                              weight: 770,
                              color: wasteBinColor(category),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            content
                                    .classificationExamples(
                                      category,
                                      'examples',
                                    )
                                    ?.join(' · ') ??
                                switch (category) {
                                  WasteClassification.biodegradable => 'Compostable kitchen scraps, fruit peels, and yard leaves.',
                                  WasteClassification.recyclable => 'Clean dry paper, cardboard, accepted rigid plastics, glass, and metal cans.',
                                  WasteClassification.residual => 'Soiled paper, multi-layer sachets, wrappers, and non-recyclable items.',
                                  WasteClassification.special => 'Batteries, electronics, bulbs, and household chemicals for safe separate drop-off.',
                                },
                            style: GameType.text(
                              13,
                              color: GameColors.muted,
                              height: 1.28,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            Text(
              'FIVE LIVING MAZE MATERIAL BAYS',
              style: GameType.label(11.5, color: GameColors.mint),
            ),
            const SizedBox(height: 8),
            for (final mat in MazeMaterial.values)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: archiveCardDecoration(),
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Image.asset(
                      'assets/art/maze/bin-${mat.name}.png',
                      width: 34,
                      height: 34,
                      excludeFromSemantics: true,
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.recycling_rounded,
                        size: 28,
                        color: GameColors.mint,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            mat.label,
                            style: GameType.text(15, weight: 770),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            mat.explanation,
                            style: GameType.text(
                              13,
                              color: GameColors.muted,
                              height: 1.28,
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
    );
  }
}

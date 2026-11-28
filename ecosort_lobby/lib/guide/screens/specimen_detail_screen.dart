import 'package:flutter/material.dart';

import '../../theme/game_theme.dart';
import '../../ui/game_controls.dart';
import '../../ui/waste_bin_badge.dart';
import '../data/archive_catalog_data.dart';
import '../models/archive_models.dart';
import '../widgets/archive_widgets.dart';

class SpecimenDetailScreen extends StatefulWidget {
  const SpecimenDetailScreen({
    required this.specimenId,
    required this.snapshot,
    required this.onToggleBookmark,
    required this.onSelectRelated,
    this.reducedMotion = false,
    super.key,
  });

  final String specimenId;
  final ArchiveSnapshot snapshot;
  final Future<void> Function(String itemId) onToggleBookmark;
  final ValueChanged<ArchiveSpecimen> onSelectRelated;
  final bool reducedMotion;

  @override
  State<SpecimenDetailScreen> createState() => _SpecimenDetailScreenState();
}

class _SpecimenDetailScreenState extends State<SpecimenDetailScreen> {
  void _openEnlargedView(BuildContext context, ArchiveSpecimen specimen) {
    final transformController = TransformationController();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: GameColors.surface,
      sheetAnimationStyle:
          widget.reducedMotion || MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
      builder: (context) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      specimen.name,
                      style: GameType.text(18, weight: 810),
                    ),
                  ),
                  TextButton.icon(
                    key: const ValueKey('specimen-zoom-reset'),
                    onPressed: () =>
                        transformController.value = Matrix4.identity(),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Reset'),
                  ),
                  IconButton(
                    key: const ValueKey('specimen-zoom-close'),
                    tooltip: 'Close inspection',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: (MediaQuery.sizeOf(context).height * 0.45).clamp(
                  190.0,
                  420.0,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      const ArchiveArtBackdrop(
                        specimenPedestalAsset,
                        shade: 0.45,
                      ),
                      InteractiveViewer(
                        transformationController: transformController,
                        minScale: 0.8,
                        maxScale: 4.5,
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Image.asset(
                              specimen.item.asset,
                              fit: BoxFit.contain,
                              semanticLabel: specimen.name,
                              errorBuilder: (_, _, _) => Icon(
                                classificationIcon(specimen.category),
                                size: 64,
                                color: wasteBinColor(specimen.category),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Pinch to zoom · Drag to pan · Tap Reset to recenter',
                style: GameType.text(12.5, color: GameColors.muted),
              ),
            ],
          ),
        ),
      ),
    ).whenComplete(transformController.dispose);
  }

  List<ArchiveSpecimen> _relatedSpecimens(ArchiveSpecimen current) {
    final others = widget.snapshot.specimens.where((s) => s.id != current.id);
    final scored = <(ArchiveSpecimen, int)>[];
    for (final candidate in others) {
      var score = 0;
      if (candidate.category == current.category) score += 2;
      if (current.mazeMaterial != null &&
          candidate.mazeMaterial == current.mazeMaterial) {
        score += 3;
      }
      if (score > 0) scored.add((candidate, score));
    }
    scored.sort((a, b) => b.$2.compareTo(a.$2));
    return scored.take(4).map((entry) => entry.$1).toList();
  }

  @override
  Widget build(BuildContext context) {
    final specimen = widget.snapshot.byId(widget.specimenId);
    if (specimen == null) {
      return Scaffold(
        backgroundColor: GameColors.deep,
        appBar: AppBar(backgroundColor: GameColors.deep),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: ArchiveEmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Specimen not found',
              message:
                  'The requested waste specimen (${widget.specimenId}) is not in the active catalog.',
              actionLabel: 'Back to Archive',
              onAction: () => Navigator.of(context).pop(),
            ),
          ),
        ),
      );
    }

    final color = wasteBinColor(specimen.category);
    final stats = specimen.stats;
    final accuracy = stats.accuracy;
    final related = _relatedSpecimens(specimen);

    return Scaffold(
      backgroundColor: GameColors.deep,
      appBar: AppBar(
        backgroundColor: GameColors.deep,
        title: Text('Specimen Inspection', style: GameType.text(19, weight: 810)),
        actions: [
          IconButton(
            key: const ValueKey('specimen-bookmark-btn'),
            tooltip: specimen.isBookmarked
                ? 'Remove bookmark'
                : 'Bookmark specimen',
            onPressed: () => widget.onToggleBookmark(specimen.id),
            icon: Icon(
              specimen.isBookmarked
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_outline_rounded,
              color: specimen.isBookmarked ? GameColors.gold : GameColors.ink,
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            // Interactive Specimen Stage
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  key: const ValueKey('specimen-inspect-stage'),
                  onTap: () => _openEnlargedView(context, specimen),
                  child: Stack(
                    children: [
                      const Positioned.fill(
                        child: ArchiveArtBackdrop(
                          specimenPedestalAsset,
                          shade: 0.65,
                        ),
                      ),
                      Container(
                        height: 220,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: color.withValues(alpha: 0.48),
                          ),
                        ),
                        child: Stack(
                          children: [
                            Center(
                              child: Container(
                                width: 152,
                                height: 152,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(
                                    colors: [
                                      color.withValues(alpha: 0.22),
                                      GameColors.deep.withValues(alpha: 0.65),
                                    ],
                                  ),
                                  border: Border.all(
                                    color: color.withValues(alpha: 0.55),
                                    width: 1.5,
                                  ),
                                ),
                                padding: const EdgeInsets.all(22),
                                child: Image.asset(
                                  specimen.item.asset,
                                  fit: BoxFit.contain,
                                  semanticLabel: specimen.name,
                                  errorBuilder: (_, _, _) => Icon(
                                    classificationIcon(specimen.category),
                                    size: 54,
                                    color: color,
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              right: 12,
                              bottom: 12,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: GameColors.deep.withValues(alpha: 0.85),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: GameColors.edge),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.zoom_in_rounded,
                                      size: 18,
                                      color: GameColors.mint,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      'Inspect',
                                      style: GameType.text(
                                        12.5,
                                        weight: 720,
                                        color: GameColors.mint,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Title & Badges
            Text(specimen.name, style: GameType.text(24, weight: 840)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                ClassificationChipLabel(specimen.category, showBin: true),
                if (specimen.mazeMaterial case final mat?)
                  Chip(
                    label: Text(
                      'Material: ${mat.label}',
                      style: GameType.text(12, weight: 690),
                    ),
                    backgroundColor: GameColors.surface,
                    side: const BorderSide(color: GameColors.edge),
                  ),
                DiscoveryBadge(specimen.discoveryState),
              ],
            ),
            const SizedBox(height: 12),

            // Bookmark & Inspect row
            Row(
              children: [
                Expanded(
                  child: GameAction(
                    specimen.isBookmarked ? 'Bookmarked' : 'Bookmark',
                    key: const ValueKey('specimen-bookmark-action'),
                    tint: specimen.isBookmarked
                        ? GameColors.gold
                        : GameColors.mint,
                    onPressed: () => widget.onToggleBookmark(specimen.id),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GameAction(
                    'Enlarge View',
                    tint: GameColors.lavender,
                    onPressed: () => _openEnlargedView(context, specimen),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Gameplay Classification Mapping
            _SectionCard(
              title: 'GAMEPLAY CLASSIFICATION',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _MappingRow(
                    'Waste Catcher',
                    '${specimen.category.label} Bin',
                    color,
                  ),
                  const SizedBox(height: 8),
                  _MappingRow(
                    'Living Maze',
                    specimen.mazeMaterial != null
                        ? '${specimen.mazeMaterial!.label} Bay'
                        : 'Not eligible for Maze gameplay',
                    specimen.mazeMaterial != null
                        ? GameColors.mint
                        : GameColors.muted,
                  ),
                  const SizedBox(height: 8),
                  _MappingRow(
                    'Eco Quiz Topics',
                    specimen.quizTopics.isNotEmpty
                        ? specimen.quizTopics.map((t) => t.label).join(', ')
                        : 'Not directly referenced in current quiz deck',
                    specimen.quizTopics.isNotEmpty
                        ? GameColors.lavender
                        : GameColors.muted,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Personal Specimen Statistics
            _SectionCard(
              title: 'PERSONAL SPECIMEN STATISTICS',
              child: stats.encounters == 0
                  ? Text(
                      'No gameplay encounters recorded yet. Sort or quiz this specimen in any game mode to log accuracy and mastery.',
                      style: GameType.text(
                        13.5,
                        color: GameColors.muted,
                        height: 1.3,
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 12,
                          runSpacing: 10,
                          children: [
                            _MiniStat('ENCOUNTERS', '${stats.encounters}'),
                            _MiniStat('CORRECT', '${stats.correct}'),
                            _MiniStat('INCORRECT', '${stats.incorrect}'),
                            _MiniStat('MISSED', '${stats.missed}'),
                            _MiniStat(
                              'ACCURACY',
                              accuracy == null ? '—' : '${accuracy.round()}%',
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        AnimatedMeter(
                          value: stats.masteryProgress(widget.snapshot.policy),
                          tint: specimen.isMastered
                              ? GameColors.gold
                              : GameColors.mint,
                          height: 6,
                          label: 'Specimen mastery progress',
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 12),

            // Educational Content
            _SectionCard(
              title: 'DISPOSAL & ENVIRONMENTAL GUIDANCE',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    specimen.item.explanation,
                    style: GameType.text(14.5, height: 1.35),
                  ),
                  if (specimen.item.recognitionTip case final tip?) ...[
                    const SizedBox(height: 10),
                    _LabeledNote('RECOGNITION CUE', tip),
                  ],
                  if (specimen.item.disposalMethod case final disposal?) ...[
                    const SizedBox(height: 10),
                    _LabeledNote('PROPER DISPOSAL', disposal),
                  ],
                  if (specimen.info.preparation.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _LabeledNote('PREPARATION', specimen.info.preparation),
                  ],
                  if (specimen.info.commonSources.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _LabeledNote(
                      'COMMON SOURCES',
                      specimen.info.commonSources.join(' · '),
                    ),
                  ],
                  if (specimen.item.environmentalImpact case final impact?) ...[
                    const SizedBox(height: 10),
                    _LabeledNote('ENVIRONMENTAL IMPACT', impact),
                  ],
                  if (specimen.info.recyclingConsiderations.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _LabeledNote(
                      'RECOVERY & RECYCLING',
                      specimen.info.recyclingConsiderations,
                    ),
                  ],
                  if (specimen.info.commonMistakes.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _LabeledNote(
                      'COMMON MISTAKES',
                      specimen.info.commonMistakes,
                    ),
                  ],
                  if (specimen.item.handlingPrecaution case final safety?) ...[
                    const SizedBox(height: 10),
                    _LabeledNote(
                      'SAFETY PRECAUTION',
                      safety,
                      color: const Color(0xFFF8ADA3),
                    ),
                  ],
                ],
              ),
            ),

            if (related.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                'RELATED SPECIMENS',
                style: GameType.label(11.5, color: GameColors.mint),
              ),
              const SizedBox(height: 8),
              for (final item in related) ...[
                SpecimenInventoryCard(
                  specimen: item,
                  onTap: () => widget.onSelectRelated(item),
                ),
                const SizedBox(height: 8),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    decoration: archiveCardDecoration(),
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: GameType.label(11, color: GameColors.gold)),
        const SizedBox(height: 8),
        child,
      ],
    ),
  );
}

class _MappingRow extends StatelessWidget {
  const _MappingRow(this.game, this.value, this.tint);
  final String game;
  final String value;
  final Color tint;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        width: 112,
        child: Text(
          game,
          style: GameType.text(13, color: GameColors.muted, weight: 650),
        ),
      ),
      Expanded(
        child: Text(
          value,
          style: GameType.text(13.5, color: tint, weight: 720),
        ),
      ),
    ],
  );
}

class _MiniStat extends StatelessWidget {
  const _MiniStat(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: GameType.label(10)),
      const SizedBox(height: 2),
      Text(value, style: GameType.text(16, weight: 800, color: GameColors.gold)),
    ],
  );
}

class _LabeledNote extends StatelessWidget {
  const _LabeledNote(this.label, this.text, {this.color = GameColors.mint});
  final String label;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: GameType.label(10.5, color: color)),
      const SizedBox(height: 3),
      Text(text, style: GameType.text(13.5, color: GameColors.ink, height: 1.32)),
    ],
  );
}

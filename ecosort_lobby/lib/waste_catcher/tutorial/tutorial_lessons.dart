import 'package:flutter/material.dart';

import '../../models/level_definition.dart';
import '../../models/lobby_data.dart';
import '../../theme/game_theme.dart';
import '../../ui/outpost_style.dart';
import '../../ui/game_controls.dart';
import '../../ui/game_glyph.dart';
import '../../ui/waste_bin_badge.dart';
import 'practice_controller.dart';
import 'training_bay.dart';
import 'tutorial_content.dart';

class BinGuideLesson extends StatefulWidget {
  const BinGuideLesson({super.key});

  @override
  State<BinGuideLesson> createState() => _BinGuideLessonState();
}

class _BinGuideLessonState extends State<BinGuideLesson> {
  var _category = WasteClassification.biodegradable;

  @override
  Widget build(BuildContext context) {
    final category = _category;
    final lesson = binLessons[category]!;
    final illustration = tutorialItems.firstWhere(
      (item) => item.category == category,
    );
    final tint = wasteBinColor(category);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BinPalette(
          selected: category,
          onSelect: (choice) => setState(() => _category = choice),
        ),
        const SizedBox(height: 13),
        DecoratedBox(
          decoration: gamePanel(radius: 17, edge: tint.withValues(alpha: .60)),
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 88,
                      height: 92,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          colors: [
                            tint.withValues(alpha: .31),
                            const Color(0xFF0B2328),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: tint.withValues(alpha: .50)),
                      ),
                      child: WasteItemSprite(illustration),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SORTING REFERENCE',
                            style: outpostLabel(12, color: tint),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            category.label,
                            style: GameType.text(23, weight: 810, height: 1),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            lesson.description,
                            style: GameType.text(
                              13,
                              color: GameColors.muted,
                              height: 1.25,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 13),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final example in lesson.examples)
                      TutorialTag(example, tint: tint),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class BinPalette extends StatelessWidget {
  const BinPalette({this.selected, this.onSelect, super.key});

  final WasteClassification? selected;
  final ValueChanged<WasteClassification>? onSelect;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(12) / 12;
    return LayoutBuilder(
      builder: (context, width) {
        final columns = width.maxWidth < 345 || scale > 1.25 ? 2 : 4;
        const spacing = 6.0;
        final cell = (width.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final category in WasteClassification.values)
              SizedBox(
                width: cell,
                child: onSelect == null
                    ? WasteBinBadge(category)
                    : GamePressable(
                        key: ValueKey('bin-lesson-${category.name}'),
                        label: 'Learn about ${category.label}',
                        selected: selected == category,
                        onPressed: () => onSelect?.call(category),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: selected == category
                                  ? wasteBinColor(category)
                                  : Colors.transparent,
                            ),
                          ),
                          child: WasteBinBadge(category),
                        ),
                      ),
              ),
          ],
        );
      },
    );
  }
}

class TutorialTag extends StatelessWidget {
  const TutorialTag(this.text, {this.tint = GameColors.gold, super.key});
  final String text;
  final Color tint;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: tint.withValues(alpha: .10),
      borderRadius: BorderRadius.circular(7),
      border: Border.all(color: tint.withValues(alpha: .27)),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      child: Text(
        text,
        style: GameType.text(11, weight: 680, color: tint, height: 1.1),
      ),
    ),
  );
}

class HudLesson extends StatefulWidget {
  const HudLesson({required this.round, this.level, super.key});

  final PracticeController round;
  final LevelProgress? level;

  @override
  State<HudLesson> createState() => _HudLessonState();
}

class _HudLessonState extends State<HudLesson> {
  bool _paused = false;
  int _metric = 0;

  @override
  Widget build(BuildContext context) {
    final settings = widget.level?.definition?.settings;
    final time = settings?.timeLimitSeconds;
    final lives = settings?.startingLives;
    final goal = widget.level?.definition?.completionRequirement;
    final metrics = [
      for (final (label, example, explanation) in hudExamples)
        (
          label,
          switch (label) {
            'Time' when time != null => '$time s',
            'Lives' when lives != null => '$lives',
            _ => example,
          },
          label == 'Objective' && goal != null ? goal : explanation,
        ),
    ];
    final (label, _, explanation) = metrics[_metric];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TrainingBay(
          round: widget.round,
          mode: BayMode.overview,
          paused: _paused,
          compact: true,
        ),
        const SizedBox(height: 9),
        DecoratedBox(
          decoration: gamePanel(radius: 13, edge: const Color(0xFF826443)),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 5,
                  children: [
                    Text(
                      'EXAMPLE HUD',
                      style: outpostLabel(13, color: GameColors.gold),
                    ),
                    GamePressable(
                      label: _paused ? 'Resume demo' : 'Pause demo',
                      onPressed: () => setState(() => _paused = !_paused),
                      child: SizedBox(
                        height: 48,
                        child: Center(
                          child: TutorialTag(
                            _paused ? '▶  Resume demo' : 'Ⅱ  Pause demo',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                LayoutBuilder(
                  builder: (context, limits) {
                    final scale =
                        MediaQuery.textScalerOf(context).scale(11) / 11;
                    final columns = limits.maxWidth >= 330 && scale <= 1.25
                        ? 4
                        : 2;
                    const gap = 5.0;
                    final width =
                        (limits.maxWidth - gap * (columns - 1)) / columns;
                    return Wrap(
                      spacing: gap,
                      runSpacing: gap,
                      children: [
                        for (var index = 0; index < metrics.length; index++)
                          SizedBox(
                            width: width,
                            child: GamePressable(
                              label: 'Explain ${metrics[index].$1}',
                              selected: _metric == index,
                              onPressed: () => setState(() => _metric = index),
                              child: Container(
                                constraints: const BoxConstraints(
                                  minHeight: 49,
                                ),
                                padding: const EdgeInsets.all(5),
                                decoration: BoxDecoration(
                                  color: _metric == index
                                      ? const Color(0xFF473826)
                                      : GameColors.surface,
                                  borderRadius: BorderRadius.circular(7),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      metrics[index].$1,
                                      style: GameType.text(
                                        10,
                                        color: GameColors.muted,
                                      ),
                                    ),
                                    Text(
                                      metrics[index].$2,
                                      style: GameType.text(
                                        13,
                                        weight: 770,
                                        color: GameColors.gold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 8),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    '${_paused ? 'Paused · ' : ''}$label · $explanation',
                    style: GameType.text(
                      13,
                      color: GameColors.muted,
                      height: 1.26,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class TrainingCompleteMedal extends StatelessWidget {
  const TrainingCompleteMedal({
    required this.sorted,
    required this.total,
    super.key,
  });

  final int sorted;
  final int total;

  @override
  Widget build(BuildContext context) => Container(
    height: 202,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: GameColors.deep,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFF97754B)),
    ),
    child: Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          GameAssets.trainingBay,
          fit: BoxFit.cover,
          alignment: const Alignment(0, -.32),
          excludeFromSemantics: true,
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              colors: [Color(0x780F2B2D), Color(0xDF081F25)],
            ),
          ),
        ),
        Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: .58, end: 1),
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 470),
            curve: Curves.easeOutBack,
            builder: (_, scale, child) =>
                Transform.scale(scale: scale, child: child),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 98,
                  height: 98,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: const RadialGradient(
                      colors: [Color(0xFF4D5737), Color(0xFF122F30)],
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(color: GameColors.gold, width: 2),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0xA8FFBD65),
                        blurRadius: 24,
                        spreadRadius: 3,
                      ),
                    ],
                  ),
                  child: const GameGlyph(
                    Glyph.check,
                    color: GameColors.mint,
                    size: 51,
                  ),
                ),
                const SizedBox(height: 12),
                TutorialTag('$sorted / $total ITEMS SORTED'),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

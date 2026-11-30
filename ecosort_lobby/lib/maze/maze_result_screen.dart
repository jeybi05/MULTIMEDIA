import 'package:flutter/material.dart';

import '../ui/waste_artwork.dart';

import '../models/lobby_data.dart';
import '../models/maze_material.dart';
import '../models/sorting_result.dart';
import '../theme/game_theme.dart';
import '../ui/outpost_style.dart';
import '../ui/game_controls.dart';
import 'maze_levels.dart';
import 'maze_result.dart';
import 'maze_style.dart';

class MazeReward {
  const MazeReward({
    required this.xp,
    this.previousBest,
    this.next,
    this.unlocked,
    this.campaignCleared = false,
  });
  final int xp;
  final int? previousBest;
  final PlayRecommendation? next;
  final LevelProgress? unlocked;
  final bool campaignCleared;
}

class MazeResultScreen extends StatelessWidget {
  const MazeResultScreen({
    required this.launch,
    required this.level,
    required this.result,
    required this.reward,
    required this.saving,
    required this.saveFailed,
    required this.onRetrySave,
    required this.onRetry,
    required this.onExit,
    required this.onNext,
    required this.onReview,
    required this.reducedMotion,
    super.key,
  });
  final PlayRecommendation launch;
  final MazeLevel level;
  final MazeResult result;
  final MazeReward? reward;
  final bool saving, saveFailed, reducedMotion;
  final VoidCallback onRetrySave, onRetry, onExit, onReview;
  final ValueChanged<PlayRecommendation> onNext;

  @override
  Widget build(BuildContext context) {
    final cleared = result.completed;
    final accent = cleared ? GameColors.mint : mazeCoral;
    final next = reward?.next;
    final title = reward?.campaignCleared == true && cleared
        ? 'Living Maze Master'
        : cleared
        ? 'Trail Cleared'
        : 'Trail Incomplete';
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: MazeScenery(
                      launch.level.definition?.stage?.art ?? mazePanorama,
                    ),
                  ),
                  if (!cleared)
                    const Positioned.fill(
                      child: ColoredBox(color: Color(0x520A1615)),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 50, 16, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${level.definition.stage!.name.toUpperCase()} · LEVEL ${launch.level.number}',
                          style: outpostLabel(13, color: accent),
                        ),
                        const SizedBox(height: 7),
                        Text(title, style: GameType.text(33, weight: 870)),
                        Text(
                          launch.level.title,
                          style: GameType.text(17, weight: 650),
                        ),
                        if (cleared) ...[
                          const SizedBox(height: 10),
                          TweenAnimationBuilder<double>(
                            duration:
                                reducedMotion ||
                                    MediaQuery.disableAnimationsOf(context)
                                ? Duration.zero
                                : const Duration(milliseconds: 450),
                            tween: Tween(begin: 0, end: 1),
                            builder: (_, value, child) =>
                                Opacity(opacity: value, child: child),
                            child: Semantics(
                              label: '${result.stars} out of 3 stars',
                              child: Row(
                                children: [
                                  for (var star = 0; star < 3; star++)
                                    Icon(
                                      star < result.stars
                                          ? Icons.star_rounded
                                          : Icons.star_outline_rounded,
                                      size: 42,
                                      color: star < result.stars
                                          ? GameColors.gold
                                          : GameColors.muted,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ] else ...[
                          const SizedBox(height: 8),
                          Text(
                            _failureText(result, level),
                            style: GameType.text(
                              15,
                              color: mazeCoral,
                              weight: 700,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 11),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: gamePanel(radius: 17, edge: mazeEdge),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 15,
                    runSpacing: 11,
                    children: [
                      _ResultMetric(
                        'SCORE / TARGET',
                        '${result.score} / ${level.targetScore}',
                      ),
                      _ResultMetric('ACCURACY', '${result.accuracy.round()}%'),
                      _ResultMetric(
                        'TIME USED',
                        '${result.duration.inSeconds}s',
                      ),
                      _ResultMetric('BEST COMBO', '${result.bestCombo}×'),
                      _ResultMetric('LIVES LEFT', '${result.lives}'),
                    ],
                  ),
                  const Divider(height: 22, color: mazeEdge),
                  Text(
                    '${result.correct} correct · ${result.incorrect} incorrect · ${result.unfinished} unfinished',
                    style: GameType.text(14, color: GameColors.muted),
                  ),
                  if (reward case final receipt?) ...[
                    if (cleared)
                      Text(
                        '+${receipt.xp} XP',
                        style: GameType.text(
                          16,
                          weight: 800,
                          color: GameColors.mint,
                        ),
                      ),
                    if (receipt.previousBest == null ||
                        result.score > receipt.previousBest!)
                      Text(
                        'New personal best',
                        style: GameType.text(
                          14,
                          weight: 720,
                          color: GameColors.gold,
                        ),
                      ),
                    if (receipt.unlocked case final level?)
                      Text(
                        'Level ${level.number} unlocked · ${level.title}',
                        style: GameType.text(14, color: GameColors.mint),
                      ),
                  ],
                  if (!cleared) ...[
                    const SizedBox(height: 9),
                    Text(
                      _learningTip(result),
                      style: GameType.text(14, color: mazeCream, height: 1.23),
                    ),
                  ],
                  if (saving)
                    const Padding(
                      padding: EdgeInsets.only(top: 10),
                      child: LinearProgressIndicator(),
                    ),
                  if (saveFailed)
                    TextButton(
                      onPressed: onRetrySave,
                      child: const Text(
                        'Progress could not be saved. Try again.',
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 13),
            GameAction(
              key: const ValueKey('maze-result-primary'),
              next != null
                  ? 'Next Level · ${next.level.number}'
                  : cleared
                  ? 'Replay Level'
                  : 'Retry Level',
              tint: accent,
              onPressed: saving
                  ? null
                  : next == null
                  ? onRetry
                  : () => onNext(next),
              branded: true,
            ),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                if (next != null)
                  TextButton(
                    onPressed: saving ? null : onRetry,
                    child: const Text('Replay Level'),
                  ),
                TextButton.icon(
                  key: const ValueKey('maze-review'),
                  onPressed: onReview,
                  icon: const Icon(Icons.fact_check_outlined, size: 19),
                  label: Text('Review Answers (${result.deliveries.length})'),
                ),
                TextButton(
                  key: const ValueKey('maze-result-campaign'),
                  onPressed: saving ? null : onExit,
                  child: const Text('Return to Campaign'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

String _failureText(
  MazeResult result,
  MazeLevel level,
) => switch (result.failureReason) {
  FailureReason.noLivesRemaining => 'No lives remaining',
  _ when result.correct < level.requiredCorrect =>
    'Time expired · ${level.requiredCorrect - result.correct} more correct deliveries needed',
  _ when result.score < level.targetScore =>
    'Time expired · ${level.targetScore - result.score} more points needed',
  _ when result.accuracy < level.accuracy =>
    'Time expired · ${level.accuracy}% accuracy required',
  _ => 'Time expired',
};

String _learningTip(MazeResult result) {
  final confusions = <(MazeMaterial, MazeMaterial), int>{};
  for (final event in result.deliveries) {
    if (event.outcome == MazeOutcome.incorrect && event.selected != null) {
      final pair = (event.expected, event.selected!);
      confusions.update(pair, (count) => count + 1, ifAbsent: () => 1);
    }
  }
  if (confusions.isNotEmpty) {
    final most = confusions.entries.reduce(
      (a, b) => a.value >= b.value ? a : b,
    );
    return '${most.value} ${most.key.$1.label} ${most.value == 1 ? 'item went' : 'items went'} to ${most.key.$2.label}. Compare those materials before choosing a route.';
  }
  final last = result.deliveries
      .where((event) => event.outcome == MazeOutcome.unfinished)
      .lastOrNull;
  if (last != null) {
    return 'Plan the path to ${last.expected.label} from the starting marker before moving the ${last.item.name.toLowerCase()}.';
  }
  if (result.correct > 0) {
    return 'Keep using the material labels at each bay, then look ahead at the next junction.';
  }
  return 'Read the current item and pick a bay before tracing a path from the starting marker.';
}

class _ResultMetric extends StatelessWidget {
  const _ResultMetric(this.label, this.value);
  final String label, value;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: outpostLabel(11, color: GameColors.muted)),
      const SizedBox(height: 5),
      Text(value, style: GameType.text(20, weight: 810, color: mazeCream)),
    ],
  );
}

class MazeReviewScreen extends StatefulWidget {
  const MazeReviewScreen({
    required this.result,
    required this.levelTitle,
    super.key,
  });
  final MazeResult result;
  final String levelTitle;

  @override
  State<MazeReviewScreen> createState() => _MazeReviewScreenState();
}

class _MazeReviewScreenState extends State<MazeReviewScreen> {
  MazeOutcome? _filter;

  String _label(MazeOutcome? outcome) => switch (outcome) {
    null => 'All',
    MazeOutcome.correct => 'Correct',
    MazeOutcome.incorrect => 'Incorrect',
    MazeOutcome.unfinished => 'Unfinished',
  };
  int _count(MazeOutcome? outcome) => outcome == null
      ? widget.result.deliveries.length
      : widget.result.deliveries
            .where((event) => event.outcome == outcome)
            .length;

  @override
  Widget build(BuildContext context) {
    final outcomes = widget.result.deliveries.indexed
        .where((entry) => _filter == null || entry.$2.outcome == _filter)
        .toList();
    return Scaffold(
      backgroundColor: mazeDark,
      appBar: outpostAppBar(context, title: 'Trail Review'),
      body: OutpostBackdrop(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.levelTitle,
                            style: GameType.text(26, weight: 830),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            _learningTip(widget.result),
                            style: GameType.text(
                              15,
                              color: mazeCream,
                              height: 1.28,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 7,
                            runSpacing: 4,
                            children: [
                              for (final outcome in [
                                null,
                                ...MazeOutcome.values,
                              ])
                                ChoiceChip(
                                  selectedColor: mazeChipSelection,
                                  backgroundColor: mazeDark,
                                  checkmarkColor: GameColors.mint,
                                  side: const BorderSide(color: mazeEdge),
                                  label: Text(
                                    '${_label(outcome)} (${_count(outcome)})',
                                  ),
                                  selected: _filter == outcome,
                                  onSelected: (_) =>
                                      setState(() => _filter = outcome),
                                ),
                            ],
                          ),
                          if (outcomes.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 16),
                              child: Text('No deliveries match this filter.'),
                            ),
                        ],
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 20),
                    sliver: SliverList.separated(
                      itemCount: outcomes.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, index) {
                        final (sequence, event) = outcomes[index];
                        return _ReviewDelivery(
                          key: ValueKey('maze-delivery-$sequence'),
                          event: event,
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ReviewDelivery extends StatelessWidget {
  const _ReviewDelivery({required this.event, super.key});
  final MazeDelivery event;

  @override
  Widget build(BuildContext context) {
    final (label, icon, tint) = switch (event.outcome) {
      MazeOutcome.correct => (
        'Correct',
        Icons.check_circle_outline,
        GameColors.mint,
      ),
      MazeOutcome.incorrect => ('Incorrect', Icons.error_outline, mazeCoral),
      MazeOutcome.unfinished => (
        'Unfinished',
        Icons.hourglass_empty,
        GameColors.gold,
      ),
    };
    return DecoratedBox(
      decoration: gamePanel(radius: 14, edge: mazeEdge),
      child: ExpansionTile(
        leading: Image(
          image: wasteArtworkProvider(event.item.asset),
          height: 42,
          width: 42,
          excludeFromSemantics: true,
          errorBuilder: (_, _, _) => const Icon(Icons.recycling),
        ),
        title: Text(event.item.name, style: GameType.text(16, weight: 780)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5, bottom: 2),
          child: Wrap(
            spacing: 5,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Icon(icon, size: 15, color: tint),
              Text(
                '$label · ${event.expected.label}',
                style: GameType.text(13, color: tint),
              ),
            ],
          ),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(14, 2, 14, 15),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 6,
            children: [
              if (event.selected case final selected?)
                Text('Selected · ${selected.label}', style: GameType.text(14)),
              Text(
                'Correct bay · ${event.expected.label}',
                style: GameType.text(14, color: materialTint(event.expected)),
              ),
              Text(
                '${event.scoreChange > 0 ? '+' : ''}${event.scoreChange} points',
                style: GameType.text(14),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(event.explanation, style: GameType.text(14, height: 1.35)),
          if (event.item.recognitionTip case final tip?) ...[
            const SizedBox(height: 7),
            Text(
              tip,
              style: GameType.text(14, height: 1.35, color: GameColors.muted),
            ),
          ],
        ],
      ),
    );
  }
}

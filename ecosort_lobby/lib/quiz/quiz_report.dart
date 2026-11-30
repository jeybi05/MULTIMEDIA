import 'package:flutter/material.dart';

import '../ui/waste_artwork.dart';

import '../models/lobby_data.dart';
import '../theme/game_theme.dart';
import '../ui/outpost_style.dart';
import 'quiz_levels.dart';
import 'quiz_question.dart';
import 'quiz_session.dart';
import 'quiz_style.dart';

const labSuccess = Color(0xFFC9F29C);

class QuizReward {
  const QuizReward({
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

String quizMarkLabel(QuizMark mark) => switch (mark) {
  QuizMark.correct => 'Correct',
  QuizMark.incorrect => 'Incorrect',
  QuizMark.unanswered => 'Unanswered',
};

Color quizMarkTint(QuizMark mark) => switch (mark) {
  QuizMark.correct => labSuccess,
  QuizMark.incorrect => labWrong,
  QuizMark.unanswered => labGold,
};

String quizRecommendation(QuizResult result) {
  final needsWork = <QuizTopic, int>{};
  for (final answer in result.outcomes.where(
    (entry) => entry.mark == QuizMark.incorrect,
  )) {
    needsWork.update(
      answer.round.question.topic,
      (count) => count + 1,
      ifAbsent: () => 1,
    );
  }
  if (needsWork.isNotEmpty) {
    final topic = needsWork.entries
        .reduce((a, b) => a.value >= b.value ? a : b)
        .key;
    return switch (topic) {
      QuizTopic.sorting => 'Revisit Waste Segregation. Compare the whole item’s condition with the written collection label.',
      QuizTopic.materials => 'Revisit Material Recovery. Identify the specimen’s main material, then check which items the local program accepts.',
      QuizTopic.organics => 'Revisit Organics. Check the accepted feedstock list and separate ordinary plastic packaging.',
      QuizTopic.special => 'Revisit Special Waste. Compare the designated collection routes and the safe reporting steps.',
      QuizTopic.prevention => 'Revisit Waste Prevention. Look for the action that reduces waste before collection.',
      QuizTopic.coast => 'Revisit Waterways & Cleanup. Identify the safe boundary and report risks to the event lead.',
      QuizTopic.collection => 'Revisit Collection Systems. Read the local schedule, stream label, and handoff rules.',
    };
  }
  if (result.count(QuizMark.unanswered) > 0) {
    return 'Some questions were unanswered. Read the action or classification being asked for first, then check each option.';
  }
  return 'You completed every challenge correctly. Try the next mission to apply the same reasoning to new evidence.';
}

class QuizReport extends StatelessWidget {
  const QuizReport({
    required this.result,
    required this.launch,
    required this.level,
    required this.reward,
    required this.saving,
    required this.saveFailed,
    required this.reducedMotion,
    required this.onRetry,
    required this.onExit,
    required this.onNext,
    required this.onReview,
    required this.onSaveAgain,
    super.key,
  });
  final QuizResult result;
  final QuizLevel level;
  final PlayRecommendation launch;
  final QuizReward? reward;
  final bool saving, saveFailed, reducedMotion;
  final VoidCallback onRetry, onExit, onReview, onSaveAgain;
  final ValueChanged<PlayRecommendation> onNext;

  @override
  Widget build(BuildContext context) {
    final completed = result.completed;
    final next = reward?.next;
    final tint = completed ? labSuccess : labWrong;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 550),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 16),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: LabArt(
                      launch.level.definition?.stage?.art ?? quizHall,
                      shade: .96,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 69, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'MISSION ${launch.level.number} · ${level.definition.stage?.name.toUpperCase() ?? 'FIELD LABORATORY'}',
                          style: outpostLabel(12, color: tint),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          completed
                              ? (reward?.campaignCleared == true
                                    ? 'Tideglass Research Master'
                                    : 'Mission Cleared')
                              : 'Mission Incomplete',
                          style: GameType.text(34, height: 1, weight: 865),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          launch.level.title,
                          style: GameType.text(17, weight: 700),
                        ),
                        if (completed) ...[
                          const SizedBox(height: 8),
                          TweenAnimationBuilder<double>(
                            tween: Tween(begin: .58, end: 1),
                            duration:
                                reducedMotion ||
                                    MediaQuery.disableAnimationsOf(context)
                                ? Duration.zero
                                : const Duration(milliseconds: 480),
                            curve: Curves.easeOutCubic,
                            builder: (_, value, child) =>
                                Opacity(opacity: value, child: child),
                            child: Semantics(
                              label: '${result.stars} stars earned',
                              child: Row(
                                children: [
                                  for (var star = 0; star < 3; star++)
                                    Icon(
                                      star < result.stars
                                          ? Icons.star_rounded
                                          : Icons.star_outline_rounded,
                                      size: 39,
                                      color: star < result.stars
                                          ? labGold
                                          : GameColors.muted,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ] else ...[
                          const SizedBox(height: 10),
                          Text(
                            switch (result.failure) {
                              QuizFailure.time => 'Answer time expired',
                              QuizFailure.energy => 'Research energy depleted',
                              _ => 'Research objectives were missed',
                            },
                            style: GameType.text(
                              15,
                              weight: 780,
                              color: labWrong,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Container(
              decoration: labSurface(context),
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 16,
                    runSpacing: 10,
                    children: [
                      _ReportMetric(
                        'SCORE / TARGET',
                        '${result.score} / ${level.target}',
                      ),
                      _ReportMetric('ACCURACY', '${result.accuracy.round()}%'),
                      _ReportMetric('BEST STREAK', '${result.bestStreak}'),
                      _ReportMetric('ENERGY', '${result.energy}'),
                      _ReportMetric(
                        'ANSWER TIME',
                        '${result.elapsed.inSeconds}s',
                      ),
                    ],
                  ),
                  const Divider(height: 20, color: labLine),
                  Text(
                    '${result.correct} correct · ${result.count(QuizMark.incorrect)} incorrect · ${result.count(QuizMark.unanswered)} unanswered',
                    style: GameType.text(
                      14,
                      height: 1.22,
                      color: GameColors.muted,
                    ),
                  ),
                  if (reward case final receipt?) ...[
                    if (completed)
                      Text(
                        '+${receipt.xp} XP',
                        style: GameType.text(17, color: tint, weight: 820),
                      ),
                    if (receipt.previousBest == null ||
                        result.score > receipt.previousBest!)
                      Text(
                        'New personal best',
                        style: GameType.text(14, color: labGold, weight: 750),
                      ),
                    if (receipt.unlocked case final unlocked?)
                      Text(
                        'Mission ${unlocked.number} unlocked · ${unlocked.title}',
                        style: GameType.text(14, color: labAccent),
                      ),
                  ],
                  if (!completed) ...[
                    const SizedBox(height: 8),
                    Text(
                      quizRecommendation(result),
                      style: GameType.text(14, height: 1.26),
                    ),
                  ],
                  if (saving)
                    const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: LinearProgressIndicator(),
                    ),
                  if (saveFailed)
                    TextButton(
                      onPressed: onSaveAgain,
                      child: const Text(
                        'Could not save the report. Try again.',
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            LabAction(
              next == null
                  ? (completed ? 'Replay Mission' : 'Retry Mission')
                  : 'Next Mission · ${next.level.number}',
              key: const ValueKey('quiz-result-primary'),
              onPress: saving
                  ? null
                  : next == null
                  ? onRetry
                  : () => onNext(next),
            ),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 6,
              runSpacing: 3,
              children: [
                if (next != null)
                  TextButton(
                    onPressed: saving ? null : onRetry,
                    child: const Text('Replay Mission'),
                  ),
                TextButton(
                  key: const ValueKey('quiz-review'),
                  onPressed: onReview,
                  child: Text(
                    'Review Answers (${result.outcomes.length})',
                    style: const TextStyle(color: labAccent),
                  ),
                ),
                TextButton(
                  key: const ValueKey('quiz-result-exit'),
                  onPressed: saving ? null : onExit,
                  child: const Text(
                    'Return to Campaign',
                    style: TextStyle(color: labAccent),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportMetric extends StatelessWidget {
  const _ReportMetric(this.label, this.value);
  final String label, value;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: outpostLabel(11)),
      const SizedBox(height: 5),
      Text(value, style: GameType.text(20, weight: 800, color: labGold)),
    ],
  );
}

class QuizReviewScreen extends StatefulWidget {
  const QuizReviewScreen({
    required this.result,
    required this.missionTitle,
    super.key,
  });
  final QuizResult result;
  final String missionTitle;
  @override
  State<QuizReviewScreen> createState() => _QuizReviewScreenState();
}

class _QuizReviewScreenState extends State<QuizReviewScreen> {
  QuizMark? _filter;

  @override
  Widget build(BuildContext context) {
    final outcomes = widget.result.outcomes.indexed
        .where((entry) => _filter == null || entry.$2.mark == _filter)
        .toList();
    return Scaffold(
      backgroundColor: labDark,
      appBar: outpostAppBar(context, title: 'Research Log'),
      body: OutpostBackdrop(
        child: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 580),
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(14, 7, 14, 11),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.missionTitle,
                            style: GameType.text(25, weight: 820),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '${widget.result.score} points · ${widget.result.accuracy.round()}% accuracy',
                            style: GameType.text(
                              15,
                              color: labGold,
                              weight: 710,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            quizRecommendation(widget.result),
                            style: GameType.text(14, height: 1.27),
                          ),
                          const SizedBox(height: 9),
                          Wrap(
                            spacing: 5,
                            runSpacing: 5,
                            children: [
                              for (final mark in [null, ...QuizMark.values])
                                ChoiceChip(
                                  key: ValueKey(
                                    'quiz-filter-${mark?.name ?? 'all'}',
                                  ),
                                  selected: _filter == mark,
                                  label: Text(
                                    mark == null
                                        ? 'All (${widget.result.outcomes.length})'
                                        : '${quizMarkLabel(mark)} (${widget.result.count(mark)})',
                                  ),
                                  selectedColor: OutpostColors.selected,
                                  backgroundColor: labPanel,
                                  checkmarkColor: labAccent,
                                  side: const BorderSide(color: labLine),
                                  onSelected: (_) =>
                                      setState(() => _filter = mark),
                                ),
                            ],
                          ),
                          if (outcomes.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 16),
                              child: Text('No questions in this filter.'),
                            ),
                        ],
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
                    sliver: SliverList.separated(
                      itemCount: outcomes.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 7),
                      itemBuilder: (_, index) {
                        final (number, event) = outcomes[index];
                        final item = event.round.specimen;
                        return DecoratedBox(
                          decoration: labSurface(context),
                          child: ExpansionTile(
                            key: ValueKey('quiz-review-question-$number'),
                            leading: item == null
                                ? Icon(
                                    quizIcon(event.round.question.kind),
                                    color: labAccent,
                                  )
                                : Image(
                                    image: wasteArtworkProvider(item.asset),
                                    width: 35,
                                    height: 35,
                                    excludeFromSemantics: true,
                                  ),
                            title: Text(
                              item?.name ?? event.round.question.prompt,
                              style: GameType.text(
                                15,
                                weight: 730,
                                height: 1.18,
                              ),
                            ),
                            subtitle: Text(
                              quizMarkLabel(event.mark),
                              style: GameType.text(
                                13,
                                color: quizMarkTint(event.mark),
                              ),
                            ),
                            childrenPadding: const EdgeInsets.fromLTRB(
                              13,
                              0,
                              13,
                              13,
                            ),
                            children: [
                              if (item != null)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Text(event.round.question.prompt),
                                ),
                              QuizAnswerEvidence(event: event, showArt: true),
                            ],
                          ),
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

class QuizAnswerEvidence extends StatelessWidget {
  const QuizAnswerEvidence({
    required this.event,
    this.showArt = false,
    super.key,
  });
  final QuizOutcome event;
  final bool showArt;

  @override
  Widget build(BuildContext context) {
    final round = event.round;
    final task = round.question.task;
    final response = event.response;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showArt && round.question.art != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(11),
              child: SizedBox(
                height: 112,
                width: double.infinity,
                child: LabArt(round.question.art!, shade: .35),
              ),
            ),
          ),
        if (response == null)
          Text(
            'No answer submitted',
            style: GameType.text(15, color: labGold, weight: 760),
          ),
        ...switch (task) {
          ChoiceTask(:final answer) => [
            if (response is QuizChoice)
              _EvidenceLine('Your response', round.label(response.option)),
            _EvidenceLine('Correct answer', round.label(answer)),
          ],
          MatchTask(:final answers) => [
            for (final id in round.itemOrder)
              Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Image(
                      image: wasteArtworkProvider(round.specimens[id]!.asset),
                      width: 36,
                      height: 36,
                      excludeFromSemantics: true,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            round.specimens[id]!.name,
                            style: GameType.text(14, weight: 780),
                          ),
                          if (response is QuizMatches)
                            _EvidenceLine(
                              event.grade?.parts[id] == true
                                  ? 'Correct assignment'
                                  : 'Your assignment',
                              round.label(response.assignments[id]!),
                            ),
                          _EvidenceLine('Expected', round.label(answers[id]!)),
                          if (showArt)
                            Text(
                              round.specimens[id]!.explanation,
                              style: GameType.text(
                                13,
                                height: 1.23,
                                color: GameColors.muted,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
          SequenceTask(:final acceptedOrders) => [
            if (response is QuizOrder)
              _EvidenceLine(
                'Your order',
                response.steps.indexed
                    .map((entry) => '${entry.$1 + 1}. ${round.label(entry.$2)}')
                    .join('\n'),
              ),
            _EvidenceLine(
              acceptedOrders.length == 1 ? 'Correct order' : 'Reference order',
              acceptedOrders.first.indexed
                  .map((entry) => '${entry.$1 + 1}. ${round.label(entry.$2)}')
                  .join('\n'),
            ),
          ],
        },
        const SizedBox(height: 7),
        Text(
          round.question.explanation,
          style: GameType.text(14, height: 1.28),
        ),
        if (round.specimen?.disposalMethod case final String guidance
            when showArt)
          Padding(
            padding: const EdgeInsets.only(top: 7),
            child: Text(
              guidance,
              style: GameType.text(13, color: GameColors.muted),
            ),
          ),
        const SizedBox(height: 7),
        Text(
          '${event.points > 0 ? '+' : ''}${event.points} points${event.energyChange < 0 ? ' · ${event.energyChange} energy' : ''}',
          style: GameType.text(
            13,
            weight: 760,
            color: quizMarkTint(event.mark),
          ),
        ),
      ],
    );
  }
}

class _EvidenceLine extends StatelessWidget {
  const _EvidenceLine(this.label, this.text);
  final String label, text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 5),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: outpostLabel(12, color: labAccent)),
        const SizedBox(height: 3),
        Text(text, style: GameType.text(14, height: 1.25, weight: 670)),
      ],
    ),
  );
}

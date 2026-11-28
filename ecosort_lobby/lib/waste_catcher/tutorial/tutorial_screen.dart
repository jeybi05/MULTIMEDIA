import 'package:flutter/material.dart';

import '../../models/lobby_data.dart';
import '../../models/sorting_result.dart';
import '../../theme/game_theme.dart';
import '../../ui/outpost_style.dart';
import '../../ui/game_controls.dart';
import '../../ui/game_glyph.dart';
import 'practice_controller.dart';
import 'training_bay.dart';
import 'tutorial_content.dart';
import 'tutorial_lessons.dart';

enum TutorialExit { returnToLevels, startPlaying }

class CatcherTutorialScreen extends StatefulWidget {
  const CatcherTutorialScreen({
    required this.mode,
    required this.level,
    super.key,
  });

  final ModeProgress mode;
  final LevelProgress? level;

  @override
  State<CatcherTutorialScreen> createState() => _CatcherTutorialScreenState();
}

class _CatcherTutorialScreenState extends State<CatcherTutorialScreen> {
  TutorialStage _stage = TutorialStage.welcome;
  final _round = PracticeController(TutorialStage.welcome);
  bool _leaving = false;

  PlayRecommendation? get _launch {
    final level = widget.level;
    return level == null ? null : widget.mode.launchLevel(level);
  }

  void _go(TutorialStage stage) {
    if (_leaving || _stage == stage) return;
    if (stage != TutorialStage.ready) _round.enter(stage);
    setState(() => _stage = stage);
  }

  void _next() => _go(TutorialStage.values[_stage.index + 1]);

  void _exit({required bool play}) {
    if (_leaving) return;
    _leaving = true;
    Navigator.of(context).pop(
      play && _launch != null
          ? TutorialExit.startPlaying
          : TutorialExit.returnToLevels,
    );
  }

  @override
  void dispose() {
    _round.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: OutpostBackdrop(
      child: SafeArea(
        child: Column(
          children: [
            _TutorialHeader(
              game: widget.mode.game,
              stage: _stage,
              onBack: () => _exit(play: false),
              onSkip: () => _exit(play: true),
            ),
            Expanded(
              child: SingleChildScrollView(
                key: ValueKey(_stage),
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 17),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 180),
                      builder: (_, opacity, child) =>
                          Opacity(opacity: opacity, child: child),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _StageLead(stage: _stage),
                          const SizedBox(height: 13),
                          _stageContent(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            ListenableBuilder(
              listenable: _round,
              builder: (context, _) => _command(),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _stageContent() => switch (_stage) {
    TutorialStage.welcome => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TrainingBay(round: _round, mode: BayMode.overview),
        const SizedBox(height: 11),
        const BinPalette(),
      ],
    ),
    TutorialStage.controls ||
    TutorialStage.correct ||
    TutorialStage.incorrect ||
    TutorialStage.missed ||
    TutorialStage.practice => _ExerciseBody(stage: _stage, round: _round),
    TutorialStage.bins => const BinGuideLesson(),
    TutorialStage.hud => HudLesson(round: _round, level: widget.level),
    TutorialStage.ready => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TrainingCompleteMedal(
          key: const ValueKey('tutorial-complete'),
          sorted: _round.correctCount,
          total: _round.sequenceLength,
        ),
        const SizedBox(height: 12),
        Text(
          _launch == null
              ? 'Choose an available level to begin your shift.'
              : 'Level ${_launch!.level.number} · ${_launch!.level.title}',
          style: GameType.text(17, weight: 760),
        ),
        const SizedBox(height: 11),
        _SecondaryButton(
          'Replay Tutorial',
          Glyph.history,
          key: const ValueKey('tutorial-replay'),
          onPressed: () => _go(TutorialStage.welcome),
        ),
        if (_launch != null) ...[
          const SizedBox(height: 7),
          _SecondaryButton(
            'Return to Level Selection',
            Glyph.compass,
            key: const ValueKey('tutorial-return'),
            onPressed: () => _exit(play: false),
          ),
        ],
      ],
    ),
  };

  Widget _command() {
    final (label, action) = _primaryAction();
    final previous = _stage.index > 0 && _stage != TutorialStage.ready;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: OutpostColors.panel,
        border: Border(top: BorderSide(color: OutpostColors.divider)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(13, 8, 13, 9),
        child: Row(
          children: [
            Expanded(
              child: previous
                  ? Align(
                      alignment: Alignment.centerLeft,
                      child: _SecondaryButton(
                        'Previous',
                        Glyph.arrow,
                        reverse: true,
                        key: const ValueKey('tutorial-previous'),
                        onPressed: () =>
                            _go(TutorialStage.values[_stage.index - 1]),
                      ),
                    )
                  : Text(
                      _stage == TutorialStage.ready
                          ? 'SHIFT COMPLETE'
                          : 'SORTING DEPOT',
                      style: outpostLabel(12, color: GameColors.gold),
                    ),
            ),
            const SizedBox(width: 10),
            Flexible(
              flex: 2,
              child: Align(
                alignment: Alignment.centerRight,
                child: GameAction(
                  label,
                  key: const ValueKey('tutorial-primary'),
                  tint: action == null
                      ? const Color(0xFFA3B9B2)
                      : OutpostColors.lime,
                  onPressed: action,
                  branded: true,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  (String, VoidCallback?) _primaryAction() {
    switch (_stage) {
      case TutorialStage.welcome:
      case TutorialStage.bins:
      case TutorialStage.hud:
        return ('Continue', _next);
      case TutorialStage.controls:
        // For drag-and-drop controls stage, any successful interaction advances
        final result = _round.result;
        if (_round.running) return ('Item falling…', null);
        if (result == null) return ('Touch the item', null);
        return _round.passed ? ('Continue', _next) : ('Retry', _round.retry);
      case TutorialStage.ready:
        return _launch == null
            ? ('Return to Level Selection', () => _exit(play: false))
            : ('Start Playing', () => _exit(play: true));
      case TutorialStage.correct:
      case TutorialStage.incorrect:
      case TutorialStage.missed:
      case TutorialStage.practice:
        if (_round.running) return ('Item falling…', null);
        final result = _round.result;
        if (result == null) return ('Touch the item', null);
        if (_round.passed) {
          return (
            _stage == TutorialStage.practice ? 'Finish practice' : 'Continue',
            _next,
          );
        }
        if (_stage == TutorialStage.practice &&
            result.outcome == SortOutcome.correct) {
          return ('Next item', _round.nextItem);
        }
        return ('Retry', _round.retry);
    }
  }
}

class _TutorialHeader extends StatelessWidget {
  const _TutorialHeader({
    required this.game,
    required this.stage,
    required this.onBack,
    required this.onSkip,
  });

  final GameDefinition game;
  final TutorialStage stage;
  final VoidCallback onBack;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: OutpostColors.ink,
      border: Border(bottom: BorderSide(color: OutpostColors.divider)),
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(11, 7, 13, 9),
      child: Column(
        children: [
          Row(
            children: [
              GamePressable(
                key: const ValueKey('tutorial-back'),
                label: 'Back',
                onPressed: onBack,
                child: SizedBox.square(
                  dimension: 48,
                  child: Center(
                    child: Transform.flip(
                      flipX: true,
                      child: const GameGlyph(
                        Glyph.arrow,
                        color: OutpostColors.lime,
                        size: 22,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${game.station} · ${game.name}'.toUpperCase(),
                      style: outpostLabel(11, color: GameColors.gold),
                    ),
                    const SizedBox(height: 4),
                    const OutpostTitle('How to Play', size: 26),
                  ],
                ),
              ),
              const SizedBox(width: 5),
              Flexible(
                flex: 0,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 91),
                  child: _SecondaryButton(
                    'Skip Tutorial',
                    Glyph.chevron,
                    key: const ValueKey('tutorial-skip'),
                    onPressed: onSkip,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Semantics(
            label: 'Stage ${stage.index + 1} of ${TutorialStage.values.length}',
            excludeSemantics: true,
            child: Row(
              children: [
                for (final marker in TutorialStage.values)
                  Expanded(
                    child: Container(
                      height: marker == stage ? 5 : 4,
                      margin: const EdgeInsets.only(right: 4),
                      decoration: BoxDecoration(
                        color: marker == stage
                            ? OutpostColors.lime
                            : marker.index < stage.index
                            ? GameColors.mint
                            : GameColors.edge,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                const SizedBox(width: 4),
                Text(
                  '${stage.index + 1} / ${TutorialStage.values.length}',
                  style: outpostLabel(12, color: GameColors.gold),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _StageLead extends StatelessWidget {
  const _StageLead({required this.stage});
  final TutorialStage stage;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          const GameGlyph(Glyph.compass, color: GameColors.gold, size: 15),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              '${(stage.index + 1).toString().padLeft(2, '0')}  /  ${stage.station.toUpperCase()}',
              style: outpostLabel(13, color: GameColors.gold),
            ),
          ),
        ],
      ),
      const SizedBox(height: 6),
      Text(
        stage.title,
        key: const ValueKey('tutorial-stage-title'),
        style: GameType.text(32, weight: 860, height: 1.02, spacing: -.85),
      ),
      const SizedBox(height: 6),
      Text(
        stage.instruction,
        style: GameType.text(14, color: GameColors.muted, height: 1.29),
      ),
    ],
  );
}

class _ExerciseBody extends StatelessWidget {
  const _ExerciseBody({required this.stage, required this.round});
  final TutorialStage stage;
  final PracticeController round;

  @override
  Widget build(BuildContext context) {
    final practice = stage == TutorialStage.practice;
    final movement = stage == TutorialStage.controls;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (practice) ...[
          ListenableBuilder(
            listenable: round,
            builder: (context, _) => Row(
              children: [
                Expanded(
                  child: Text(
                    '${round.correctCount} / ${round.sequenceLength} sorted',
                    style: GameType.text(
                      15,
                      weight: 780,
                      color: GameColors.gold,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                _SecondaryButton(
                  'Restart practice',
                  Glyph.history,
                  onPressed: () => round.enter(stage),
                ),
              ],
            ),
          ),
          const SizedBox(height: 5),
        ],
        TrainingBay(
          round: round,
          mode: movement ? BayMode.controls : BayMode.drill,
        ),
        const SizedBox(height: 7),
        ListenableBuilder(
          listenable: round,
          builder: (context, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (round.result case final result?) ...[
                _TrainingMessage(
                  title: catchTitle(_outcomeKind(result.outcome)),
                  text: catchExplanation(
                    _outcomeKind(result.outcome),
                    round.item,
                  ),
                  positive: result.outcome == SortOutcome.correct,
                ),
                if (drillNote(stage) case final note?) ...[
                  const SizedBox(height: 7),
                  Text(
                    note,
                    style: GameType.text(
                      12,
                      color: GameColors.muted,
                      height: 1.27,
                    ),
                  ),
                  if (round.passed)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: _SecondaryButton(
                        'Try another drop',
                        Glyph.history,
                        onPressed: round.retry,
                      ),
                    ),
                ],
              ] else
                _TrainingMessage(
                  title: round.item.name,
                  text: movement
                      ? 'Touch the item, hold your finger, and drag it into the correct bin.'
                      : round.running
                      ? 'Touch and hold the falling item to grab it.'
                      : 'Touch the item, drag it to its matching bin, then release.',
                ),
              if (practice) ...[
                const SizedBox(height: 8),
                AnimatedMeter(
                  value: round.correctCount / round.sequenceLength,
                  label: 'Practice progress',
                  tint: OutpostColors.lime,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

CatchKind _outcomeKind(SortOutcome outcome) => switch (outcome) {
  SortOutcome.correct => CatchKind.correct,
  SortOutcome.incorrect => CatchKind.incorrect,
  SortOutcome.missed => CatchKind.missed,
};

class _TrainingMessage extends StatelessWidget {
  const _TrainingMessage({
    required this.title,
    required this.text,
    this.positive,
  });
  final String title;
  final String text;
  final bool? positive;

  @override
  Widget build(BuildContext context) {
    final tint = positive == true ? GameColors.mint : GameColors.gold;
    return Semantics(
      liveRegion: positive != null,
      child: DecoratedBox(
        decoration: gamePanel(radius: 12, edge: tint.withValues(alpha: .50)),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconTile(
                positive == true ? Glyph.check : Glyph.compass,
                tint,
                size: 32,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GameType.text(16, weight: 800, color: tint),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      text,
                      style: GameType.text(
                        13,
                        color: GameColors.muted,
                        height: 1.23,
                      ),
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

class _SecondaryButton extends StatelessWidget {
  const _SecondaryButton(
    this.text,
    this.glyph, {
    required this.onPressed,
    this.reverse = false,
    super.key,
  });
  final String text;
  final Glyph glyph;
  final VoidCallback onPressed;
  final bool reverse;

  @override
  Widget build(BuildContext context) => GamePressable(
    label: text,
    onPressed: onPressed,
    child: Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
      decoration: outpostGlass(context, radius: 13),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Transform.flip(
            flipX: reverse,
            child: GameGlyph(glyph, color: GameColors.gold, size: 15),
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: GameType.text(12, color: GameColors.ink, weight: 680),
            ),
          ),
        ],
      ),
    ),
  );
}

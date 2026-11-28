import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../data/mock_waste_catalog.dart';
import '../models/level_definition.dart';
import '../models/maze_material.dart';
import '../models/sorting_result.dart';
import '../theme/game_theme.dart';
import '../ui/outpost_style.dart';
import '../ui/game_controls.dart';
import '../waste_catcher/gameplay/sorting_audio.dart';
import 'maze_board.dart';
import 'maze_layout.dart';
import 'maze_levels.dart';
import 'maze_result.dart';
import 'maze_session.dart';
import 'maze_style.dart';

enum _Lesson {
  welcome(
    'Welcome to Living Maze',
    'Collect material from the starting marker and guide it to a labeled bay. Use the stone paths through the hedges.',
  ),
  materials(
    'Read the five bays',
    'Use the label and the symbol to identify a bay. Real-world collection colors vary by location.',
  ),
  hold(
    'Touch and guide',
    'Hold the item and move it up the stone path. You can lift your finger and grab it again from the same place.',
  ),
  wall(
    'Navigate around a hedge',
    'Try dragging sideways into the hedge beside the starting marker. Then follow the stone path upward around it.',
  ),
  correct(
    'Find the right bay',
    'Read the item and follow the marker dots to its correct bay.',
  ),
  wrong(
    'Learn from a wrong turn',
    'This practice asks you to deliver the item to the wrong bay. Follow the marker dots and read the feedback.',
  ),
  dashboard(
    'Read your trail instruments',
    'The clock starts after the countdown and stops on pause. Correct deliveries earn points. Wrong deliveries cost points and a life. Accuracy counts completed deliveries.',
  ),
  challenge(
    'Practice challenge',
    'Deliver two items correctly using the material labels and the path.',
  ),
  done(
    'Ready for Living Maze',
    'You can now choose a bay, navigate past hedges, and finish a delivery.',
  );

  const _Lesson(this.title, this.body);
  final String title, body;
  bool get interactive =>
      this == hold ||
      this == wall ||
      this == correct ||
      this == wrong ||
      this == challenge;
}

final _practiceLayout = MazeLayout(
  columns: 7,
  rows: 7,
  paths: {
    (1, 1),
    (1, 2),
    (1, 3),
    (2, 3),
    (3, 3),
    (4, 3),
    (5, 3),
    (5, 2),
    (5, 1),
    (3, 4),
    (3, 5),
  },
  start: (3, 5),
  destinations: {MazeMaterial.paper: (1, 1), MazeMaterial.organic: (5, 1)},
);
final _practiceRoutes = {
  for (final material in _practiceLayout.destinations.keys)
    material: _practiceLayout.routeTo(material),
};

const _practiceLevel = MazeLevel(
  definition: LevelDefinition(
    id: 'maze-practice',
    title: 'Practice Garden',
    difficulty: 'Training',
    description: 'Practice deliveries.',
  ),
  seed: 19,
  columns: 7,
  rows: 7,
  materials: [MazeMaterial.paper, MazeMaterial.organic],
  itemIds: ['banana', 'newspaper'],
  requiredCorrect: 2,
  seconds: 90,
  lives: 5,
  targetScore: 150,
  accuracy: 60,
  rewardXp: 0,
  extraPassages: 0,
);

class MazeTutorialScreen extends StatefulWidget {
  const MazeTutorialScreen({
    required this.canPlay,
    required this.onComplete,
    super.key,
  });
  final bool canPlay;
  final Future<void> Function() onComplete;

  @override
  State<MazeTutorialScreen> createState() => _MazeTutorialScreenState();
}

class _MazeTutorialScreenState extends State<MazeTutorialScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final _audio = SortingAudio();
  late final _ticker = createTicker(_onTick);
  var _lesson = _Lesson.welcome;
  MazeSession? _session;
  Duration? _previousTime;
  bool _passed = false, _visible = true, _finishing = false;
  bool _recorded = false, _recordError = false;
  MazeDelivery? _lastFeedback;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _visible = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    unawaited(_audio.prepare());
  }

  void _go(_Lesson lesson) {
    _audio.cue('button');
    _ticker.stop();
    _previousTime = null;
    _session?.removeListener(_check);
    _session?.dispose();
    setState(() {
      _lesson = lesson;
      _session = null;
      _passed = !lesson.interactive;
      _lastFeedback = null;
      if (lesson.interactive) {
        final practice = MazeSession(
          level: _practiceLevel,
          layout: _practiceLayout,
          items: _practiceLevel.items(defaultWasteItemRepository),
          practice: true,
          countdownLength: Duration.zero,
        )..start();
        _session = practice..addListener(_check);
      }
    });
    if (_session != null && _visible) _ticker.start();
    if (lesson == _Lesson.done) unawaited(_recordCompletion());
  }

  void _onTick(Duration now) {
    final previous = _previousTime;
    _previousTime = now;
    if (previous != null) _session?.advance(now - previous);
  }

  void _check() {
    final session = _session!;
    final outcome = session.latest;
    final achieved = switch (_lesson) {
      _Lesson.hold => session.everGrabbed && session.position.dy < 4.8,
      _Lesson.wall => session.wallContacts > 0 && session.position.dy < 3.85,
      _Lesson.correct => outcome?.outcome == MazeOutcome.correct,
      _Lesson.wrong => outcome?.outcome == MazeOutcome.incorrect,
      _Lesson.challenge => session.result?.completed == true,
      _ => true,
    };
    if (outcome != null && outcome != _lastFeedback) {
      _lastFeedback = outcome;
      if (outcome.outcome != MazeOutcome.unfinished) {
        _audio.cue(
          outcome.outcome == MazeOutcome.correct ? 'correct' : 'incorrect',
          tactile: true,
        );
      }
    }
    if (achieved && !_passed) {
      setState(() => _passed = true);
      _ticker.stop();
      session.pause();
    } else if (session.result != null) {
      _ticker.stop();
      setState(() {});
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _visible = state == AppLifecycleState.resumed;
    if (!_visible) {
      _session?.pause();
      _audio.silence();
      _ticker.stop();
      _previousTime = null;
    } else if (!_passed && _session?.state == SessionState.paused) {
      _session!.resume();
      _ticker.start();
    }
  }

  Future<void> _recordCompletion() async {
    if (_finishing || _recorded) return;
    setState(() {
      _finishing = true;
      _recordError = false;
    });
    try {
      await widget.onComplete();
      _recorded = true;
    } catch (_) {
      _recordError = true;
    } finally {
      if (mounted) setState(() => _finishing = false);
    }
  }

  void _back() {
    if (_lesson == _Lesson.welcome) {
      Navigator.of(context).pop(false);
    } else {
      _go(_Lesson.values[_lesson.index - 1]);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _session?.removeListener(_check);
    _session?.dispose();
    _audio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    return PopScope<bool>(
      canPop: _lesson == _Lesson.welcome,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        appBar: outpostAppBar(
          context,
          leading: BackButton(onPressed: _back),
          title: 'Maze Training',
          actions: [
            TextButton(
              key: const ValueKey('maze-skip-tutorial'),
              onPressed: () => Navigator.of(context).pop(widget.canPlay),
              style: TextButton.styleFrom(foregroundColor: OutpostColors.lime),
              child: const Text('Skip Tutorial'),
            ),
          ],
        ),
        backgroundColor: mazeDark,
        body: OutpostBackdrop(
          child: SafeArea(
            top: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 540),
                child: LayoutBuilder(
                  builder: (context, dimensions) {
                    final playHeight = (dimensions.maxHeight * .62).clamp(
                      220.0,
                      363.0,
                    );
                    return ListView(
                      padding: const EdgeInsets.fromLTRB(14, 8, 14, 15),
                      children: [
                        if (session == null) ...[
                          OutpostFrame(
                            padding: EdgeInsets.zero,
                            child: const SizedBox(
                              height: 130,
                              child: MazeScenery(mazePanorama),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        Text(
                          'LESSON ${_lesson.index + 1} / ${_Lesson.values.length}',
                          style: outpostLabel(12, color: OutpostColors.lime),
                        ),
                        const SizedBox(height: 5),
                        OutpostTitle(_lesson.title, size: 29),
                        const SizedBox(height: 5),
                        Text(
                          _lesson.body,
                          style: GameType.text(
                            14,
                            color: GameColors.muted,
                            height: 1.25,
                          ),
                        ),
                        if (_lesson == _Lesson.materials) ...[
                          const SizedBox(height: 11),
                          Wrap(
                            spacing: 7,
                            runSpacing: 7,
                            children: [
                              for (final material in MazeMaterial.values)
                                Container(
                                  width: 89,
                                  padding: const EdgeInsets.all(5),
                                  decoration: gamePanel(
                                    radius: 11,
                                    edge: mazeEdge,
                                  ),
                                  child: Column(
                                    children: [
                                      Image.asset(
                                        materialArt(material),
                                        key: ValueKey(
                                          'training-${material.name}',
                                        ),
                                        height: 56,
                                        width: 52,
                                        fit: BoxFit.contain,
                                        excludeFromSemantics: true,
                                        errorBuilder: (_, _, _) =>
                                            Icon(materialIcon(material)),
                                      ),
                                      Text(
                                        material.label,
                                        style: GameType.text(
                                          13,
                                          color: materialTint(material),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ],
                        if (session != null) ...[
                          const SizedBox(height: 10),
                          AnimatedBuilder(
                            animation: session,
                            builder: (_, _) {
                              final current = session.item;
                              final destination = current?.mazeMaterial;
                              final hint = switch (_lesson) {
                                _Lesson.correct => destination,
                                _Lesson.wrong when destination != null =>
                                  _practiceLevel.materials.firstWhere(
                                    (kind) => kind != destination,
                                  ),
                                _ => null,
                              };
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (current != null)
                                    Text(
                                      'Current item · ${current.name}',
                                      style: GameType.text(
                                        15,
                                        weight: 750,
                                        color: mazeCream,
                                      ),
                                    ),
                                  SizedBox(
                                    height: playHeight,
                                    child: RawGestureDetector(
                                      // This prevents the surrounding lesson scroll view from stealing a drag on the board.
                                      gestures: {
                                        EagerGestureRecognizer:
                                            GestureRecognizerFactoryWithHandlers<
                                              EagerGestureRecognizer
                                            >(
                                              EagerGestureRecognizer.new,
                                              (_) {},
                                            ),
                                      },
                                      child: MazeBoard(
                                        session: session,
                                        guide: _practiceRoutes[hint],
                                        onGrab: () =>
                                            _audio.cue('grab', tactile: true),
                                      ),
                                    ),
                                  ),
                                  if (_lastFeedback case final event?
                                      when event.outcome !=
                                          MazeOutcome.unfinished)
                                    Text(
                                      '${event.item.name} belongs in ${event.expected.label}. ${event.expected.explanation}',
                                      style: GameType.text(
                                        13,
                                        color:
                                            event.outcome == MazeOutcome.correct
                                            ? GameColors.mint
                                            : mazeCoral,
                                      ),
                                    ),
                                  if (!_passed &&
                                      _lesson == _Lesson.wall &&
                                      session.wallContacts > 0)
                                    Text(
                                      'Wall contact recorded. Now move up the path.',
                                      style: GameType.text(
                                        14,
                                        color: GameColors.mint,
                                      ),
                                    ),
                                  if (_lesson == _Lesson.challenge)
                                    Text(
                                      '${session.correct}/2 correct  ·  ${session.lives} lives',
                                      style: GameType.text(
                                        14,
                                        color: GameColors.mint,
                                      ),
                                    ),
                                  if (_passed)
                                    Text(
                                      'Exercise complete',
                                      style: GameType.text(
                                        15,
                                        weight: 750,
                                        color: GameColors.mint,
                                      ),
                                    ),
                                  TextButton(
                                    onPressed: () => _go(_lesson),
                                    child: const Text('Restart Practice'),
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                        if (_recordError)
                          TextButton(
                            onPressed: _recordCompletion,
                            child: const Text(
                              'Could not save training. Try again.',
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(14, 5, 14, 8),
          child: GameAction(
            key: const ValueKey('maze-tutorial-continue'),
            _lesson == _Lesson.done
                ? (widget.canPlay ? 'Start Playing' : 'Return to Campaign')
                : 'Continue',
            tint: (!_lesson.interactive || _passed) && !_finishing
                ? GameColors.mint
                : mazeDisabledTint,
            onPressed: (!_lesson.interactive || _passed) && !_finishing
                ? () {
                    if (_lesson == _Lesson.done) {
                      Navigator.of(context).pop(widget.canPlay);
                    } else {
                      _go(_Lesson.values[_lesson.index + 1]);
                    }
                  }
                : null,
            branded: true,
          ),
        ),
      ),
    );
  }
}

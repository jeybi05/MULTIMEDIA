import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../data/campaign_configuration.dart';
import '../models/lobby_data.dart';
import '../theme/game_theme.dart';
import '../ui/outpost_style.dart';
import '../waste_catcher/gameplay/pause_views.dart';
import '../waste_catcher/gameplay/sorting_audio.dart';
import 'quiz_console.dart';
import 'quiz_levels.dart';
import 'quiz_report.dart';
import 'quiz_repository.dart';
import 'quiz_session.dart';
import 'quiz_style.dart';

class QuizGameScreen extends StatefulWidget {
  const QuizGameScreen({
    required this.launch,
    required this.saveResult,
    this.repository,
    this.loadConfiguration = false,
    super.key,
  });
  final PlayRecommendation launch;
  final Future<QuizReward> Function(QuizResult) saveResult;
  final QuizQuestionRepository? repository;
  final bool loadConfiguration;

  @override
  State<QuizGameScreen> createState() => _QuizGameScreenState();
}

class _QuizGameScreenState extends State<QuizGameScreen>
    with WidgetsBindingObserver {
  final _audio = SortingAudio(labAmbience: true);
  final _random = Random();
  final _clock = Stopwatch();
  late PlayRecommendation _launch = widget.launch;
  QuizSession? _session;
  bool _loadingConfiguration = false;
  int _configurationRequest = 0;
  QuizPhase? _presented;
  Timer? _ticker;
  QuizReward? _reward;
  bool _saving = false,
      _saveFailed = false,
      _confirming = false,
      _closing = false,
      _reviewing = false;
  bool _foreground = true;
  bool _settings = false, _controls = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final state = WidgetsBinding.instance.lifecycleState;
    _foreground = state == null || state == AppLifecycleState.resumed;
    _startMission(_launch);
    unawaited(_prepareAudio());
  }

  Future<void> _prepareAudio() async {
    await _audio.prepare();
    if (!mounted) return;
    _audio.playing(_foreground && _session?.phase == QuizPhase.answering);
    setState(() {});
  }

  void _startMission(PlayRecommendation selection) {
    if (!widget.loadConfiguration || widget.repository != null) {
      _load(selection);
      return;
    }
    _loadingConfiguration = true;
    final request = ++_configurationRequest;
    unawaited(() async {
      final config = await loadCampaignConfiguration(selection.level.selectionId, 'quiz');
      if (!mounted || request != _configurationRequest) return;
      setState(() {
        _loadingConfiguration = false;
        _load(selection, config: config);
      });
    }());
  }

  void _load(PlayRecommendation selection, {CampaignConfiguration? config}) {
    _stopClock();
    _session?.removeListener(_observe);
    _session?.dispose();
    _session = null;
    _error = null;
    _saving = false;
    _saveFailed = false;
    _reward = null;
    _settings = false;
    _controls = false;
    _launch = selection;
    final launch = selection.mode.launchLevel(selection.level);
    final original = quizLevelFor(selection.level.selectionId);
    if (launch == null || original == null || config?.presentation.available == false) {
      _error = 'This mission is locked or no longer available.';
      return;
    }
    try {
      final repository = widget.repository ?? defaultQuizRepository;
      final level = config?.quizSettings(original) ?? original;
      final session = QuizSession(
        level: level,
        rounds: config?.quizRounds(level, _random) ?? repository.select(level, _random),
        configurationVersion: config?.version,
        quizVersion: config?.quizVersion,
        random: _random,
      );
      _session = session..addListener(_observe);
      if (!_foreground) session.pause();
      _presented = session.phase;
      _startClock();
    } on FormatException catch (error) {
      debugPrint('Field Laboratory mission unavailable: $error');
      _error = 'The research material could not be loaded. Return to the campaign to try again.';
    }
  }

  void _observe() {
    final session = _session!;
    if (session.phase == _presented || !mounted) return;
    _presented = session.phase;
    if (session.phase == QuizPhase.answering) {
      _startClock();
      _audio.playing(true);
    } else {
      _stopClock();
      if (session.phase == QuizPhase.paused) _audio.silence();
    }
    if (session.phase == QuizPhase.feedback) {
      _audio.cue(
        session.latest!.mark == QuizMark.correct
            ? (session.streak == 3 || session.streak == 5 ? 'combo' : 'correct')
            : 'incorrect',
        tactile: true,
      );
    }
    if (session.result case final result?) {
      _audio.playing(false);
      _audio.cue(result.completed ? 'complete' : 'fail', tactile: true);
      unawaited(_persist(result));
    }
    setState(() {});
  }

  void _startClock() {
    if (!_foreground ||
        _session?.phase != QuizPhase.answering ||
        _ticker != null) {
      return;
    }
    _clock
      ..reset()
      ..start();
    _ticker = Timer.periodic(
      const Duration(milliseconds: 160),
      (_) => _flushClock(),
    );
  }

  void _flushClock() {
    if (!_clock.isRunning) return;
    final time = _clock.elapsed;
    _clock.reset();
    _session?.advance(time);
  }

  void _stopClock() {
    _ticker?.cancel();
    _ticker = null;
    _clock
      ..stop()
      ..reset();
  }

  void _pause() {
    _flushClock();
    _session?.pause();
    _audio.silence();
  }

  void _resume() {
    if (!_foreground) return;
    _session?.resume();
    if (_session?.phase == QuizPhase.feedback) _audio.playing(true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground) _pause();
  }

  Future<void> _persist(QuizResult result) async {
    if (_saving || _reward != null) return;
    _saving = true;
    _saveFailed = false;
    try {
      final receipt = await widget.saveResult(result);
      if (mounted && identical(_session?.result, result)) {
        setState(() => _reward = receipt);
      }
    } catch (_) {
      if (mounted && identical(_session?.result, result)) {
        setState(() => _saveFailed = true);
      }
    } finally {
      _saving = false;
      if (mounted) setState(() {});
    }
  }

  void _exit() {
    if (_closing || _saving) return;
    _closing = true;
    _session?.abandon();
    Navigator.of(context).pop(_launch.level.selectionId);
  }

  void _restart(PlayRecommendation launch) {
    if (_closing || _saving) return;
    _audio.cue('button');
    setState(() => _startMission(launch));
    _audio.playing(_foreground);
  }

  Future<void> _confirm({required bool exit}) async {
    if (_confirming || _closing) return;
    _confirming = true;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: labPanel,
        title: Text(exit ? 'Leave this mission?' : 'Restart this mission?'),
        content: const Text(
          'Only completed attempt reports are added to your record.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          LabAction(
            exit ? 'Leave Mission' : 'Restart',
            key: const ValueKey('quiz-confirm'),
            onPress: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );
    _confirming = false;
    if (!mounted || accepted != true) return;
    if (exit) {
      _exit();
    } else {
      _restart(_launch);
    }
  }

  Future<void> _review(QuizResult result) async {
    if (_reviewing || _closing) return;
    final title = _session?.level.definition.title ?? _launch.level.title;
    _reviewing = true;
    _audio.cue('button');
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          settings: const RouteSettings(name: '/quiz/review'),
          builder: (_) => QuizReviewScreen(
            result: result,
            missionTitle: title,
          ),
        ),
      );
    } finally {
      _reviewing = false;
    }
  }

  void _back() {
    if (_confirming || _closing || _reviewing) return;
    final phase = _session?.phase;
    if (_session?.result != null || phase == null) {
      _exit();
    } else if (_settings || _controls) {
      setState(() {
        _settings = false;
        _controls = false;
      });
    } else if (phase == QuizPhase.paused) {
      _resume();
    } else {
      _pause();
    }
  }

  @override
  void dispose() {
    _stopClock();
    WidgetsBinding.instance.removeObserver(this);
    _session?.removeListener(_observe);
    _session?.dispose();
    _audio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    final result = session?.result;
    final paused = session?.phase == QuizPhase.paused;
    return PopScope<String>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        backgroundColor: labDark,
        body: OutpostBackdrop(
          child: SafeArea(
            child: _loadingConfiguration
                ? const Center(child: CircularProgressIndicator())
                : session == null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(17),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_error ?? 'Mission unavailable'),
                          TextButton(
                            onPressed: _exit,
                            child: const Text('Return to Campaign'),
                          ),
                        ],
                      ),
                    ),
                  )
                : result != null
                ? QuizReport(
                    result: result,
                    launch: _launch,
                    level: session.level,
                    reward: _reward,
                    saving: _saving,
                    saveFailed: _saveFailed,
                    reducedMotion: _audio.reducedMotion,
                    onRetry: () => _restart(_launch),
                    onExit: _exit,
                    onNext: _restart,
                    onReview: () => _review(result),
                    onSaveAgain: () {
                      setState(() => unawaited(_persist(result)));
                    },
                  )
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      const Positioned.fill(child: LabArt(quizHall, shade: 1)),
                      const Positioned.fill(
                        child: ColoredBox(color: Color(0xBA061D26)),
                      ),
                      ExcludeSemantics(
                        excluding: paused,
                        child: IgnorePointer(
                          ignoring: paused,
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 570),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _QuizHud(
                                    session: session,
                                    number: _launch.level.number,
                                    onPause: _pause,
                                  ),
                                  Expanded(
                                    child: QuizConsole(
                                      key: ValueKey((session, session.index)),
                                      round: session.round,
                                      feedback:
                                          session.latest?.round == session.round
                                          ? session.latest
                                          : null,
                                      reducedMotion: _audio.reducedMotion,
                                      nextLabel:
                                          session.index + 1 ==
                                                  session.rounds.length ||
                                              session.energy == 0
                                          ? 'View Research Report'
                                          : 'Next Question',
                                      onSubmit: (answer) {
                                        _flushClock();
                                        session.submit(
                                          session.round.question.id,
                                          answer,
                                        );
                                      },
                                      onNext: session.next,
                                      onInteract: () =>
                                          _audio.cue('button', tactile: true),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (paused) _pauseView(),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _pauseView() => ColoredBox(
    color: const Color(0xF0061D26),
    child: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            decoration: labSurface(context),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'RESEARCH PAUSED',
                  style: outpostLabel(13, color: labGold),
                ),
                const SizedBox(height: 6),
                Text(
                  _session?.level.definition.title ?? _launch.level.title,
                  style: GameType.text(27, weight: 810),
                ),
                const SizedBox(height: 13),
                if (_settings)
                  PauseSettingsView(
                    audio: _audio,
                    onSettingsChanged: () => setState(() {}),
                    onBack: () => setState(() => _settings = false),
                  )
                else if (_controls) ...[
                  const Text(
                    'Choose an answer and submit it. Matching accepts taps or a long-press drag. Sequence cards can be reordered by drag or arrows. The timer rests while you read feedback.',
                  ),
                  const SizedBox(height: 7),
                  TextButton(
                    onPressed: () => setState(() => _controls = false),
                    child: const Text('Back to Pause'),
                  ),
                ] else ...[
                  LabAction(
                    'Resume',
                    key: const ValueKey('quiz-resume'),
                    onPress: _resume,
                  ),
                  TextButton(
                    onPressed: () => setState(() => _controls = true),
                    child: const Text('Controls'),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _settings = true),
                    child: const Text('Sound & Motion Settings'),
                  ),
                  TextButton(
                    onPressed: () => _confirm(exit: false),
                    child: const Text('Restart Mission'),
                  ),
                  TextButton(
                    onPressed: () => _confirm(exit: true),
                    child: const Text('Exit to Campaign'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _QuizHud extends StatelessWidget {
  const _QuizHud({
    required this.session,
    required this.number,
    required this.onPause,
  });
  final QuizSession session;
  final int number;
  final VoidCallback onPause;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(14, 3, 14, 0),
    child: Container(
      decoration: labSurface(context),
      padding: const EdgeInsets.fromLTRB(11, 4, 7, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'FIELD LABORATORY   /   MISSION $number',
                      style: outpostLabel(11, color: labGold),
                    ),
                    Text(
                      session.level.definition.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GameType.text(18, weight: 810),
                    ),
                  ],
                ),
              ),
              IconButton(
                key: const ValueKey('quiz-pause'),
                tooltip: 'Pause Quiz',
                onPressed: onPause,
                icon: const Icon(Icons.pause_rounded, color: labAccent),
              ),
            ],
          ),
          AnimatedBuilder(
            animation: session,
            builder: (_, _) {
              final seconds = session.timeLeft?.inMilliseconds;
              final time = seconds == null ? null : (seconds / 1000).ceil();
              return Column(
                children: [
                  Row(
                    children: [
                      _HudValue('SCORE', '${session.score}'),
                      _HudValue('ENERGY', '${session.energy}'),
                      _HudValue('ACCURACY', '${session.accuracy.round()}%'),
                      _HudValue(
                        time == null ? 'STREAK' : 'TIME',
                        time == null
                            ? '${session.streak}×'
                            : '${time ~/ 60}:${(time % 60).toString().padLeft(2, '0')}',
                        tint: time != null && time <= 15 ? labWrong : labGold,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            for (
                              var index = 0;
                              index < session.rounds.length;
                              index++
                            )
                              Expanded(
                                child: Container(
                                  margin: const EdgeInsets.only(right: 3),
                                  height: 4,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(4),
                                    color: index <= session.index
                                        ? labAccent
                                        : labLine,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        '${session.index + 1}/${session.rounds.length}',
                        style: GameType.text(13, weight: 790, color: labAccent),
                      ),
                      if (time != null && session.streak >= 2) ...[
                        const SizedBox(width: 7),
                        Text(
                          '${session.streak}×',
                          style: GameType.text(13, weight: 790, color: labGold),
                        ),
                      ],
                    ],
                  ),
                ],
              );
            },
          ),
        ],
      ),
    ),
  );
}

class _HudValue extends StatelessWidget {
  const _HudValue(this.label, this.value, {this.tint = labGold});
  final String label, value;
  final Color tint;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(label, style: outpostLabel(10)),
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: GameType.text(17, weight: 810, color: tint),
          ),
        ),
      ],
    ),
  );
}

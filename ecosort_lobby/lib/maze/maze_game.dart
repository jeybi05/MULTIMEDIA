import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../data/campaign_configuration.dart';
import '../data/mock_waste_catalog.dart';
import '../data/published_waste_catalog.dart';
import '../data/waste_item_repository.dart';
import '../models/lobby_data.dart';
import '../models/maze_material.dart';
import '../models/sorting_result.dart';
import '../theme/game_theme.dart';
import '../ui/outpost_style.dart';
import '../ui/game_controls.dart';
import '../ui/waste_artwork.dart';
import '../waste_catcher/gameplay/pause_views.dart';
import '../waste_catcher/gameplay/sorting_audio.dart';
import 'maze_board.dart';
import 'maze_layout.dart';
import 'maze_levels.dart';
import 'maze_result.dart';
import 'maze_result_screen.dart';
import 'maze_session.dart';
import 'maze_style.dart';

typedef SaveMazeResult = Future<MazeReward> Function(MazeResult result);

class MazeGameScreen extends StatefulWidget {
  const MazeGameScreen({
    required this.launch,
    required this.saveResult,
    this.catalog = defaultWasteItemRepository,
    this.loadCatalog,
    this.boardTheme,
    this.boardArtwork,
    super.key,
  });
  final PlayRecommendation launch;
  final SaveMazeResult saveResult;
  final WasteItemRepository catalog;
  final Future<PublishedWasteCatalog?> Function()? loadCatalog;
  final Color? boardTheme;
  final String? boardArtwork;

  @override
  State<MazeGameScreen> createState() => _MazeGameScreenState();
}

class _MazeGameScreenState extends State<MazeGameScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final _audio = SortingAudio(gardenAmbience: true);
  late final Ticker _ticker = createTicker(_tick);
  late PlayRecommendation _launch = widget.launch;
  MazeSession? _session;
  PublishedWasteCatalog? _publishedCatalog;
  CampaignConfiguration? _configuration;
  int _loadRequest = 0;
  bool _loadingCatalog = false;
  Duration? _previousTick;
  MazeDelivery? _lastDelivery;
  MazeReward? _reward;
  int? _countdownSound;
  bool _saving = false,
      _saveFailed = false,
      _confirming = false,
      _closing = false;
  bool _inForeground = true, _reviewing = false, _musicPlaying = false;
  String? _loadError;
  String? _pausePage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _inForeground = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    final loader = widget.loadCatalog;
    if (loader == null) {
      _configure(_launch);
    } else {
      _loadingCatalog = true;
      unawaited(_prepareCatalog(_launch, loader));
    }
    unawaited(_prepareAudio());
  }

  Future<void> _prepareCatalog(
    PlayRecommendation requested,
    Future<PublishedWasteCatalog?> Function() load,
  ) async {
    final request = ++_loadRequest;
    final configRequest = loadCampaignConfiguration(requested.level.selectionId, 'maze');
    final published = await load();
    final config = await configRequest;
    if (!mounted || request != _loadRequest) return;
    setState(() {
      _publishedCatalog = published;
      _configuration = config;
      _loadingCatalog = false;
      _configure(requested);
    });
  }

  Future<void> _prepareAudio() async {
    await _audio.prepare();
    if (!mounted) return;
    _audio.playing(_musicPlaying);
  }

  void _configure(PlayRecommendation requested) {
    _ticker.stop();
    _previousTick = null;
    _session?.removeListener(_observe);
    _session?.dispose();
    _session = null;
    _reward = null;
    _saving = false;
    _saveFailed = false;
    _pausePage = null;
    _lastDelivery = null;
    _countdownSound = null;
    _loadError = null;
    final approved = requested.mode.launchLevel(requested.level);
    final original = mazeLevelFor(requested.level.selectionId);
    if (approved == null ||
        original == null ||
        _configuration?.presentation.available == false) {
      _loadError = 'This trail is locked or unavailable.';
      return;
    }
    _launch = approved;
    final publishedPool = _publishedCatalog?.poolFor(
      original.definition.id,
      materials: original.materials,
    );
    final basePool = publishedPool ?? original.items(widget.catalog);
    final filtered = _configuration?.filterPool(basePool);
    final compatible = filtered == null ? null : _configuration;
    final level = compatible?.mazeSettings(original) ?? original;
    try {
      _session = MazeSession(
        level: level,
        layout: generateMaze(level),
        items: filtered ?? basePool,
        configurationVersion: compatible?.version,
        catalogVersion: publishedPool == null
            ? null
            : _publishedCatalog?.version,
      );
      _session!.addListener(_observe);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _session?.state == SessionState.ready && _inForeground) {
          _session!.start();
        }
      });
    } on FormatException catch (error) {
      _loadError = error.message;
    }
  }

  void _tick(Duration timestamp) {
    final previous = _previousTick;
    _previousTick = timestamp;
    if (previous != null) _session?.advance(timestamp - previous);
  }

  void _observe() {
    final session = _session!;
    if (session.ticking && !_ticker.isActive) {
      _previousTick = null;
      _ticker.start();
    } else if (!session.ticking && _ticker.isActive) {
      _ticker.stop();
      _previousTick = null;
    }
    final playing = session.state == SessionState.playing;
    if (_musicPlaying != playing) {
      _musicPlaying = playing;
      _audio.playing(playing);
      if (!playing && session.result == null) _audio.silence();
      if (playing && session.elapsed == Duration.zero) _audio.cue('start');
    }
    if (session.state == SessionState.countdown) {
      final number = (session.countdown.inMilliseconds / 1000).ceil();
      if (number != _countdownSound) {
        _countdownSound = number;
        _audio.cue('countdown');
      }
    }
    final last = session.latest;
    if (last != null && !identical(last, _lastDelivery)) {
      _lastDelivery = last;
      if (session.result == null && last.outcome != MazeOutcome.unfinished) {
        _audio.cue(
          last.outcome == MazeOutcome.correct
              ? (session.combo >= 3 &&
                        session.level.scoring.comboMultipliers.containsKey(
                          session.combo,
                        )
                    ? 'combo'
                    : 'correct')
              : 'incorrect',
          tactile: true,
        );
      }
    }
    if (session.result case final result?
        when !_saving && !_saveFailed && _reward == null) {
      _audio.cue(result.completed ? 'complete' : 'fail', tactile: true);
      unawaited(_persist(result));
    }
    // Only transitions rebuild this route. The board and HUD listen independently.
    if (_presentedState != session.state) {
      _presentedState = session.state;
      if (mounted) setState(() {});
    }
  }

  SessionState? _presentedState;

  Future<void> _persist(MazeResult result) async {
    if (_saving) return;
    _saving = true;
    _saveFailed = false;
    try {
      final reward = await widget.saveResult(result);
      if (mounted && identical(_session?.result, result)) {
        setState(() => _reward = reward);
      }
    } catch (_) {
      if (mounted && identical(_session?.result, result)) {
        setState(() => _saveFailed = true);
      }
    } finally {
      _saving = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _inForeground = state == AppLifecycleState.resumed;
    if (!_inForeground) {
      _session?.pause();
      _audio.silence();
    } else if (_session?.state == SessionState.ready) {
      _session!.start();
    }
  }

  void _pause() {
    _pausePage = null;
    _audio.cue('button');
    _session?.pause();
  }

  void _resume() {
    if (_inForeground) _session?.resume();
  }

  void _back() {
    if (_closing || _confirming || _reviewing) return;
    final session = _session;
    if (session?.result != null || session == null) {
      if (!_saving) _exit();
    } else if (session.state == SessionState.paused) {
      if (_pausePage != null) {
        setState(() => _pausePage = null);
      } else {
        _resume();
      }
    } else {
      _pause();
    }
  }

  void _exit() {
    if (_closing || _saving) return;
    _closing = true;
    _session?.abandon();
    Navigator.of(context).pop(_launch.level.selectionId);
  }

  void _restart(PlayRecommendation level) {
    if (_closing || _saving) return;
    _audio.cue('button');
    setState(() {
      _presentedState = null;
      if (widget.loadCatalog case final loader?) {
        _loadingCatalog = true;
        unawaited(_prepareCatalog(level, loader));
      } else {
        _configure(level);
      }
    });
  }

  Future<void> _confirm({required bool exit}) async {
    if (_confirming || _closing) return;
    _confirming = true;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(exit ? 'Return to the trail map?' : 'Restart this trail?'),
        content: const Text('Progress in this attempt will be lost.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: ValueKey(exit ? 'maze-confirm-exit' : 'maze-confirm-restart'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(exit ? 'Exit Trail' : 'Restart Level'),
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

  Future<void> _openReview(MazeResult result) async {
    if (_reviewing || _closing) return;
    final title = _session?.level.definition.title ?? _launch.level.title;
    _reviewing = true;
    _audio.cue('button');
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          settings: const RouteSettings(name: '/maze/review'),
          builder: (_) => MazeReviewScreen(result: result, levelTitle: title),
        ),
      );
    } finally {
      _reviewing = false;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _session?.removeListener(_observe);
    _session?.dispose();
    _audio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    final result = session?.result;
    return PopScope<String>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        backgroundColor: mazeDark,
        body: OutpostBackdrop(
          child: SafeArea(
            child: _loadingCatalog
                ? const Center(child: CircularProgressIndicator())
                : session == null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_loadError ?? 'Unable to load this trail.'),
                          TextButton(
                            onPressed: _exit,
                            child: const Text('Return to Campaign'),
                          ),
                        ],
                      ),
                    ),
                  )
                : result != null
                ? MazeResultScreen(
                    launch: _launch,
                    level: session.level,
                    result: result,
                    reward: _reward,
                    saving: _saving,
                    saveFailed: _saveFailed,
                    onRetrySave: () =>
                        setState(() => unawaited(_persist(result))),
                    onRetry: () => _restart(_launch),
                    onExit: _exit,
                    onNext: (next) => _restart(next),
                    onReview: () => _openReview(result),
                    reducedMotion: _audio.reducedMotion,
                  )
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      _MazePlayfield(
                        session: session,
                        theme: widget.boardTheme,
                        artwork: widget.boardArtwork,
                        levelNumber: _launch.level.number,
                        onPause: _pause,
                        onGrab: () => _audio.cue('grab', tactile: true),
                      ),
                      if (session.state == SessionState.paused)
                        _PauseLayer(
                          title: session.level.definition.title,
                          page: _pausePage,
                          audio: _audio,
                          onPage: (page) => setState(() => _pausePage = page),
                          onResume: _resume,
                          onRestart: () => _confirm(exit: false),
                          onExit: () => _confirm(exit: true),
                        ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _MazePlayfield extends StatelessWidget {
  const _MazePlayfield({
    required this.session,
    required this.levelNumber,
    required this.onPause,
    required this.onGrab,
    this.theme,
    this.artwork,
  });
  final MazeSession session;
  final int levelNumber;
  final VoidCallback onPause, onGrab;
  final Color? theme;
  final String? artwork;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Positioned.fill(
        child: MazeScenery(
          artwork ?? session.level.definition.stage?.art ?? mazePanorama,
          fallback: session.level.definition.stage?.art ?? mazePanorama,
        ),
      ),
      Positioned.fill(
        child: ColoredBox(
          color: artwork == null
              ? const Color(0xD9071D17)
              : const Color(0x99071D17),
        ),
      ),
      Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 4, 10, 7),
            child: Column(
              children: [
                _MazeHud(
                  session: session,
                  levelNumber: levelNumber,
                  onPause: onPause,
                ),
                const SizedBox(height: 7),
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      MazeBoard(session: session, onGrab: onGrab, theme: theme),
                      AnimatedBuilder(
                        animation: session,
                        builder: (context, _) =>
                            session.state != SessionState.countdown
                            ? const SizedBox.shrink()
                            : IgnorePointer(
                                child: Center(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 24,
                                      vertical: 13,
                                    ),
                                    decoration: gamePanel(
                                      radius: 17,
                                      edge: GameColors.gold,
                                    ),
                                    child: Text(
                                      '${(session.countdown.inMilliseconds / 1000).ceil()}',
                                      style: GameType.text(
                                        42,
                                        weight: 860,
                                        color: mazeCream,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 7),
                _FieldFeedback(session: session),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}

class _MazeHud extends StatelessWidget {
  const _MazeHud({
    required this.session,
    required this.levelNumber,
    required this.onPause,
  });
  final MazeSession session;
  final int levelNumber;
  final VoidCallback onPause;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(10, 4, 4, 8),
    decoration: gamePanel(radius: 14, edge: mazeEdge),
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
                    'LEVEL $levelNumber  /  ${session.level.definition.stage!.name.toUpperCase()}',
                    style: outpostLabel(11, color: mazeCream),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    session.level.definition.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GameType.text(18, weight: 800),
                  ),
                ],
              ),
            ),
            IconButton(
              key: const ValueKey('maze-pause'),
              tooltip: 'Pause Maze',
              onPressed: onPause,
              icon: const Icon(Icons.pause_rounded, color: mazeCream),
            ),
          ],
        ),
        AnimatedBuilder(
          animation: session,
          builder: (_, _) {
            final seconds = (session.timeLeft.inMilliseconds / 1000).ceil();
            return Row(
              children: [
                _HudStat(
                  'SCORE',
                  '${session.score}/${session.level.targetScore}',
                ),
                _HudStat(
                  'TIME',
                  '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}',
                ),
                _HudStat('LIVES', '${session.lives}'),
                _HudStat('ACCURACY', '${session.accuracy.round()}%'),
              ],
            );
          },
        ),
      ],
    ),
  );
}

class _HudStat extends StatelessWidget {
  const _HudStat(this.label, this.value);
  final String label, value;
  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(label, style: outpostLabel(10, color: GameColors.muted)),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: GameType.text(16, weight: 810, color: mazeCream),
          ),
        ),
      ],
    ),
  );
}

class _FieldFeedback extends StatelessWidget {
  const _FieldFeedback({required this.session});
  final MazeSession session;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: session,
    builder: (context, _) {
      final event = session.feedbackLeft > Duration.zero
          ? session.latest
          : null;
      final item = event?.item ?? session.item;
      final tint = event?.outcome == MazeOutcome.incorrect || session.blocked
          ? mazeCoral
          : GameColors.mint;
      final guidance = event != null
          ? (event.outcome == MazeOutcome.correct
                ? '${event.expected.label} · +${event.scoreChange} · ${_materialCue(event.expected)}'
                : '${event.selected!.label} selected · Use ${event.expected.label}')
          : session.blocked
          ? 'Hedge ahead. Follow the stone path.'
          : 'Hold and guide along the stone path.';
      return Container(
        height: MediaQuery.textScalerOf(context).scale(13) * 5 + 14,
        padding: const EdgeInsets.fromLTRB(9, 6, 9, 7),
        decoration: gamePanel(radius: 14, edge: mazeEdge),
        child: Row(
          children: [
            if (item != null)
              Image(
                image: wasteArtworkProvider(item.asset),
                width: 40,
                height: 40,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => const SizedBox(width: 40),
              ),
            if (item != null) const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item?.name ?? 'Get ready',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GameType.text(13, weight: 780),
                  ),
                  Text(
                    guidance,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GameType.text(12, color: tint, weight: 660),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '${session.correct}/${session.level.requiredCorrect}\ncorrect'
              '${session.combo > 1 ? "\n${session.combo}× combo" : ""}',
              textAlign: TextAlign.center,
              style: GameType.text(12, weight: 760, color: GameColors.mint),
            ),
          ],
        ),
      );
    },
  );
}

String _materialCue(MazeMaterial material) => switch (material) {
  MazeMaterial.paper => 'Clean, dry fibers',
  MazeMaterial.organic => 'Compostable food or plant matter',
  MazeMaterial.plastic => 'Accepted rigid container',
  MazeMaterial.glass => 'Accepted glass container',
  MazeMaterial.metal => 'Recoverable metal packaging',
};

class _PauseLayer extends StatelessWidget {
  const _PauseLayer({
    required this.title,
    required this.page,
    required this.audio,
    required this.onPage,
    required this.onResume,
    required this.onRestart,
    required this.onExit,
  });
  final String title;
  final String? page;
  final SortingAudio audio;
  final ValueChanged<String?> onPage;
  final VoidCallback onResume, onRestart, onExit;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xDF081B15),
    child: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(17),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 425),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: gamePanel(radius: 20, edge: mazeEdge),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('TRAIL PAUSED', style: outpostLabel(13, color: mazeCream)),
                const SizedBox(height: 6),
                Text(title, style: GameType.text(25, weight: 830)),
                const SizedBox(height: 12),
                if (page == 'settings')
                  PauseSettingsView(
                    audio: audio,
                    onSettingsChanged: () {},
                    onBack: () => onPage(null),
                  )
                else if (page == 'controls') ...[
                  const Text(
                    'Hold the current item and trace the limestone paths to a labeled bay. Hedges stop movement. Lift and grab again to continue from the same spot. Wrong deliveries cost one life.',
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => onPage(null),
                    child: const Text('Back to Pause'),
                  ),
                ] else ...[
                  GameAction(
                    'Resume',
                    key: const ValueKey('maze-resume'),
                    tint: GameColors.mint,
                    onPressed: onResume,
                    branded: true,
                  ),
                  TextButton(
                    onPressed: () => onPage('controls'),
                    child: const Text('Controls'),
                  ),
                  TextButton(
                    onPressed: () => onPage('settings'),
                    child: const Text('Sound & Motion Settings'),
                  ),
                  TextButton(
                    onPressed: onRestart,
                    child: const Text('Restart Level'),
                  ),
                  TextButton(
                    onPressed: onExit,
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

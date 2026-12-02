import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../data/campaign_configuration.dart';
import '../../data/mock_waste_catalog.dart';
import '../../data/published_waste_catalog.dart';
import '../../data/waste_item_repository.dart';
import '../../models/lobby_data.dart';
import '../../models/sorting_result.dart';
import '../../theme/game_theme.dart';
import '../../ui/waste_artwork.dart';
import 'answer_review_screen.dart';
import 'game_over_screen.dart';
import 'pause_views.dart';
import 'sorting_arena.dart';
import 'sorting_audio.dart';
import 'sorting_hud.dart';
import 'sorting_overlays.dart';
import 'sorting_session.dart';

class SortingGameScreen extends StatefulWidget {
  const SortingGameScreen({
    required this.launch,
    required this.saveResult,
    this.catalog = defaultWasteItemRepository,
    this.loadCatalog,
    this.arenaBackground,
    this.binSkin,
    this.binArtwork = const {},
    super.key,
  });

  final PlayRecommendation launch;
  final Future<SavedSortingRun> Function(SortingResult) saveResult;
  final WasteItemRepository catalog;
  final Future<PublishedWasteCatalog?> Function()? loadCatalog;
  final String? arenaBackground, binSkin;
  final Map<String, String> binArtwork;

  @override
  State<SortingGameScreen> createState() => _SortingGameScreenState();
}

class _SortingGameScreenState extends State<SortingGameScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final _audio = SortingAudio();
  late final Ticker _loop = createTicker(_tick);
  late PlayRecommendation _launch = widget.launch;
  SortingSession? _session;
  PublishedWasteCatalog? _publishedCatalog;
  CampaignConfiguration? _configuration;
  int _loadRequest = 0;
  bool _loadingCatalog = false;
  Duration? _lastTick;
  SessionState? _lastState;
  SortingEvent? _lastEvent;
  int _countdownCue = 0;
  bool _lowTimeCue = false;
  bool _lowLivesCue = false;
  bool _loadingFailed = false;
  bool _levelUnavailable = false;
  bool _saving = false;
  bool _saveFailed = false;
  bool _reviewOpen = false;
  SavedSortingRun? _saved;
  bool _inForeground = true;
  PauseView _pauseView = PauseView.menu;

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
  }

  Future<void> _prepareCatalog(
    PlayRecommendation requested,
    Future<PublishedWasteCatalog?> Function() load,
  ) async {
    final request = ++_loadRequest;
    final configRequest = loadCampaignConfiguration(requested.level.selectionId, 'catcher');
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

  void _configure(PlayRecommendation requested) {
    _loop.stop();
    _lastTick = null;
    _audio.silence();
    _session?.removeListener(_react);
    _session?.dispose();
    _session = null;
    _loadingFailed = false;
    _levelUnavailable = _configuration?.presentation.available == false;
    _lastState = null;
    _lastEvent = null;
    _countdownCue = 0;
    _lowTimeCue = false;
    _lowLivesCue = false;
    _saved = null;
    _saveFailed = false;
    _saving = false;
    _pauseView = PauseView.menu;
    final launch = requested.mode.launchLevel(requested.level);
    final level = launch?.level.definition;
    final original = level?.settings;
    if (launch == null || level == null || original == null || _levelUnavailable) {
      _loadingFailed = true;
      return;
    }
    _launch = launch;
    final publishedPool = _publishedCatalog?.poolFor(level.id);
    final basePool = publishedPool ?? widget.catalog.resolve(original.wasteItemIds);
    final filtered = _configuration?.filterPool(basePool);
    final compatible = filtered == null ? null : _configuration;
    final settings = compatible?.catcherSettings(original) ?? original;
    final pool = filtered ?? basePool;
    try {
      final session = SortingSession(
        level: compatible?.presentation.apply(level) ?? level,
        settings: settings,
        pool: pool,
        configurationVersion: compatible?.version,
        catalogVersion: publishedPool == null
            ? null
            : _publishedCatalog?.version,
      );
      _session = session..addListener(_react);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _session == session) {
          unawaited(_prepare(session, pool.map((item) => item.asset)));
        }
      });
    } on ArgumentError {
      _loadingFailed = true;
    }
  }

  Future<void> _prepare(
    SortingSession session,
    Iterable<String> sprites,
  ) async {
    var imageError = false;
    try {
      await Future.wait([
        _audio.prepare(),
        for (final asset in [
          arenaArt,
          shiftEndedBannerArt,
          ...fixedBinArt,
          ...sprites.where((asset) => !isRemoteWasteArtwork(asset)),
        ])
          precacheImage(
            AssetImage(asset),
            context,
            onError: (_, _) => imageError = true,
          ),
      ]);
    } catch (_) {
      imageError = true;
    }
    if (!mounted || _session != session) return;
    if (imageError) {
      setState(() => _loadingFailed = true);
      return;
    }
    session.prepare();
    if (_inForeground) session.begin();
  }

  void _react() {
    final session = _session!;
    final state = session.state;
    if (_lastState != state) {
      _lastState = state;
      _lastTick = null;
      if (session.canTick && !_loop.isActive) _loop.start();
      if (!session.canTick && _loop.isActive) _loop.stop();
      if (state == SessionState.playing) {
        if (session.elapsed == Duration.zero) _audio.cue('start');
        _audio.playing(true);
      } else if (!session.canTick) {
        _audio.silence();
      }
      if (session.result case final result?) {
        if (result.state != SessionState.abandoned) {
          _audio.cue(result.completed ? 'complete' : 'fail', tactile: true);
          unawaited(_persist(result));
        }
      }
      if (mounted) setState(() {});
    }
    if (state == SessionState.countdown) {
      final count = (session.countdown.inMicroseconds / 1000000).ceil();
      if (count != _countdownCue) {
        _countdownCue = count;
        _audio.cue('countdown');
      }
    }
    if (state != SessionState.playing) return;

    if (session.latest case final event? when event != _lastEvent) {
      _lastEvent = event;
      final lowLives = session.remainingLives == 1 && !_lowLivesCue;
      if (lowLives) _lowLivesCue = true;
      _audio.cue(
        lowLives
            ? 'low'
            : session.hasCombo &&
                  session.settings.scoring.comboMultipliers.containsKey(
                    session.combo,
                  )
            ? 'combo'
            : event.outcome.name,
        tactile: true,
      );
    }
    if (session.timeLeft <= const Duration(seconds: 10) && !_lowTimeCue) {
      _lowTimeCue = true;
      _audio.cue('low');
    }
  }

  Future<void> _persist(SortingResult result) async {
    if (_saving || _saved != null) return;
    _saving = true;
    _saveFailed = false;
    try {
      final saved = await widget.saveResult(result);
      if (mounted && _session?.result == result) setState(() => _saved = saved);
    } catch (_) {
      if (mounted && _session?.result == result) {
        setState(() => _saveFailed = true);
      }
    } finally {
      _saving = false;
    }
  }

  void _tick(Duration now) {
    final previous = _lastTick;
    _lastTick = now;
    if (previous != null) _session?.advance(now - previous);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _inForeground = state == AppLifecycleState.resumed;
    if (!_inForeground) {
      _pauseView = PauseView.menu;
      _session?.pause();
      _audio.silence();
    } else if (_session case final session?
        when session.state == SessionState.ready) {
      session.begin();
    }
  }

  void _exit() {
    if (_saving) return;
    _session?.abandon();
    final selected = _session?.result?.completed == true
        ? (_saved?.nextLevel?.level.selectionId ?? _launch.level.selectionId)
        : _launch.level.selectionId;
    Navigator.of(context).pop(selected);
  }

  void _pauseSession() {
    if (_session?.canTick != true) return;
    _audio.cue('button');
    _pauseView = PauseView.menu;
    _session?.pause();
  }

  void _resumeSession() {
    if (_session?.state != SessionState.paused) return;
    _audio.cue('button');
    _pauseView = PauseView.menu;
    _session?.resume(countdown: const Duration(seconds: 3));
  }

  void _back() {
    final session = _session;
    switch (session?.state) {
      case SessionState.playing:
      case SessionState.countdown:
        _pauseSession();
      case SessionState.paused:
        if (_pauseView != PauseView.menu) {
          _audio.cue('button');
          setState(() => _pauseView = PauseView.menu);
        } else {
          _resumeSession();
        }
      default:
        _exit();
    }
  }

  Future<void> _openReview(SortingResult result) async {
    if (_reviewOpen || _session?.result != result) return;
    _reviewOpen = true;
    final launch = _launch;
    final saved = _saved;
    final reduceMotion =
        _audio.reducedMotion || MediaQuery.disableAnimationsOf(context);
    ReviewAction? action;
    try {
      action = await Navigator.of(context).push<ReviewAction>(
        PageRouteBuilder(
          settings: const RouteSettings(name: '/waste-catcher/review'),
          transitionDuration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 210),
          reverseTransitionDuration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 160),
          pageBuilder: (_, _, _) => AnswerReviewScreen(
            launch: launch,
            result: result,
            saved: saved,
            audio: _audio,
            catalog: widget.catalog,
          ),
          transitionsBuilder: (_, animation, _, child) =>
              FadeTransition(opacity: animation, child: child),
        ),
      );
    } finally {
      _reviewOpen = false;
    }
    if (!mounted) return;
    switch (action) {
      case ReviewAction.retry:
        _restart(launch);
      case ReviewAction.nextLevel:
        if (result.completed && saved?.nextLevel != null) {
          _restart(saved!.nextLevel!);
        }
      case ReviewAction.campaign:
        _exit();
      case ReviewAction.back:
      case null:
        return;
    }
  }

  void _restart(PlayRecommendation launch) {
    _audio.cue('button');
    if (widget.loadCatalog case final loader?) {
      setState(() => _loadingCatalog = true);
      unawaited(_prepareCatalog(launch, loader));
    } else {
      setState(() => _configure(launch));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _loop.dispose();
    _session?.removeListener(_react);
    _session?.dispose();
    _audio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    return PopScope<String>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF183C43), GameColors.deep, Color(0xFF0B252C)],
            ),
          ),
          child: SafeArea(
            child: _loadingCatalog
                ? const Center(child: CircularProgressIndicator())
                : session == null || _loadingFailed
                ? Center(
                    child: TextButton(
                      onPressed: _exit,
                      child: Text(
                        _levelUnavailable
                            ? 'This shift is currently unavailable. Return to Level Selection'
                            : 'Unable to start this shift. Return to Level Selection',
                      ),
                    ),
                  )
                : LayoutBuilder(
                    builder: (context, space) {
                      final width = math.min(space.maxWidth, 570.0);
                      return Center(
                        child: SizedBox(
                          width: width,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(9, 5, 9, 6),
                                child: Column(
                                  children: [
                                    SortingHud(
                                      session: session,
                                      number: _launch.level.number,
                                      onPause: _pauseSession,
                                    ),
                                    const SizedBox(height: 6),
                                    Expanded(
                                      child: Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          SortingArena(
                                            background: widget.arenaBackground,
                                            binSkin: widget.binSkin,
                                            binArtwork: widget.binArtwork,
                                            key: ObjectKey(session),
                                            board: session.board,
                                            repaint: session,
                                            enabled:
                                                session.state ==
                                                SessionState.playing,
                                            reducedMotion: _audio.reducedMotion,
                                            onGrab: (point, x, y) {
                                              final grabbed = session.grab(
                                                point,
                                                x,
                                                y,
                                              );
                                              if (grabbed) {
                                                _audio.cue(
                                                  'grab',
                                                  tactile: true,
                                                );
                                              }
                                              return grabbed;
                                            },
                                            onDrag: session.drag,
                                            onRelease: session.release,
                                            onCancel: session.cancel,
                                            latest: () => session.latest,
                                            elapsed: () => session.elapsed,
                                          ),
                                          if (session.state ==
                                                  SessionState.initializing ||
                                              session.state ==
                                                  SessionState.ready ||
                                              session.state ==
                                                  SessionState.countdown)
                                            ShiftCountdown(session),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    SortingTelemetry(session),
                                  ],
                                ),
                              ),
                              if (session.state == SessionState.paused)
                                ShiftPause(
                                  launch: _launch,
                                  session: session,
                                  audio: _audio,
                                  view: _pauseView,
                                  onViewChanged: (next) =>
                                      setState(() => _pauseView = next),
                                  onResume: _resumeSession,
                                  onRestart: () => _restart(_launch),
                                  onExit: () {
                                    _audio.cue('button');
                                    _exit();
                                  },
                                  onSettingsChanged: () => setState(() {}),
                                ),
                              if (session.result case final result?
                                  when result.state != SessionState.abandoned)
                                ShiftResultPanel(
                                  launch: _launch,
                                  result: result,
                                  saved: _saved,
                                  saveFailed: _saveFailed,
                                  retrySave: () {
                                    setState(() => _saveFailed = false);
                                    unawaited(_persist(result));
                                  },
                                  audio: _audio,
                                  onRestart: () => _restart(_launch),
                                  onExit: _exit,
                                  onNext: _restart,
                                  onReview: () =>
                                      unawaited(_openReview(result)),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ),
    );
  }
}

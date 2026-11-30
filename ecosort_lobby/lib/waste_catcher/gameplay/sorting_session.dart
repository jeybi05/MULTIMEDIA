import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../../models/level_definition.dart';
import '../../models/sorting_result.dart';
import '../../models/waste_item.dart';
import 'sorting_board.dart';

final class SortingSession extends ChangeNotifier {
  SortingSession({
    required this.level,
    required this.settings,
    required List<WasteItemDefinition> pool,
    math.Random? random,
    DateTime Function()? now,
    this.countdownLength = const Duration(seconds: 3),
    this.catalogVersion,
    this.configurationVersion,
  }) : _pool = List.unmodifiable(pool),
       _random = random ?? math.Random(),
       _now = now ?? DateTime.now,
       _limit = Duration(seconds: settings.timeLimitSeconds ?? 60),
       remainingLives = settings.startingLives ?? 5 {
    if (_pool.isEmpty) throw ArgumentError.value(pool, 'pool');
    if ((settings.spawn?.maxActive ?? 1) < 1 ||
        (settings.spawn?.interval ?? const Duration(seconds: 2)) <= Duration.zero ||
        (settings.fallingSpeed ?? .17) <= 0 ||
        _limit <= Duration.zero ||
        remainingLives <= 0) {
      throw ArgumentError('Session requires positive timing, speed, lives and capacity.');
    }
  }

  final LevelDefinition level;
  final LevelSettings settings;
  final Duration countdownLength;
  final int? catalogVersion, configurationVersion;
  final Duration _limit;
  final List<WasteItemDefinition> _pool;
  final math.Random _random;
  final DateTime Function() _now;
  final board = SortingBoard();
  final _deck = <WasteItemDefinition>[];
  final _events = <SortingEvent>[];
  static const _lanes = [.17, .34, .50, .66, .83];

  SessionState state = SessionState.initializing;
  SessionState? _beforePause;
  bool _resuming = false;
  DateTime? _started;
  Duration countdown = Duration.zero;
  Duration elapsed = Duration.zero;
  Duration _nextSpawn = Duration.zero;
  int score = 0;
  int correct = 0;
  int incorrect = 0;
  int missed = 0;
  int combo = 0;
  int bestCombo = 0;
  int remainingLives;
  SortingResult? result;

  Duration get timeLeft => _limit - elapsed;
  bool get canTick => state == SessionState.playing || state == SessionState.countdown;
  bool get isResuming => _resuming && state == SessionState.countdown;
  bool get hasCombo => settings.scoring.comboMultipliers.isNotEmpty;
  int get processed => correct + incorrect + missed;
  double get accuracy => sortingAccuracy(correct, processed);
  SortingEvent? get latest => _events.lastOrNull;
  Duration? invalidReleaseAt;
  bool get _goalsMet =>
      processed >= settings.minimumProcessed &&
      score >= (settings.targetScore ?? 0) &&
      accuracy >= (settings.requiredAccuracyPercent ?? 0) &&
      remainingLives > 0;

  void prepare() {
    if (state != SessionState.initializing) return;
    state = SessionState.ready;
    notifyListeners();
  }

  void begin() {
    if (state != SessionState.ready) return;
    countdown = countdownLength;
    if (countdown <= Duration.zero) {
      _startPlaying();
    } else {
      state = SessionState.countdown;
    }
    notifyListeners();
  }

  void _startPlaying() {
    state = SessionState.playing;
    _started ??= _now();
    if (!_resuming) {
      _spawn();
    }
    _resuming = false;
  }

  void advance(Duration delta) {
    if (!canTick || delta <= Duration.zero) return;
    if (state == SessionState.countdown) {
      if (delta < countdown) {
        countdown -= delta;
        notifyListeners();
        return;
      }
      delta -= countdown;
      countdown = Duration.zero;
      _startPlaying();
    }
    final step = delta > timeLeft ? timeLeft : delta;
    elapsed += step;
    for (final resolution in board.advance(step)) {
      if (state != SessionState.playing) break;
      _record(resolution);
    }
    if (state == SessionState.playing) {
      if (timeLeft == Duration.zero) {
        _finish(_goalsMet ? SessionState.completed : SessionState.failed);
      } else if (elapsed >= _nextSpawn) {
        _spawn();
      }
    }
    notifyListeners();
  }

  void _spawn() {
    final spawn = settings.spawn ?? const SpawnRules(Duration(seconds: 2), 1);
    if (board.items.length >= spawn.maxActive) return;
    final lanes = [
      for (final lane in _lanes)
        if (!board.items.any((item) =>
          (item.position.dx - lane).abs() < .17 &&
          (item.position.dy - SortingGeometry.spawnY).abs() < .18))
          lane,
    ];
    if (lanes.isEmpty) return;
    if (_deck.isEmpty) _deck.addAll(_pool.toList()..shuffle(_random));
    board.spawn(
      _deck.removeLast(),
      lanes[_random.nextInt(lanes.length)],
      settings.fallingSpeed ?? .17,
      elapsed,
      spin: _random.nextBool() ? .8 : -.8,
    );
    _nextSpawn = elapsed + spawn.interval;
  }

  bool grab(Offset point, double radiusX, double radiusY) {
    if (state != SessionState.playing ||
        !board.grab(point, hitRadiusX: radiusX, hitRadiusY: radiusY)) {
      return false;
    }
    notifyListeners();
    return true;
  }

  void drag(Offset point) {
    if (state != SessionState.playing || board.held == null) return;
    board.drag(point);
    notifyListeners();
  }

  void release() {
    if (state != SessionState.playing || board.held == null) return;
    final resolution = board.release();
    if (resolution == null) {
      invalidReleaseAt = elapsed;
    } else {
      _record(resolution);
    }
    notifyListeners();
  }

  void cancel() {
    if (board.held == null) return;
    board.cancel();
    notifyListeners();
  }

  void pause() {
    if (!canTick) return;
    _beforePause = state;
    state = SessionState.paused;
    board.cancel();
    notifyListeners();
  }

  void resume({Duration countdown = Duration.zero}) {
    if (state != SessionState.paused) return;
    if (_beforePause == SessionState.countdown) {
      state = SessionState.countdown;
    } else if (countdown > Duration.zero) {
      _resuming = true;
      this.countdown = countdown;
      state = SessionState.countdown;
    } else {
      state = _beforePause!;
    }
    _beforePause = null;
    notifyListeners();
  }

  void abandon() {
    if (result != null) return;
    _finish(SessionState.abandoned);
    notifyListeners();
  }

  void _record(WasteResolution resolution) {
    final rules = settings.scoring;
    final oldScore = score;
    switch (resolution.outcome) {
      case SortOutcome.correct:
        correct++;
        if (hasCombo) {
          combo++;
          bestCombo = math.max(combo, bestCombo);
        }
        var threshold = 0;
        var multiplier = 1.0;
        for (final entry in rules.comboMultipliers.entries) {
          if (combo >= entry.key && entry.key > threshold) {
            threshold = entry.key;
            multiplier = entry.value;
          }
        }
        score += (rules.correct * multiplier).round();
      case SortOutcome.incorrect:
        incorrect++;
        combo = 0;
        score = math.max(0, score - rules.incorrectPenalty);
        remainingLives = math.max(0, remainingLives - rules.incorrectLifeCost);
      case SortOutcome.missed:
        missed++;
        combo = 0;
        score = math.max(0, score - rules.missedPenalty);
        remainingLives = math.max(0, remainingLives - rules.missedLifeCost);
    }
    final item = resolution.item.definition;
    _events.add(SortingEvent(
      runtimeId: resolution.item.runtimeId,
      itemId: item.id,
      itemName: item.name,
      correctBin: item.category,
      selectedBin: resolution.bin,
      outcome: resolution.outcome,
      scoreChange: score - oldScore,
      explanation: item.explanation,
      elapsed: elapsed,
      artworkAsset: item.asset,
    ));
    if (remainingLives == 0) {
      _finish(SessionState.failed);
    } else if (settings.endWhenObjectivesMet && _goalsMet) {
      _finish(SessionState.completed);
    }
  }

  void _finish(SessionState terminal) {
    if (result != null) return;
    state = terminal;
    final completed = terminal == SessionState.completed;
    var stars = completed ? 1 : 0;
    if (completed) {
      score += (settings.scoring.accuracyBonus * accuracy / 100).round();
      final thresholds = settings.starThresholds ?? const <StarThreshold>[];
      for (var i = 0; i < thresholds.length && i < 3; i++) {
        final threshold = thresholds[i];
        if (score >= threshold.score && accuracy >= threshold.accuracy &&
            remainingLives >= threshold.lives) {
          stars = i + 1;
        }
      }
      stars = stars.clamp(0, level.maxStars);
    }
    FailureReason? failureReason;
    if (terminal == SessionState.failed) {
      if (remainingLives == 0) {
        failureReason = FailureReason.noLivesRemaining;
      } else if (score < (settings.targetScore ?? 0)) {
        failureReason = FailureReason.targetScoreNotReached;
      } else if (accuracy < (settings.requiredAccuracyPercent ?? 0)) {
        failureReason = FailureReason.accuracyNotMet;
      } else if (processed < settings.minimumProcessed) {
        failureReason = FailureReason.insufficientProcessed;
      } else {
        failureReason = FailureReason.timeExpired;
      }
    }
    // Unresolved objects are discarded at the horn or when a run ends.
    board.clear();
    final ended = _now();
    final started = _started ?? ended;
    result = SortingResult(
      sessionId: newCampaignSessionId(),
      catalogVersion: catalogVersion,
      configurationVersion: configurationVersion,
      stageId: level.stage?.id ?? 'depot',
      levelId: level.id,
      startedAt: started,
      endedAt: ended,
      duration: elapsed,
      score: score,
      correct: correct,
      incorrect: incorrect,
      missed: missed,
      lives: remainingLives,
      bestCombo: bestCombo,
      state: terminal,
      stars: stars,
      xp: completed ? (settings.xpReward ?? 0) : 0,
      events: _events,
      failureReason: failureReason,
    );
  }
}

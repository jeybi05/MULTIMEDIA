import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../models/maze_material.dart';
import '../models/sorting_result.dart';
import '../models/waste_item.dart';
import 'maze_layout.dart';
import 'maze_levels.dart';
import 'maze_result.dart';

class MazeSession extends ChangeNotifier {
  MazeSession({
    required this.level,
    required this.layout,
    required List<WasteItemDefinition> items,
    this.countdownLength = const Duration(seconds: 3),
    this.feedbackLength = const Duration(milliseconds: 900),
    this.practice = false,
    this.catalogVersion,
    this.configurationVersion,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now,
       _random = math.Random(level.seed),
       _items = List.unmodifiable(
         items.where((item) => level.materials.contains(item.mazeMaterial)),
       ),
       _position = cellCenter(layout.start),
       _lives = level.lives {
    if (level.seconds <= 0 ||
        level.lives <= 0 ||
        level.requiredCorrect <= 0 ||
        level.accuracy < 0 ||
        level.accuracy > 100 ||
        level.materials
            .toSet()
            .difference(layout.destinations.keys.toSet())
            .isNotEmpty ||
        level.materials.any(
          (material) => !_items.any((item) => item.mazeMaterial == material),
        )) {
      throw const FormatException(
        'Maze session rules require a reachable bay and item for every material.',
      );
    }
  }

  final MazeLevel level;
  final MazeLayout layout;
  final Duration countdownLength, feedbackLength;
  final bool practice;
  final int? catalogVersion, configurationVersion;
  final DateTime Function() _now;
  final math.Random _random;
  final List<WasteItemDefinition> _items;
  final _deliveryLog = <MazeDelivery>[];
  final _materialDeck = <MazeMaterial>[];
  final _decks = <MazeMaterial, List<WasteItemDefinition>>{};
  final _previous = <MazeMaterial, WasteItemDefinition>{};
  SessionState _state = SessionState.ready;
  SessionState _beforePause = SessionState.playing;
  WasteItemDefinition? _item;
  MazeResult? _result;
  DateTime? _startedAt;
  Duration _countdown = Duration.zero;
  Duration _elapsed = Duration.zero;
  Duration _feedbackLeft = Duration.zero;
  Offset _position;
  Offset? _grabOffset;
  int? _pointer;
  int _score = 0,
      _lives,
      _correct = 0,
      _incorrect = 0,
      _combo = 0,
      _bestCombo = 0;
  int _wallContacts = 0;
  bool _blocked = false;
  bool _everGrabbed = false;

  SessionState get state => _state;
  MazeResult? get result => _result;
  WasteItemDefinition? get item => _item;
  Offset get position => _position;
  bool get holding => _pointer != null;
  bool get blocked => _blocked;
  bool get everGrabbed => _everGrabbed;
  int get wallContacts => _wallContacts;
  int get score => _score;
  int get lives => _lives;
  int get correct => _correct;
  int get incorrect => _incorrect;
  int get combo => _combo;
  double get accuracy => sortingAccuracy(_correct, _correct + _incorrect);
  Duration get elapsed => _elapsed;
  Duration get timeLeft => Duration(seconds: level.seconds) - _elapsed;
  Duration get countdown => _countdown;
  Duration get feedbackLeft => _feedbackLeft;
  MazeDelivery? get latest => _deliveryLog.lastOrNull;
  bool get ticking =>
      _state == SessionState.countdown || _state == SessionState.playing;

  void start() {
    if (_state != SessionState.ready) return;
    _startedAt = _now();
    _countdown = countdownLength;
    _state = _countdown == Duration.zero
        ? SessionState.playing
        : SessionState.countdown;
    if (_state == SessionState.playing) _spawn();
    notifyListeners();
  }

  void advance(Duration delta) {
    if (!ticking || delta <= Duration.zero) return;
    if (_state == SessionState.countdown) {
      if (delta < _countdown) {
        _countdown -= delta;
        notifyListeners();
        return;
      }
      delta -= _countdown;
      _countdown = Duration.zero;
      _state = SessionState.playing;
      if (_item == null && _feedbackLeft == Duration.zero) _spawn();
    }
    if (_feedbackLeft > Duration.zero) {
      _feedbackLeft = delta >= _feedbackLeft
          ? Duration.zero
          : _feedbackLeft - delta;
      if (_feedbackLeft == Duration.zero && delta < timeLeft) _spawn();
    }
    _elapsed += delta > timeLeft ? timeLeft : delta;
    if (timeLeft == Duration.zero) {
      if (_item case final unfinished?) {
        _deliveryLog.add(
          MazeDelivery(
            item: unfinished,
            selected: null,
            outcome: MazeOutcome.unfinished,
            scoreChange: 0,
            elapsed: _elapsed,
          ),
        );
      }
      _finish(SessionState.failed, FailureReason.timeExpired);
    }
    notifyListeners();
  }

  bool grab(int pointer, Offset coordinate) {
    if (_state != SessionState.playing ||
        _item == null ||
        holding ||
        !coordinate.isFinite ||
        (coordinate - _position).distance > .48) {
      return false;
    }
    _pointer = pointer;
    _grabOffset = coordinate - _position;
    _everGrabbed = true;
    notifyListeners();
    return true;
  }

  void move(int pointer, Offset coordinate) {
    if (_state != SessionState.playing ||
        _pointer != pointer ||
        _item == null ||
        !coordinate.isFinite) {
      return;
    }
    final target = coordinate - _grabOffset!;
    final delta = target - _position;
    final travel = delta.distance;
    if (travel < .001 || !travel.isFinite) return;
    final steps = (math.min(travel, layout.columns + layout.rows) / .09).ceil();
    final step = delta / (travel / .09).ceilToDouble();
    var touched = false;
    for (var index = 0; index < steps; index++) {
      final direct = _position + step;
      if (layout.canSweep(_position, direct)) {
        _position = direct;
      } else {
        touched = true;
        final prior = _position;
        final x = prior + Offset(step.dx, 0);
        if (step.dx != 0 && layout.canSweep(_position, x)) _position = x;
        final y = _position + Offset(0, step.dy);
        if (step.dy != 0 && layout.canSweep(_position, y)) _position = y;
        if (_position == prior) break;
      }
      if (layout.destinationAt(_position) case final destination?) {
        _deliver(destination);
        notifyListeners();
        return;
      }
    }
    if (touched && !_blocked) _wallContacts++;
    _blocked = touched;
    notifyListeners();
  }

  void release(int pointer) {
    if (_pointer != pointer) return;
    _release();
    notifyListeners();
  }

  void _release() {
    _pointer = null;
    _grabOffset = null;
    _blocked = false;
  }

  void pause() {
    if (!ticking) return;
    _beforePause = _state;
    _state = SessionState.paused;
    _release();
    notifyListeners();
  }

  void resume() {
    if (_state != SessionState.paused) return;
    _state = _beforePause;
    notifyListeners();
  }

  void abandon() {
    if (_result != null || _state == SessionState.abandoned) return;
    _state = SessionState.abandoned;
    _release();
    _item = null;
    notifyListeners();
  }

  void _spawn() {
    if (_materialDeck.isEmpty) {
      _materialDeck.addAll(level.materials.toList()..shuffle(_random));
    }
    final material = _materialDeck.removeLast();
    final deck = _decks.putIfAbsent(material, () => []);
    if (deck.isEmpty) {
      deck.addAll(
        _items.where((item) => item.mazeMaterial == material).toList()
          ..shuffle(_random),
      );
      if (deck.length > 1 && deck.last == _previous[material]) {
        deck.add(deck.removeAt(0));
      }
    }
    _item = deck.removeLast();
    _previous[material] = _item!;
    _position = cellCenter(layout.start);
  }

  void _deliver(MazeMaterial destination) {
    final delivered = _item!;
    final previous = _score;
    _release();
    _item = null;
    final correct = delivered.mazeMaterial == destination;
    if (correct) {
      _correct++;
      _combo++;
      _bestCombo = math.max(_combo, _bestCombo);
      final threshold = level.scoring.comboMultipliers.keys
          .where((key) => _combo >= key)
          .fold(0, math.max);
      _score +=
          (level.scoring.correct *
                  (level.scoring.comboMultipliers[threshold] ?? 1))
              .round();
    } else {
      _incorrect++;
      _combo = 0;
      _score = math.max(0, _score - level.scoring.incorrectPenalty);
      _lives = math.max(0, _lives - level.scoring.incorrectLifeCost);
    }
    _deliveryLog.add(
      MazeDelivery(
        item: delivered,
        selected: destination,
        outcome: correct ? MazeOutcome.correct : MazeOutcome.incorrect,
        scoreChange: _score - previous,
        elapsed: _elapsed,
      ),
    );
    _feedbackLeft = feedbackLength;
    if (_lives == 0) {
      _finish(SessionState.failed, FailureReason.noLivesRemaining);
    } else if (_correct >= level.requiredCorrect &&
        _score >= level.targetScore &&
        accuracy >= level.accuracy) {
      _finish(SessionState.completed);
    } else if (_feedbackLeft == Duration.zero) {
      _spawn();
    }
  }

  void _finish(SessionState terminal, [FailureReason? reason]) {
    if (_result != null || _state == SessionState.abandoned) return;
    final finished = _now();
    final started = _startedAt ?? finished;
    final cleared = terminal == SessionState.completed;
    var stars = 0;
    if (cleared && !practice) {
      stars = 1;
      for (final (index, threshold) in level.starThresholds.indexed) {
        if (_score >= threshold.score &&
            accuracy >= threshold.accuracy &&
            _lives >= threshold.lives) {
          stars = index + 1;
        }
      }
    }
    _state = terminal;
    _release();
    _item = null;
    _result = MazeResult(
      sessionId: newCampaignSessionId(),
      catalogVersion: catalogVersion,
      configurationVersion: configurationVersion,
      levelId: level.definition.id,
      stageId: level.definition.stage?.id ?? 'maze-practice',
      startedAt: started,
      endedAt: finished,
      duration: _elapsed,
      score: _score,
      lives: _lives,
      bestCombo: _bestCombo,
      stars: stars,
      xp: cleared && !practice ? level.rewardXp : 0,
      state: terminal,
      deliveries: _deliveryLog,
      failureReason: reason,
    );
  }
}

import 'dart:ui' show Offset;

import 'package:flutter/foundation.dart';

import '../../models/sorting_result.dart';
import '../../models/waste_item.dart';
import '../gameplay/sorting_board.dart';
import 'tutorial_content.dart';

/// Lightweight drag-and-drop practice controller for the tutorial.
/// Uses SortingBoard for all interaction logic — no rack, no horizontal bins.
final class PracticeController extends ChangeNotifier {
  PracticeController(TutorialStage stage) {
    enter(stage);
  }

  final board = SortingBoard();
  static const _lanes = [.25, .50, .75];

  late TutorialStage _stage;
  late List<TutorialWasteItem> _sequence;
  int _index = 0;
  int _correct = 0;
  int _incorrect = 0;
  int _missed = 0;
  bool _passed = false;
  bool _running = false;
  WasteResolution? _result;

  // Expose a stable WasteItemDefinition for the current item.
  WasteItemDefinition get _itemDef => WasteItemDefinition(
    _sequence[_index].id,
    _sequence[_index].name,
    _sequence[_index].category,
    _sequence[_index].explanation,
    assetOverride: _sequence[_index].asset,
  );

  TutorialWasteItem get item => _sequence[_index];
  int get correctCount => _correct;
  int get incorrectCount => _incorrect;
  int get missedCount => _missed;
  int get sequenceLength => _sequence.length;
  int get itemNumber => _index + 1;
  bool get running => _running;
  bool get passed => _passed;
  WasteResolution? get result => _result;
  bool get _isOverview =>
      _stage == TutorialStage.welcome || _stage == TutorialStage.hud;

  void enter(TutorialStage stage) {
    _stage = stage;
    _sequence = switch (stage) {
      TutorialStage.welcome || TutorialStage.hud => tutorialItems,
      TutorialStage.incorrect => const [usedBattery],
      TutorialStage.missed => const [usedTissue],
      TutorialStage.practice => tutorialItems,
      _ => const [bananaPeel],
    };
    _index = 0;
    _correct = 0;
    _incorrect = 0;
    _missed = 0;
    _passed = false;
    _running = false;
    _result = null;
    board.clear();
    _spawnCurrent();
    notifyListeners();
  }

  void _spawnCurrent() {
    if (_index >= _sequence.length) return;
    final lane = _lanes[_index % _lanes.length];
    final speed = _stage == TutorialStage.missed ? .18 : tutorialFallSpeed;
    board.spawn(_itemDef, lane, speed, Duration.zero);
    _running = true;
  }

  void advance(Duration delta) {
    if (!_running) return;
    final missed = board.advance(delta);
    if (missed.isNotEmpty) {
      if (_isOverview) {
        _index = (_index + 1) % _sequence.length;
        board.clear();
        _spawnCurrent();
        notifyListeners();
        return;
      }
      _running = false;
      _result = missed.first;
      _missed++;
      _passed = _passed || _stage == TutorialStage.missed;
      notifyListeners();
      return;
    }
    notifyListeners();
  }

  bool grab(Offset point, double rx, double ry) {
    if (!_running) return false;
    final grabbed = board.grab(point, hitRadiusX: rx, hitRadiusY: ry);
    if (grabbed) notifyListeners();
    return grabbed;
  }

  void drag(Offset point) {
    if (!_running) return;
    board.drag(point);
    notifyListeners();
  }

  void release() {
    if (!_running) return;
    final res = board.release();
    if (res == null) {
      // Invalid release — item resumes falling
      notifyListeners();
      return;
    }
    _result = res;
    _running = false;
    switch (res.outcome) {
      case SortOutcome.correct:
        _correct++;
        _passed = _passed || switch (_stage) {
          TutorialStage.controls ||
          TutorialStage.correct ||
          TutorialStage.incorrect ||
          TutorialStage.missed => true,
          TutorialStage.practice => itemNumber == sequenceLength,
          _ => false,
        };
      case SortOutcome.incorrect:
        _incorrect++;
        _passed = _passed || _stage == TutorialStage.incorrect;
      case SortOutcome.missed:
        _missed++;
        _passed = _passed || _stage == TutorialStage.missed;
    }
    notifyListeners();
  }

  void cancel() {
    board.cancel();
    notifyListeners();
  }

  void retry() {
    if (_result == null) return;
    if (_stage == TutorialStage.practice && _result?.outcome == SortOutcome.correct) return;
    _result = null;
    board.clear();
    _spawnCurrent();
    notifyListeners();
  }

  void nextItem() {
    if (_stage != TutorialStage.practice) return;
    if (_result?.outcome != SortOutcome.correct) return;
    if (_index + 1 >= _sequence.length) return;
    _index++;
    _result = null;
    board.clear();
    _spawnCurrent();
    notifyListeners();
  }

  @override
  void dispose() {
    board.clear();
    super.dispose();
  }
}

// Tutorial falling speed — slower than the real game for easier interaction.
const tutorialFallSpeed = 0.11;

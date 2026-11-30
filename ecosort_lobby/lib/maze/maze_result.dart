import '../models/maze_material.dart';
import '../models/sorting_result.dart';
import '../models/waste_item.dart';

enum MazeOutcome { correct, incorrect, unfinished }

class MazeDelivery {
  const MazeDelivery({
    required this.item,
    required this.selected,
    required this.outcome,
    required this.scoreChange,
    required this.elapsed,
  });
  final WasteItemDefinition item;
  final MazeMaterial? selected;
  final MazeOutcome outcome;
  final int scoreChange;
  final Duration elapsed;
  MazeMaterial get expected => item.mazeMaterial!;
  String get explanation => '${expected.explanation} ${item.explanation}';

  Map<String, Object?> toJson() => {
    'itemId': item.id,
    'itemName': item.name,
    'artworkAsset': item.asset,
    'selected': selected?.name,
    'expected': expected.name,
    'outcome': outcome.name,
    'scoreChange': scoreChange,
    'elapsedMs': elapsed.inMilliseconds,
    'explanation': explanation,
  };
}

class MazeResult {
  MazeResult({
    required this.sessionId,
    required this.levelId,
    required this.stageId,
    required this.startedAt,
    required this.endedAt,
    required this.duration,
    required this.score,
    required this.lives,
    required this.bestCombo,
    required this.stars,
    required this.xp,
    required this.state,
    required Iterable<MazeDelivery> deliveries,
    this.failureReason,
    this.catalogVersion,
    this.configurationVersion,
  }) : deliveries = List.unmodifiable(deliveries);

  final String sessionId, levelId, stageId;
  final DateTime startedAt, endedAt;
  final Duration duration;
  final int score, lives, bestCombo, stars, xp;
  final SessionState state;
  final FailureReason? failureReason;
  final int? catalogVersion, configurationVersion;
  final List<MazeDelivery> deliveries;

  bool get completed => state == SessionState.completed;
  int get correct =>
      deliveries.where((event) => event.outcome == MazeOutcome.correct).length;
  int get incorrect => deliveries
      .where((event) => event.outcome == MazeOutcome.incorrect)
      .length;
  int get unfinished => deliveries
      .where((event) => event.outcome == MazeOutcome.unfinished)
      .length;
  double get accuracy => sortingAccuracy(correct, correct + incorrect);

  Map<String, Object?> toJson() => {
    'gameModeId': 'maze',
    'catalogVersion': ?catalogVersion,
    'configurationVersion': ?configurationVersion,
    'stageId': stageId,
    'failureReason': failureReason?.name,
    'startedAt': startedAt.toIso8601String(),
    'durationMs': duration.inMilliseconds,
    'remainingLives': lives,
    'bestCombo': bestCombo,
    'correct': correct,
    'incorrect': incorrect,
    'unfinished': unfinished,
    'deliveries': deliveries.map((event) => event.toJson()).toList(),
  };
}

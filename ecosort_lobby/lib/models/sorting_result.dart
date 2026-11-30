import 'dart:math';

import 'level_definition.dart';

final _sessionRandom = Random.secure();

String newCampaignSessionId() => List.generate(
  16,
  (_) => _sessionRandom.nextInt(256).toRadixString(16).padLeft(2, '0'),
).join();

enum SortOutcome { correct, incorrect, missed }

enum SessionState {
  initializing,
  ready,
  countdown,
  playing,
  paused,
  completed,
  failed,
  abandoned,
}

enum FailureReason {
  noLivesRemaining,
  timeExpired,
  targetScoreNotReached,
  accuracyNotMet,
  insufficientProcessed,
}

final class SortingEvent {
  const SortingEvent({
    required this.runtimeId,
    required this.itemId,
    required this.itemName,
    required this.correctBin,
    required this.selectedBin,
    required this.outcome,
    required this.scoreChange,
    required this.explanation,
    required this.elapsed,
    this.artworkAsset,
  });

  final int runtimeId;
  final String itemId;
  final String itemName;
  final WasteClassification correctBin;
  final WasteClassification? selectedBin;
  final SortOutcome outcome;
  final int scoreChange;
  final String explanation;
  final Duration elapsed;
  final String? artworkAsset;
}

final class SortingResult {
  SortingResult({
    required this.sessionId,
    required this.stageId,
    required this.levelId,
    required this.startedAt,
    required this.endedAt,
    required this.duration,
    required this.score,
    required this.correct,
    required this.incorrect,
    required this.missed,
    required this.lives,
    required this.bestCombo,
    required this.state,
    required this.stars,
    required this.xp,
    required List<SortingEvent> events,
    this.failureReason,
    this.catalogVersion,
    this.configurationVersion,
  }) : events = List.unmodifiable(events);

  final String sessionId;
  final int? catalogVersion, configurationVersion;
  String get gameModeId => 'catcher';
  final String stageId;
  final String levelId;
  final DateTime startedAt;
  final DateTime endedAt;
  final Duration duration;
  final int score;
  final int correct;
  final int incorrect;
  final int missed;
  final int lives;
  final int bestCombo;
  final SessionState state;
  final int stars;
  final int xp;
  final List<SortingEvent> events;
  final FailureReason? failureReason;

  bool get completed => state == SessionState.completed;
  int get processed => correct + incorrect + missed;
  double get accuracy => sortingAccuracy(correct, processed);
}

double sortingAccuracy(int correct, int processed) =>
    processed == 0 ? 0 : (correct / processed * 100).clamp(0, 100);

import '../../data/local_sorting_progress.dart';
import '../../maze/maze_levels.dart';
import '../../models/lobby_data.dart';
import '../../quiz/quiz_levels.dart';
import '../models/leaderboard_models.dart';

class RankingSessionAdapter {
  const RankingSessionAdapter();

  static final Set<String> _mazeIds = {
    for (final level in mazeLevels) level.definition.id,
  };

  static final Set<String> _quizIds = {
    for (final level in quizLevels) level.definition.id,
  };

  List<RankingSession> fromReceipts(
    Iterable<SortingReceipt> receipts, {
    required String playerId,
  }) => [
    for (final receipt in receipts) ?fromReceipt(receipt, playerId: playerId),
  ];

  RankingSession? fromReceipt(
    SortingReceipt receipt, {
    required String playerId,
  }) {
    final payload = receipt.result;
    final modeId = payload['gameModeId'] as String?;
    final GameMode mode;
    if (modeId == 'maze' || _mazeIds.contains(receipt.levelId)) {
      mode = GameMode.maze;
    } else if (modeId == 'quiz' || _quizIds.contains(receipt.levelId)) {
      mode = GameMode.quiz;
    } else if (modeId == 'catcher' || receipt.levelId.startsWith('wc-')) {
      mode = GameMode.catcher;
    } else {
      return null;
    }

    int? correct;
    int? attempts;
    double? storedAccuracy;

    switch (mode) {
      case GameMode.catcher:
        final c = payload['correct'];
        final inc = payload['incorrect'];
        final missed = payload['missed'];
        if (c is int && inc is int && missed is int) {
          correct = c;
          attempts = c + inc + missed;
        } else if (payload['events'] is List) {
          final events = payload['events'] as List<dynamic>;
          var cCount = 0;
          var total = 0;
          for (final raw in events) {
            if (raw is Map && raw['outcome'] is String) {
              total++;
              if (raw['outcome'] == 'correct') cCount++;
            }
          }
          if (total > 0) {
            correct = cCount;
            attempts = total;
          }
        }
      case GameMode.maze:
        final c = payload['correct'];
        final inc = payload['incorrect'];
        if (c is int && inc is int) {
          correct = c;
          attempts = c + inc;
        }
      case GameMode.quiz:
        final acc = payload['accuracy'];
        if (acc is num) storedAccuracy = acc.toDouble();
        if (payload['outcomes'] is List) {
          final outcomes = payload['outcomes'] as List<dynamic>;
          var cCount = 0;
          var answered = 0;
          for (final raw in outcomes) {
            if (raw is Map && raw['mark'] is String) {
              final mark = raw['mark'] as String;
              if (mark != 'unanswered') {
                answered++;
                if (mark == 'correct') cCount++;
              }
            }
          }
          if (answered > 0) {
            correct = cCount;
            attempts = answered;
          }
        }
    }

    final durationMs = payload['durationMs'];
    return RankingSession(
      sessionId: receipt.id,
      playerId: playerId,
      mode: mode,
      levelId: receipt.levelId,
      score: receipt.score,
      completed: receipt.completed,
      achievedAt: receipt.at.toUtc(),
      correctCount: correct,
      attemptCount: attempts,
      storedAccuracy: storedAccuracy,
      duration: durationMs is int ? Duration(milliseconds: durationMs) : null,
      isPractice: payload['practice'] == true,
      isTutorial: payload['tutorial'] == true,
      isAbandoned: payload['abandoned'] == true,
      source: 'local',
    );
  }
}

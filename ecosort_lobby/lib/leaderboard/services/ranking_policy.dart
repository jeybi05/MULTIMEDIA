import '../models/leaderboard_models.dart';
import 'ranking_period.dart';

class RankingPolicy {
  const RankingPolicy({this.periodCalculator = const RankingPeriodCalculator()});

  static const String policyVersion = '1.0';
  final RankingPeriodCalculator periodCalculator;

  bool isEligible(RankingSession session) {
    if (session.sessionId.trim().isEmpty) return false;
    if (!session.completed) return false;
    if (session.score < 0) return false;
    if (session.isTutorial || session.isPractice || session.isAbandoned) {
      return false;
    }
    return true;
  }

  List<RankingSession> deduplicate(Iterable<RankingSession> sessions) {
    final seen = <String>{};
    final result = <RankingSession>[];
    for (final session in sessions) {
      if (!isEligible(session)) continue;
      if (seen.add(session.sessionId)) {
        result.add(session);
      }
    }
    return result;
  }

  List<RankingSession> filterSessions(
    Iterable<RankingSession> sessions, {
    required RankingMode mode,
    required RankingPeriod period,
    required DateTime nowUtc,
  }) {
    final window = periodCalculator.windowFor(period, nowUtc);
    final targetMode = mode.gameMode;
    return [
      for (final session in deduplicate(sessions))
        if ((targetMode == null || session.mode == targetMode) &&
            window.contains(session.achievedAt))
          session,
    ];
  }

  double? aggregateAccuracy(Iterable<RankingSession> sessions) {
    var totalCorrect = 0;
    var totalAttempts = 0;
    for (final session in sessions) {
      final correct = session.correctCount;
      final attempts = session.attemptCount;
      if (correct != null && attempts != null && attempts > 0) {
        totalCorrect += correct;
        totalAttempts += attempts;
      }
    }
    if (totalAttempts > 0) {
      return ((totalCorrect * 100.0) / totalAttempts).clamp(0.0, 100.0);
    }

    // Provisional fallback only when underlying counts are absent on stored records.
    final stored = [
      for (final session in sessions)
        if (session.storedAccuracy != null &&
            session.storedAccuracy!.isFinite)
          session.storedAccuracy!.clamp(0.0, 100.0),
    ];
    if (stored.isEmpty) return null;
    final sum = stored.fold<double>(0, (acc, value) => acc + value);
    return sum / stored.length;
  }

  ModeRankingStats computeStats(
    List<RankingSession> sessions,
    RankingMode mode,
    RankingPeriod period,
    DateTime nowUtc,
  ) {
    final filtered = filterSessions(
      sessions,
      mode: mode,
      period: period,
      nowUtc: nowUtc,
    );
    final totalScore = filtered.fold<int>(0, (sum, s) => sum + s.score);
    int? bestScore;
    for (final session in filtered) {
      if (bestScore == null || session.score > bestScore) {
        bestScore = session.score;
      }
    }
    return ModeRankingStats(
      mode: mode,
      totalScore: totalScore,
      gamesCompleted: filtered.length,
      accuracy: aggregateAccuracy(filtered),
      personalBestScore: bestScore,
    );
  }

  DateTime? latestAchievementTime(Iterable<RankingSession> sessions) {
    DateTime? latest;
    for (final session in sessions) {
      final at = session.achievedAt?.toUtc();
      if (at == null) continue;
      if (latest == null || at.isAfter(latest)) latest = at;
    }
    return latest;
  }

  List<LeaderboardEntry> rankEntries(Iterable<LeaderboardEntry> entries) {
    final sorted = entries.where((e) => e.gamesCompleted > 0).toList()
      ..sort((a, b) {
        final scoreCmp = b.totalScore.compareTo(a.totalScore);
        if (scoreCmp != 0) return scoreCmp;

        final accA = a.accuracy ?? -1.0;
        final accB = b.accuracy ?? -1.0;
        final accCmp = accB.compareTo(accA);
        if (accCmp != 0) return accCmp;

        final timeA = a.achievementTime?.toUtc();
        final timeB = b.achievementTime?.toUtc();
        if (timeA != null && timeB != null) {
          final timeCmp = timeA.compareTo(timeB); // Earlier achievement wins
          if (timeCmp != 0) return timeCmp;
        } else if (timeA != null || timeB != null) {
          return timeA != null ? -1 : 1;
        }

        return a.publicPlayerId.compareTo(b.publicPlayerId);
      });

    return [
      for (var i = 0; i < sorted.length; i++) sorted[i].withRank(i + 1),
    ];
  }
}

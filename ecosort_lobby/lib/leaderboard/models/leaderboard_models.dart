import 'dart:ui' show Color;

import '../../models/lobby_data.dart';

enum RankingMode {
  overall('Overall', 'Tideglass Outpost', 'overall'),
  catcher('Waste Catcher', 'Sorting Depot', 'waste_catcher'),
  maze('Maze Waste Sorting', 'Living Maze', 'maze_waste_sorting'),
  quiz('Eco Quiz', 'Field Laboratory', 'eco_quiz');

  const RankingMode(this.label, this.station, this.apiId);
  final String label;
  final String station;
  final String apiId;

  GameMode? get gameMode => switch (this) {
    RankingMode.overall => null,
    RankingMode.catcher => GameMode.catcher,
    RankingMode.maze => GameMode.maze,
    RankingMode.quiz => GameMode.quiz,
  };
}

enum RankingPeriod {
  daily('Daily', 'daily'),
  weekly('Weekly', 'weekly'),
  monthly('Monthly', 'monthly'),
  allTime('All Time', 'all_time');

  const RankingPeriod(this.label, this.apiId);
  final String label;
  final String apiId;
}

enum RankingAvailability {
  online('Online Rankings'),
  offlineCached('Offline — Last Synced'),
  localOnly('Local Performance Only'),
  unavailable('Rankings Not Yet Available');

  const RankingAvailability(this.label);
  final String label;
}

class RankingSession {
  const RankingSession({
    required this.sessionId,
    required this.playerId,
    required this.mode,
    required this.levelId,
    required this.score,
    required this.completed,
    required this.achievedAt,
    this.correctCount,
    this.attemptCount,
    this.storedAccuracy,
    this.duration,
    this.isTutorial = false,
    this.isPractice = false,
    this.isAbandoned = false,
    this.verified = false,
    this.source = 'local',
  });

  final String sessionId;
  final String playerId;
  final GameMode mode;
  final String levelId;
  final int score;
  final bool completed;
  final DateTime? achievedAt;
  final int? correctCount;
  final int? attemptCount;
  final double? storedAccuracy;
  final Duration? duration;
  final bool isTutorial;
  final bool isPractice;
  final bool isAbandoned;
  final bool verified;
  final String source;
}

class ModeRankingStats {
  const ModeRankingStats({
    required this.mode,
    required this.totalScore,
    required this.gamesCompleted,
    required this.accuracy,
    required this.personalBestScore,
  });

  final RankingMode mode;
  final int totalScore;
  final int gamesCompleted;
  final double? accuracy;
  final int? personalBestScore;
}

class LeaderboardEntry {
  const LeaderboardEntry({
    required this.publicPlayerId,
    required this.displayName,
    required this.totalScore,
    required this.gamesCompleted,
    this.rank,
    this.avatarAsset,
    this.avatarUrl,
    this.accuracy,
    this.achievementTime,
    this.isCurrentPlayer = false,
    this.metricLabel,
    this.modeBreakdown = const {},
  });

  final int? rank;
  final String publicPlayerId;
  final String displayName;
  final String? avatarAsset;
  final String? avatarUrl;
  final int totalScore;
  final int gamesCompleted;
  final double? accuracy;
  final DateTime? achievementTime;
  final bool isCurrentPlayer;
  final String? metricLabel;
  final Map<RankingMode, ModeRankingStats> modeBreakdown;

  LeaderboardEntry withRank(int assignedRank) => LeaderboardEntry(
    rank: assignedRank,
    publicPlayerId: publicPlayerId,
    displayName: displayName,
    avatarAsset: avatarAsset,
    avatarUrl: avatarUrl,
    totalScore: totalScore,
    gamesCompleted: gamesCompleted,
    accuracy: accuracy,
    achievementTime: achievementTime,
    isCurrentPlayer: isCurrentPlayer,
    metricLabel: metricLabel,
    modeBreakdown: modeBreakdown,
  );
}

class PersonalRankingSummary {
  const PersonalRankingSummary({
    required this.displayName,
    required this.avatarAsset,
    required this.mode,
    required this.period,
    required this.totalScore,
    required this.gamesCompleted,
    required this.modeBreakdown,
    this.officialRank,
    this.accuracy,
    this.personalBestScore,
    this.avatarBorder,
    this.expeditionRank,
  });

  final String displayName;
  final String avatarAsset;
  final Color? avatarBorder;
  final String? expeditionRank;
  final RankingMode mode;
  final RankingPeriod period;
  final int? officialRank;
  final int totalScore;
  final int gamesCompleted;
  final double? accuracy;
  final int? personalBestScore;
  final Map<RankingMode, ModeRankingStats> modeBreakdown;
}

class LeaderboardQuery {
  const LeaderboardQuery({
    this.mode = RankingMode.overall,
    this.period = RankingPeriod.allTime,
    this.page = 1,
    this.limit = 20,
  });

  final RankingMode mode;
  final RankingPeriod period;
  final int page;
  final int limit;

  LeaderboardQuery copyWith({
    RankingMode? mode,
    RankingPeriod? period,
    int? page,
    int? limit,
  }) => LeaderboardQuery(
    mode: mode ?? this.mode,
    period: period ?? this.period,
    page: page ?? this.page,
    limit: limit ?? this.limit,
  );

  @override
  bool operator ==(Object other) =>
      other is LeaderboardQuery &&
      other.mode == mode &&
      other.period == period &&
      other.page == page &&
      other.limit == limit;

  @override
  int get hashCode => Object.hash(mode, period, page, limit);
}

class LeaderboardSnapshot {
  const LeaderboardSnapshot({
    required this.query,
    required this.availability,
    required this.entries,
    required this.personal,
    required this.generatedAt,
    this.currentPlayerEntry,
    this.lastSyncedAt,
    this.hasMore = false,
    this.errorMessage,
  });

  final LeaderboardQuery query;
  final RankingAvailability availability;
  final List<LeaderboardEntry> entries;
  final LeaderboardEntry? currentPlayerEntry;
  final PersonalRankingSummary personal;
  final DateTime generatedAt;
  final DateTime? lastSyncedAt;
  final bool hasMore;
  final String? errorMessage;

  List<LeaderboardEntry> get podium => entries.take(3).toList();
  List<LeaderboardEntry> get runnersUp => entries.skip(3).toList();
}

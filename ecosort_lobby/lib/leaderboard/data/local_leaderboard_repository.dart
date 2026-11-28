import '../../data/local_sorting_progress.dart';
import '../../models/lobby_data.dart';
import '../models/leaderboard_models.dart';
import '../services/ranking_policy.dart';
import 'leaderboard_repository.dart';
import 'ranking_session_adapter.dart';

final class LocalLeaderboardRepository implements LeaderboardRepository {
  LocalLeaderboardRepository({
    required this.playerProvider,
    this.progress,
    this.policy = const RankingPolicy(),
    this.adapter = const RankingSessionAdapter(),
    DateTime Function()? nowUtc,
    this.previewEntries = const [],
    this.availabilityOverride,
  }) : _nowUtc = nowUtc ?? (() => DateTime.now().toUtc());

  final Future<PlayerSummary> Function() playerProvider;
  final LocalSortingProgress? progress;
  final RankingPolicy policy;
  final RankingSessionAdapter adapter;
  final DateTime Function() _nowUtc;

  /// Optional test-only or dev-preview entries; always empty in normal production runtime.
  final List<LeaderboardEntry> previewEntries;
  final RankingAvailability? availabilityOverride;

  @override
  Future<LeaderboardSnapshot> loadLeaderboard(LeaderboardQuery query) async {
    final now = _nowUtc().toUtc();
    final player = await playerProvider();
    final receipts = await progress?.read() ?? const <SortingReceipt>[];
    final sessions = adapter.fromReceipts(receipts, playerId: 'local-player');

    final breakdown = <RankingMode, ModeRankingStats>{
      for (final mode in RankingMode.values)
        mode: policy.computeStats(sessions, mode, query.period, now),
    };
    final activeStats = breakdown[query.mode]!;

    final personal = PersonalRankingSummary(
      displayName: player.displayName,
      avatarAsset: player.avatarAsset,
      avatarBorder: player.avatarBorder,
      expeditionRank: player.rank,
      mode: query.mode,
      period: query.period,
      officialRank: null,
      totalScore: activeStats.totalScore,
      gamesCompleted: activeStats.gamesCompleted,
      accuracy: activeStats.accuracy,
      personalBestScore: activeStats.personalBestScore,
      modeBreakdown: breakdown,
    );

    final rankedPreview = previewEntries.isEmpty
        ? const <LeaderboardEntry>[]
        : policy.rankEntries(previewEntries);
    final currentEntry = rankedPreview
        .where((entry) => entry.isCurrentPlayer)
        .firstOrNull;
    final adjustedPersonal = currentEntry == null
        ? personal
        : PersonalRankingSummary(
            displayName: personal.displayName,
            avatarAsset: personal.avatarAsset,
            avatarBorder: personal.avatarBorder,
            expeditionRank: personal.expeditionRank,
            mode: personal.mode,
            period: personal.period,
            officialRank: currentEntry.rank,
            totalScore: personal.totalScore,
            gamesCompleted: personal.gamesCompleted,
            accuracy: personal.accuracy,
            personalBestScore: personal.personalBestScore,
            modeBreakdown: personal.modeBreakdown,
          );

    return LeaderboardSnapshot(
      query: query,
      availability:
          availabilityOverride ??
          (rankedPreview.isNotEmpty
              ? RankingAvailability.online
              : RankingAvailability.localOnly),
      entries: rankedPreview,
      currentPlayerEntry: currentEntry,
      personal: adjustedPersonal,
      generatedAt: now,
    );
  }
}

import 'package:supabase/supabase.dart';

import '../../economy/cosmetic_catalog.dart';
import '../../models/lobby_data.dart';
import '../models/leaderboard_models.dart';
import 'leaderboard_repository.dart';

final class SharedLeaderboardRepository implements LeaderboardRepository {
  const SharedLeaderboardRepository(
    this.client,
    this.playerProvider, {
    this.accountId,
  });

  final SupabaseClient client;
  final Future<PlayerSummary> Function() playerProvider;
  final String? accountId;

  @override
  Future<LeaderboardSnapshot> loadLeaderboard(LeaderboardQuery query) async {
    final result =
        await client
                .rpc(
                  'ecosort_rankings',
                  params: {
                    'mode_key': query.mode.name,
                    'period_key': query.period.apiId,
                    'page_number': query.page,
                    'page_size': query.limit,
                  },
                )
                .timeout(const Duration(seconds: 12))
            as Map<String, dynamic>;
    final player = await playerProvider();
    final current =
        accountId != null && client.auth.currentUser?.id == accountId
        ? result['currentPlayer'] as Map<String, dynamic>?
        : null;
    final currentRank = current?['rank'] as int?;
    final entries = [
      for (final row
          in (result['entries'] as List).cast<Map<String, dynamic>>())
        _entry(row, row['rank'] == currentRank, query.mode),
    ];
    return LeaderboardSnapshot(
      query: query,
      availability: RankingAvailability.online,
      entries: entries,
      currentPlayerEntry: current == null
          ? null
          : _entry(current, true, query.mode),
      personal: PersonalRankingSummary(
        displayName: current?['name'] as String? ?? player.displayName,
        avatarAsset: legacyAvatars[current?['avatar']] ?? player.avatarAsset,
        mode: query.mode,
        period: query.period,
        officialRank: currentRank,
        totalScore: current?['score'] as int? ?? 0,
        gamesCompleted: current?['games'] as int? ?? 0,
        accuracy: (current?['accuracy'] as num?)?.toDouble(),
        personalBestScore: query.mode == RankingMode.overall
            ? null
            : current?['score'] as int?,
        modeBreakdown: {
          query.mode: ModeRankingStats(
            mode: query.mode,
            totalScore: current?['score'] as int? ?? 0,
            gamesCompleted: current?['games'] as int? ?? 0,
            accuracy: (current?['accuracy'] as num?)?.toDouble(),
            personalBestScore: query.mode == RankingMode.overall
                ? null
                : current?['score'] as int?,
          ),
        },
      ),
      generatedAt: DateTime.now().toUtc(),
      hasMore: result['hasMore'] == true,
    );
  }

  LeaderboardEntry _entry(
    Map<String, dynamic> row,
    bool own,
    RankingMode mode,
  ) => LeaderboardEntry(
    rank: row['rank'] as int,
    publicPlayerId: 'place-${row['rank']}',
    displayName: row['name'] as String,
    avatarAsset: legacyAvatars[row['avatar']] ?? legacyAvatars['mika'],
    totalScore: row['score'] as int,
    gamesCompleted: row['games'] as int,
    accuracy: (row['accuracy'] as num?)?.toDouble(),
    isCurrentPlayer: own,
    metricLabel: mode == RankingMode.overall ? 'Campaign stars' : 'Best score',
  );
}

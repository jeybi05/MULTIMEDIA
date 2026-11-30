import 'package:flutter/material.dart';

import '../../theme/game_theme.dart';
import '../../ui/game_controls.dart';
import '../../ui/game_glyph.dart';
import '../../ui/outpost_style.dart';
import '../models/leaderboard_models.dart';
import '../widgets/leaderboard_widgets.dart';

class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({
    required this.snapshot,
    required this.loading,
    required this.query,
    required this.onQueryChanged,
    required this.onRefresh,
    required this.onOpenRules,
    required this.onOpenPersonalDetails,
    required this.onSelectCompetitor,
    this.errorMessage,
    super.key,
  });

  final LeaderboardSnapshot? snapshot;
  final bool loading;
  final LeaderboardQuery query;
  final ValueChanged<LeaderboardQuery> onQueryChanged;
  final Future<void> Function() onRefresh;
  final VoidCallback onOpenRules;
  final VoidCallback onOpenPersonalDetails;
  final ValueChanged<LeaderboardEntry> onSelectCompetitor;
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    final accent = query.mode == RankingMode.overall
        ? OutpostColors.lime
        : rankingModeTint(query.mode);
    final snap = snapshot;
    final runnersUp = loading || errorMessage != null || snap?.query != query
        ? const <LeaderboardEntry>[]
        : query.page > 1
        ? snap!.entries
        : snap!.runnersUp;

    return OutpostBackdrop(
      child: RefreshIndicator(
        onRefresh: onRefresh,
        color: accent,
        backgroundColor: OutpostColors.ink,
        child: CustomScrollView(
          key: const ValueKey('leaderboard-scroll'),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              sliver: SliverList.list(
                children: [
                  // Header
                  Row(
                    children: [
                      IconTile(Glyph.podium, accent),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'OUTPOST RECORDS',
                              style: outpostLabel(11, color: accent),
                            ),
                            const OutpostTitle('Leaderboard'),
                          ],
                        ),
                      ),
                      IconButton(
                        key: const ValueKey('leaderboard-refresh-btn'),
                        tooltip: 'Refresh records',
                        onPressed: loading ? null : onRefresh,
                        icon: const Icon(
                          Icons.refresh_rounded,
                          color: GameColors.ink,
                        ),
                      ),
                      IconButton(
                        key: const ValueKey('leaderboard-rules-btn'),
                        tooltip: 'Ranking rules',
                        onPressed: onOpenRules,
                        icon: const Icon(
                          Icons.info_outline_rounded,
                          color: OutpostColors.mist,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Cinematic Banner
                  OutpostFrame(
                    padding: EdgeInsets.zero,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: RecordsArtBackdrop(
                            rankingModeBannerAsset(query.mode),
                            shade: 0.90,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 48, 16, 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                query.mode.station.toUpperCase(),
                                style: outpostLabel(11, color: accent),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Every action leaves a record. Track your progress and learn from every challenge.',
                                style: GameType.text(
                                  14,
                                  weight: 640,
                                  height: 1.25,
                                ),
                              ),
                              if (snap != null) ...[
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: GameColors.deep.withValues(
                                      alpha: 0.8,
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: accent.withValues(alpha: 0.45),
                                    ),
                                  ),
                                  child: Text(
                                    snap.availability.label,
                                    key: const ValueKey(
                                      'leaderboard-availability',
                                    ),
                                    style: GameType.text(
                                      11.5,
                                      weight: 720,
                                      color: accent,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Filters
                  RankingModeSelector(
                    selected: query.mode,
                    onSelect: (mode) =>
                        onQueryChanged(query.copyWith(mode: mode, page: 1)),
                  ),
                  const SizedBox(height: 8),
                  RankingPeriodSelector(
                    selected: query.period,
                    onSelect: (period) =>
                        onQueryChanged(query.copyWith(period: period, page: 1)),
                  ),
                  const SizedBox(height: 12),

                  if (errorMessage != null)
                    Container(
                      decoration: recordsCardDecoration(
                        edge: const Color(0xFFF8ADA3),
                      ),
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          Text(
                            errorMessage!,
                            style: GameType.text(14),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 10),
                          GameAction('Retry', onPressed: onRefresh),
                        ],
                      ),
                    )
                  else if (loading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Center(
                        child: CircularProgressIndicator(
                          semanticsLabel: 'Loading Outpost Records',
                        ),
                      ),
                    )
                  else if (snap != null) ...[
                    PersonalRankCard(
                      personal: snap.personal,
                      availability: snap.availability,
                      accent: accent,
                      onInspectDetails: onOpenPersonalDetails,
                    ),
                    const SizedBox(height: 12),
                    if (query.page == 1)
                      ChampionsPodium(
                        podium: snap.podium,
                        availability: snap.availability,
                        accent: accent,
                        reducedMotion: MediaQuery.disableAnimationsOf(context),
                        onSelectEntry: onSelectCompetitor,
                      ),
                    if (snap.availability == RankingAvailability.online)
                      Text(
                        query.mode == RankingMode.overall
                            ? 'Overall standings use campaign stars.'
                            : 'Standings use each player’s best score for this game.',
                        style: GameType.text(13),
                      ),
                    if (runnersUp.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Text(
                        'ALL RANKED CHALLENGERS',
                        style: outpostLabel(11.5, color: accent),
                      ),
                    ],
                  ],
                ],
              ),
            ),
            if (runnersUp.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                sliver: SliverList.separated(
                  itemCount: runnersUp.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, index) {
                    final entry = runnersUp[index];
                    return LeaderboardRow(
                      entry: entry,
                      onTap: () => onSelectCompetitor(entry),
                    );
                  },
                ),
              ),
            if (!loading &&
                errorMessage == null &&
                snap != null &&
                (query.page > 1 || snap.hasMore))
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                        onPressed: query.page > 1
                            ? () => onQueryChanged(
                                query.copyWith(page: query.page - 1),
                              )
                            : null,
                        child: const Text('Previous'),
                      ),
                      Text('Page ${query.page}', style: GameType.text(13)),
                      TextButton(
                        onPressed: snap.hasMore
                            ? () => onQueryChanged(
                                query.copyWith(page: query.page + 1),
                              )
                            : null,
                        child: const Text('Next'),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

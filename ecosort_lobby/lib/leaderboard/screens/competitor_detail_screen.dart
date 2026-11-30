import 'package:flutter/material.dart';

import '../../theme/game_theme.dart';
import '../models/leaderboard_models.dart';
import '../widgets/leaderboard_widgets.dart';

class CompetitorDetailScreen extends StatelessWidget {
  const CompetitorDetailScreen({
    required this.entry,
    required this.mode,
    required this.period,
    super.key,
  });

  final LeaderboardEntry entry;
  final RankingMode mode;
  final RankingPeriod period;

  @override
  Widget build(BuildContext context) {
    final tint = rankingModeTint(mode);
    return Scaffold(
      backgroundColor: GameColors.deep,
      appBar: AppBar(
        backgroundColor: GameColors.deep,
        title: Text('Competitor Record', style: GameType.text(20, weight: 810)),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
          children: [
            Container(
              decoration: recordsCardDecoration(edge: tint.withValues(alpha: 0.5)),
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  RankingAvatar(
                    asset: entry.avatarAsset,
                    url: entry.avatarUrl,
                    size: 72,
                    borderColor: GameColors.gold,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    entry.displayName,
                    textAlign: TextAlign.center,
                    style: GameType.text(22, weight: 840),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Rank #${entry.rank ?? '—'} · ${mode.label} · ${period.label}',
                    textAlign: TextAlign.center,
                    style: GameType.text(
                      13.5,
                      color: GameColors.gold,
                      weight: 700,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 14,
                    runSpacing: 10,
                    children: [
                      _PublicStat(
                        entry.metricLabel?.toUpperCase() ?? 'TOTAL SCORE',
                        compactNumber(entry.totalScore),
                        GameColors.gold,
                      ),
                      _PublicStat(
                        'COMPLETED',
                        '${entry.gamesCompleted}',
                        GameColors.mint,
                      ),
                      _PublicStat(
                        'ACCURACY',
                        formatAccuracy(entry.accuracy),
                        const Color(0xFFA2DFFD),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (entry.modeBreakdown.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(
                'PUBLIC MODE BREAKDOWN',
                style: GameType.label(11.5, color: tint),
              ),
              const SizedBox(height: 8),
              for (final stats in entry.modeBreakdown.values)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: recordsCardDecoration(),
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          stats.mode.label,
                          style: GameType.text(14.5, weight: 740),
                        ),
                      ),
                      Text(
                        '${compactNumber(stats.totalScore)} pts · ${stats.gamesCompleted}g · ${formatAccuracy(stats.accuracy)}',
                        style: GameType.text(13, color: GameColors.muted),
                      ),
                    ],
                  ),
                ),
            ],
            const SizedBox(height: 12),
            Text(
              'Only public leaderboard metrics are displayed on competitor records.',
              textAlign: TextAlign.center,
              style: GameType.text(12, color: GameColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _PublicStat extends StatelessWidget {
  const _PublicStat(this.label, this.value, this.tint);
  final String label;
  final String value;
  final Color tint;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(label, style: GameType.label(10)),
      const SizedBox(height: 3),
      Text(value, style: GameType.text(18, weight: 820, color: tint)),
    ],
  );
}

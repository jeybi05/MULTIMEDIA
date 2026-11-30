import 'package:flutter/material.dart';

import '../../theme/game_theme.dart';
import '../models/leaderboard_models.dart';
import '../widgets/leaderboard_widgets.dart';

class PersonalRankingScreen extends StatelessWidget {
  const PersonalRankingScreen({
    required this.personal,
    required this.availability,
    super.key,
  });

  final PersonalRankingSummary personal;
  final RankingAvailability availability;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: GameColors.deep,
      appBar: AppBar(
        backgroundColor: GameColors.deep,
        title: Text(
          'Personal Performance',
          style: GameType.text(20, weight: 810),
        ),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Container(
              decoration: recordsCardDecoration(
                edge: GameColors.gold.withValues(alpha: 0.45),
              ),
              padding: const EdgeInsets.all(15),
              child: Row(
                children: [
                  RankingAvatar(
                    asset: personal.avatarAsset,
                    size: 54,
                    borderColor: personal.avatarBorder ?? GameColors.gold,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          personal.displayName,
                          style: GameType.text(19, weight: 820),
                        ),
                        if (personal.expeditionRank case final rank?)
                          Text(
                            rank,
                            style: GameType.text(
                              12.5,
                              color: OutpostColors.lime,
                            ),
                          ),
                        const SizedBox(height: 2),
                        Text(
                          '${personal.period.label} · ${personal.officialRank != null ? 'Official Rank #${personal.officialRank}' : availability.label}',
                          style: GameType.text(13, color: GameColors.muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'PERFORMANCE BY MODE (${personal.period.label.toUpperCase()})',
              style: GameType.label(11.5, color: GameColors.mint),
            ),
            const SizedBox(height: 8),
            for (final mode in personal.modeBreakdown.keys) ...[
              () {
                final stats = personal.modeBreakdown[mode]!;
                final tint = rankingModeTint(mode);
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: recordsCardDecoration(
                    edge: tint.withValues(alpha: 0.4),
                  ),
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              mode.label,
                              style: GameType.text(
                                16,
                                weight: 780,
                                color: tint,
                              ),
                            ),
                          ),
                          Text(mode.station, style: GameType.label(10.5)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 14,
                        runSpacing: 8,
                        children: [
                          _Stat(
                            availability == RankingAvailability.online
                                ? (personal.mode == RankingMode.overall
                                      ? 'CAMPAIGN STARS'
                                      : 'BEST SCORE')
                                : 'TOTAL SCORE',
                            compactNumber(stats.totalScore),
                          ),
                          _Stat('COMPLETED', '${stats.gamesCompleted}'),
                          _Stat('ACCURACY', formatAccuracy(stats.accuracy)),
                          _Stat(
                            'BEST RUN',
                            stats.personalBestScore == null
                                ? '—'
                                : compactNumber(stats.personalBestScore!),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }(),
            ],
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: GameType.label(9.5)),
      const SizedBox(height: 2),
      Text(value, style: GameType.text(15, weight: 780)),
    ],
  );
}

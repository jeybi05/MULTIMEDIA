import 'package:flutter/material.dart';

import '../../models/lobby_data.dart';
import '../../theme/game_theme.dart';
import '../../ui/game_controls.dart';
import '../../ui/outpost_style.dart';
import '../models/leaderboard_models.dart';

const recordsHallHeroAsset = 'assets/art/leaderboard/records_hall_hero.jpg';
const championsPodiumBgAsset = 'assets/art/leaderboard/champions_podium_bg.jpg';

Color rankingModeTint(RankingMode mode) => switch (mode) {
  RankingMode.overall => GameColors.gold,
  RankingMode.catcher => GameColors.orange,
  RankingMode.maze => GameColors.mint,
  RankingMode.quiz => GameColors.lavender,
};

String rankingModeBannerAsset(RankingMode mode) => switch (mode) {
  RankingMode.overall => recordsHallHeroAsset,
  RankingMode.catcher => GameAssets.stationArt(GameMode.catcher),
  RankingMode.maze => GameAssets.stationArt(GameMode.maze),
  RankingMode.quiz => GameAssets.stationArt(GameMode.quiz),
};

String formatAccuracy(double? accuracy) =>
    accuracy == null ? '—' : '${accuracy.round()}%';

BoxDecoration recordsCardDecoration({Color? edge, Color? tint}) =>
    BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [tint ?? GameColors.raised, GameColors.surface],
      ),
      border: Border.all(color: edge ?? GameColors.edge),
    );

class RecordsArtBackdrop extends StatelessWidget {
  const RecordsArtBackdrop(
    this.asset, {
    this.shade = 0.88,
    this.alignment = Alignment.center,
    super.key,
  });

  final String asset;
  final double shade;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const ColoredBox(color: GameColors.surface),
      Image.asset(
        asset,
        fit: BoxFit.cover,
        alignment: alignment,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => const ColoredBox(color: GameColors.surface),
      ),
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              GameColors.deep.withValues(alpha: 0.14),
              GameColors.deep.withValues(alpha: shade),
            ],
            stops: const [0.06, 1.0],
          ),
        ),
      ),
    ],
  );
}

class RankingAvatar extends StatelessWidget {
  const RankingAvatar({
    this.asset,
    this.url,
    this.size = 44,
    this.borderColor = GameColors.edge,
    super.key,
  });

  final String? asset;
  final String? url;
  final double size;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    Widget fallback() => Container(
      color: GameColors.deep,
      alignment: Alignment.center,
      child: Icon(
        Icons.person_outline_rounded,
        color: GameColors.muted,
        size: size * 0.55,
      ),
    );

    Widget image;
    if (asset != null && asset!.isNotEmpty) {
      image = Image.asset(
        asset!,
        fit: BoxFit.cover,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => fallback(),
      );
    } else {
      image = fallback();
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: borderColor, width: 1.6),
      ),
      clipBehavior: Clip.antiAlias,
      child: image,
    );
  }
}

class RankingModeSelector extends StatelessWidget {
  const RankingModeSelector({
    required this.selected,
    required this.onSelect,
    super.key,
  });

  final RankingMode selected;
  final ValueChanged<RankingMode> onSelect;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 46,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: RankingMode.values.length,
      separatorBuilder: (_, _) => const SizedBox(width: 8),
      itemBuilder: (_, index) {
        final mode = RankingMode.values[index];
        final isSelected = mode == selected;
        return ChoiceChip(
          key: ValueKey('ranking-mode-${mode.name}'),
          selected: isSelected,
          showCheckmark: false,
          selectedColor: const Color(0xff274820),
          backgroundColor: OutpostColors.well,
          side: BorderSide(
            color: isSelected ? OutpostColors.lime : OutpostColors.metal,
          ),
          label: Text(
            mode.label,
            style: GameType.text(
              13,
              weight: isSelected ? 780 : 600,
              color: isSelected ? OutpostColors.lime : OutpostColors.cream,
            ),
          ),
          onSelected: (_) => onSelect(mode),
        );
      },
    ),
  );
}

class RankingPeriodSelector extends StatelessWidget {
  const RankingPeriodSelector({
    required this.selected,
    required this.onSelect,
    super.key,
  });

  final RankingPeriod selected;
  final ValueChanged<RankingPeriod> onSelect;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final (i, period) in RankingPeriod.values.indexed) ...[
        if (i > 0) const SizedBox(width: 6),
        Expanded(
          child: Semantics(
            container: true,
            button: true,
            selected: period == selected,
            label: '${period.label} period',
            child: InkWell(
              key: ValueKey('ranking-period-${period.name}'),
              borderRadius: BorderRadius.circular(10),
              onTap: () => onSelect(period),
              child: Container(
                constraints: const BoxConstraints(minHeight: 40),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                decoration: outpostGlass(
                  context,
                  radius: 12,
                  selected: period == selected,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    period.label,
                    style: GameType.text(
                      12.5,
                      weight: period == selected ? 780 : 580,
                      color: period == selected
                          ? OutpostColors.lime
                          : OutpostColors.mist,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ],
  );
}

class ChampionsPodium extends StatelessWidget {
  const ChampionsPodium({
    required this.podium,
    required this.availability,
    required this.accent,
    required this.onSelectEntry,
    this.reducedMotion = false,
    super.key,
  });

  final List<LeaderboardEntry> podium;
  final RankingAvailability availability;
  final Color accent;
  final ValueChanged<LeaderboardEntry> onSelectEntry;
  final bool reducedMotion;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Stack(
        children: [
          const Positioned.fill(
            child: RecordsArtBackdrop(championsPodiumBgAsset, shade: 0.90),
          ),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: accent.withValues(alpha: 0.4)),
            ),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.emoji_events_outlined,
                      size: 16,
                      color: GameColors.gold,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'CHAMPIONS PODIUM',
                        style: GameType.label(11.5, color: GameColors.gold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (podium.isEmpty)
                  _UnoccupiedPodium(availability: availability)
                else
                  LayoutBuilder(
                    builder: (context, constraints) {
                      if (constraints.maxWidth < 310 ||
                          MediaQuery.textScalerOf(context).scale(14) > 20) {
                        return Column(
                          children: [
                            for (final entry in podium) ...[
                              _PodiumSlot(
                                entry: entry,
                                rank: entry.rank ?? 1,
                                onTap: () => onSelectEntry(entry),
                              ),
                              const SizedBox(height: 8),
                            ],
                          ],
                        );
                      }
                      final first = podium.isNotEmpty ? podium[0] : null;
                      final second = podium.length > 1 ? podium[1] : null;
                      final third = podium.length > 2 ? podium[2] : null;
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: second != null
                                ? _PodiumSlot(
                                    entry: second,
                                    rank: second.rank ?? 2,
                                    onTap: () => onSelectEntry(second),
                                  )
                                : const _EmptySlotPlaceholder(rank: 2),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: first != null
                                ? _PodiumSlot(
                                    entry: first,
                                    rank: first.rank ?? 1,
                                    elevated: true,
                                    onTap: () => onSelectEntry(first),
                                  )
                                : const _EmptySlotPlaceholder(rank: 1),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: third != null
                                ? _PodiumSlot(
                                    entry: third,
                                    rank: third.rank ?? 3,
                                    onTap: () => onSelectEntry(third),
                                  )
                                : const _EmptySlotPlaceholder(rank: 3),
                          ),
                        ],
                      );
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Color _rankMedalColor(int rank) => switch (rank) {
  1 => GameColors.gold,
  2 => const Color(0xFFD6E2E8),
  3 => const Color(0xFFE3A97A),
  _ => GameColors.muted,
};

class _PodiumSlot extends StatelessWidget {
  const _PodiumSlot({
    required this.entry,
    required this.rank,
    required this.onTap,
    this.elevated = false,
  });

  final LeaderboardEntry entry;
  final int rank;
  final VoidCallback onTap;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final medal = _rankMedalColor(rank);
    return Semantics(
      button: true,
      label:
          'Rank $rank, ${entry.displayName}, ${compactNumber(entry.totalScore)} ${entry.metricLabel == 'Campaign stars' ? 'stars' : 'points'}',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: ValueKey('podium-rank-$rank'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: EdgeInsets.fromLTRB(8, elevated ? 12 : 8, 8, 10),
            decoration: BoxDecoration(
              color: GameColors.deep.withValues(alpha: 0.78),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: medal.withValues(alpha: elevated ? 0.75 : 0.45),
                width: elevated ? 1.5 : 1,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: medal.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '#$rank',
                    style: GameType.label(11.5, color: medal),
                  ),
                ),
                const SizedBox(height: 6),
                RankingAvatar(
                  asset: entry.avatarAsset,
                  url: entry.avatarUrl,
                  size: elevated ? 48 : 40,
                  borderColor: medal,
                ),
                const SizedBox(height: 6),
                Text(
                  entry.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: GameType.text(13, weight: 760),
                ),
                const SizedBox(height: 2),
                Text(
                  compactNumber(entry.totalScore),
                  style: GameType.text(14, weight: 820, color: medal),
                ),
                Text(
                  '${formatAccuracy(entry.accuracy)} · ${entry.gamesCompleted}g',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GameType.text(11, color: GameColors.muted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptySlotPlaceholder extends StatelessWidget {
  const _EmptySlotPlaceholder({required this.rank});
  final int rank;

  @override
  Widget build(BuildContext context) {
    final medal = _rankMedalColor(rank);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
      decoration: BoxDecoration(
        color: GameColors.deep.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: GameColors.edge.withValues(alpha: 0.5)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('#$rank', style: GameType.label(11, color: medal)),
          const SizedBox(height: 6),
          Icon(
            Icons.hourglass_empty_rounded,
            size: 20,
            color: GameColors.muted,
          ),
          const SizedBox(height: 4),
          Text('Open', style: GameType.text(11.5, color: GameColors.muted)),
        ],
      ),
    );
  }
}

class _UnoccupiedPodium extends StatelessWidget {
  const _UnoccupiedPodium({required this.availability});
  final RankingAvailability availability;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: GameColors.deep.withValues(alpha: 0.72),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: GameColors.edge),
    ),
    child: Column(
      children: [
        const Icon(Icons.public_off_rounded, color: GameColors.gold, size: 30),
        const SizedBox(height: 8),
        Text(
          availability == RankingAvailability.localOnly ||
                  availability == RankingAvailability.unavailable
              ? 'Online rankings will become available when EcoSort connects to the shared server.'
              : 'No eligible ranked champions in this mode and period yet.',
          textAlign: TextAlign.center,
          style: GameType.text(13.5, color: GameColors.ink, height: 1.3),
        ),
      ],
    ),
  );
}

class LeaderboardRow extends StatelessWidget {
  const LeaderboardRow({required this.entry, required this.onTap, super.key});

  final LeaderboardEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final rank = entry.rank;
    final medal = rank != null && rank <= 3
        ? _rankMedalColor(rank)
        : GameColors.muted;
    return Semantics(
      button: true,
      label:
          'Rank ${rank ?? 'unranked'}, ${entry.displayName}, ${compactNumber(entry.totalScore)} ${entry.metricLabel == 'Campaign stars' ? 'stars' : 'points'}',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: ValueKey('leaderboard-row-${entry.publicPlayerId}'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Ink(
            decoration: recordsCardDecoration(
              edge: entry.isCurrentPlayer ? GameColors.mint : GameColors.edge,
              tint: entry.isCurrentPlayer
                  ? const Color(0xFF1A4744)
                  : GameColors.raised,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                SizedBox(
                  width: 34,
                  child: Text(
                    rank == null ? '—' : '#$rank',
                    style: GameType.text(14.5, weight: 820, color: medal),
                  ),
                ),
                RankingAvatar(
                  asset: entry.avatarAsset,
                  url: entry.avatarUrl,
                  size: 40,
                  borderColor: entry.isCurrentPlayer ? GameColors.mint : medal,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              entry.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GameType.text(14.5, weight: 760),
                            ),
                          ),
                          if (entry.isCurrentPlayer) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: GameColors.mint.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'YOU',
                                style: GameType.label(
                                  9.5,
                                  color: GameColors.mint,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${entry.gamesCompleted} completed · ${formatAccuracy(entry.accuracy)} accuracy',
                        style: GameType.text(12, color: GameColors.muted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      compactNumber(entry.totalScore),
                      style: GameType.text(
                        15.5,
                        weight: 820,
                        color: GameColors.gold,
                      ),
                    ),
                    Text('PTS', style: GameType.label(9.5)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PersonalRankCard extends StatelessWidget {
  const PersonalRankCard({
    required this.personal,
    required this.availability,
    required this.accent,
    required this.onInspectDetails,
    super.key,
  });

  final PersonalRankingSummary personal;
  final RankingAvailability availability;
  final Color accent;
  final VoidCallback onInspectDetails;

  @override
  Widget build(BuildContext context) {
    final rankLabel = personal.officialRank != null
        ? 'Official Rank #${personal.officialRank}'
        : 'Local records — online rank unavailable.';
    return Container(
      key: const ValueKey('personal-rank-card'),
      decoration: outpostGlass(context, radius: 17, edge: OutpostColors.metal),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              RankingAvatar(
                asset: personal.avatarAsset,
                size: 46,
                borderColor: personal.avatarBorder ?? accent,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'YOUR PERFORMANCE · ${personal.mode.label.toUpperCase()}',
                      style: GameType.label(10.5, color: accent),
                    ),
                    Text(
                      personal.displayName,
                      style: GameType.text(17, weight: 800),
                    ),
                    if (personal.expeditionRank case final rank?)
                      Text(
                        rank,
                        style: GameType.text(12.5, color: OutpostColors.lime),
                      ),
                    Text(
                      rankLabel,
                      style: GameType.text(
                        12.5,
                        color: personal.officialRank != null
                            ? GameColors.gold
                            : GameColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              _PersonalMetric(
                availability == RankingAvailability.online
                    ? (personal.mode == RankingMode.overall ? 'CAMPAIGN STARS' : 'BEST SCORE')
                    : 'TOTAL SCORE',
                compactNumber(personal.totalScore),
                GameColors.gold,
              ),
              _PersonalMetric(
                'COMPLETED',
                '${personal.gamesCompleted}',
                GameColors.mint,
              ),
              _PersonalMetric(
                'ACCURACY',
                formatAccuracy(personal.accuracy),
                const Color(0xFFA2DFFD),
              ),
              _PersonalMetric(
                'BEST RUN',
                personal.personalBestScore == null
                    ? '—'
                    : compactNumber(personal.personalBestScore!),
                GameColors.orange,
              ),
            ],
          ),
          const SizedBox(height: 12),
          GameAction(
            'Performance Breakdown',
            branded: true,
            key: const ValueKey('leaderboard-personal-details'),
            tint: accent,
            onPressed: onInspectDetails,
          ),
        ],
      ),
    );
  }
}

class _PersonalMetric extends StatelessWidget {
  const _PersonalMetric(this.label, this.value, this.tint);
  final String label;
  final String value;
  final Color tint;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 76),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: GameColors.deep.withValues(alpha: 0.6),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: GameColors.edge.withValues(alpha: 0.7)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GameType.label(9.5)),
        const SizedBox(height: 2),
        Text(value, style: GameType.text(15.5, weight: 820, color: tint)),
      ],
    ),
  );
}

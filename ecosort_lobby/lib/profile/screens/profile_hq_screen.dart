import 'package:flutter/material.dart';

import '../../achievements/models/achievement_models.dart';
import '../../models/lobby_data.dart';
import '../../theme/game_theme.dart';
import '../../ui/game_controls.dart';
import '../../ui/game_glyph.dart';
import '../../ui/outpost_style.dart';
import '../models/profile_models.dart';
import '../widgets/profile_widgets.dart';

class ProfileHqScreen extends StatelessWidget {
  const ProfileHqScreen({
    required this.snapshot,
    required this.onRefresh,
    required this.onEditProfile,
    required this.onOpenCareer,
    required this.onOpenAnalytics,
    required this.onOpenMastery,
    required this.onOpenHistory,
    required this.onOpenRecords,
    required this.onOpenInsights,
    required this.onInspectHistory,
    required this.onPlayRecommended,
    this.achievementSnapshot,
    this.onOpenHonors,
    this.onOpenSettings,
    this.onOpenAccount,
    this.onOpenCollection,
    this.onOpenWallet,
    super.key,
  });

  final ProfileSnapshot snapshot;
  final Future<void> Function() onRefresh;
  final VoidCallback onEditProfile;
  final VoidCallback onOpenCareer;
  final VoidCallback onOpenAnalytics;
  final VoidCallback onOpenMastery;
  final VoidCallback onOpenHistory;
  final VoidCallback onOpenRecords;
  final VoidCallback onOpenInsights;
  final ValueChanged<GameHistoryEntry> onInspectHistory;
  final ValueChanged<PlayRecommendation> onPlayRecommended;
  final AchievementSnapshot? achievementSnapshot;
  final VoidCallback? onOpenHonors;
  final VoidCallback? onOpenSettings;
  final VoidCallback? onOpenAccount;
  final VoidCallback? onOpenCollection, onOpenWallet;

  @override
  Widget build(BuildContext context) {
    final lobby = snapshot.lobby;
    final player = lobby.player;
    final perf = snapshot.overallPerformance;
    final latest = snapshot.history.firstOrNull;
    final next = lobby.recommendation;

    return OutpostBackdrop(
      child: RefreshIndicator(
        onRefresh: onRefresh,
        color: OutpostColors.lime,
        backgroundColor: OutpostColors.ink,
        child: ListView(
          key: const ValueKey('profile-hq-list'),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            // Header
            Row(
              children: [
                const IconTile(Glyph.profile, GameColors.mint),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'TIDEGLASS OUTPOST',
                        style: outpostLabel(11, color: GameColors.mint),
                      ),
                      const OutpostTitle('Player Record'),
                    ],
                  ),
                ),
                IconButton(
                  key: const ValueKey('profile-edit-btn'),
                  tooltip: 'Edit profile',
                  onPressed: onEditProfile,
                  icon: const Icon(Icons.edit_outlined, color: GameColors.gold),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Cinematic HQ Identity Card
            OutpostFrame(
              padding: EdgeInsets.zero,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ProfileArtBackdrop(
                      player.profileBanner ?? hqHeroAsset,
                      shade: 0.80,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            ExplorerPortrait(
                              asset: player.avatarAsset,
                              frame: player.avatarFrame,
                              size: 72,
                              borderColor:
                                  player.avatarBorder ?? GameColors.gold,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    player.rank.toUpperCase(),
                                    style: outpostLabel(
                                      11,
                                      color: GameColors.gold,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    player.displayName,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: GameType.text(21, weight: 840),
                                  ),
                                  const SizedBox(height: 4),
                                  if (player.username case final username?)
                                    Text(
                                      '@$username',
                                      style: GameType.text(12, color: OutpostColors.mist),
                                    ),
                                  if (player.cosmeticTitle case final title?)
                                    Text(
                                      title,
                                      style: GameType.text(
                                        12,
                                        color: OutpostColors.lime,
                                      ),
                                    ),
                                  Text(
                                    'Level ${player.level} · ${compactNumber(player.totalXp)} XP · ★ ${lobby.totalStars}',
                                    style: GameType.text(
                                      13,
                                      color: OutpostColors.mist,
                                      weight: 650,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        AnimatedMeter(
                          value: player.xpProgress,
                          tint: OutpostColors.lime,
                          height: 6,
                          label: 'XP toward next level',
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${player.xpInLevel}/${player.xpTarget} XP to Level ${player.level + 1}',
                                style: GameType.text(
                                  12,
                                  color: OutpostColors.mist,
                                ),
                              ),
                            ),
                            TextButton(
                              key: const ValueKey('profile-customize-link'),
                              style: TextButton.styleFrom(
                                foregroundColor: OutpostColors.lime,
                              ),
                              onPressed: onEditProfile,
                              child: const Text('Customize'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Career Overview
            Container(
              decoration: outpostGlass(context),
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'CAREER OVERVIEW',
                    style: outpostLabel(11.5, color: GameColors.mint),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _OverviewTile(
                        'CAMPAIGN',
                        '${lobby.completedLevels}/${lobby.totalLevels}',
                        GameColors.mint,
                      ),
                      _OverviewTile(
                        'STARS',
                        '${lobby.totalStars}/${lobby.totalPossibleStars}',
                        GameColors.gold,
                      ),
                      _OverviewTile(
                        'SESSIONS',
                        '${perf.completedSessions}/${perf.totalSessions}',
                        const Color(0xFFA2DFFD),
                      ),
                      _OverviewTile(
                        'ACCURACY',
                        perf.overallAccuracy == null
                            ? '—'
                            : '${perf.overallAccuracy!.round()}%',
                        GameColors.orange,
                      ),
                      _OverviewTile(
                        'SPECIMENS',
                        '${snapshot.archive.discoveredCount}/${snapshot.archive.totalCount}',
                        GameColors.lavender,
                      ),
                      _OverviewTile(
                        'MASTERED',
                        '${snapshot.archive.masteredCount}',
                        GameColors.gold,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Latest Activity
            if (latest != null) ...[
              Text(
                'LATEST RECORDED MISSION',
                style: outpostLabel(11.5, color: GameColors.gold),
              ),
              const SizedBox(height: 8),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  key: const ValueKey('profile-latest-activity'),
                  borderRadius: BorderRadius.circular(15),
                  onTap: () => onInspectHistory(latest),
                  child: Ink(
                    decoration: outpostGlass(
                      context,
                      edge: GameColors.forMode(latest.mode)
                          .withValues(alpha: 0.45),
                    ),
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        IconTile(
                          modeGlyph(latest.mode),
                          GameColors.forMode(latest.mode),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${modeLabel(latest.mode)} · L${latest.levelNumber}',
                                style: outpostLabel(
                                  10.5,
                                  color: GameColors.forMode(latest.mode),
                                ),
                              ),
                              Text(
                                latest.levelTitle,
                                style: GameType.text(15, weight: 760),
                              ),
                              Text(
                                '${latest.completed ? 'Cleared' : 'Incomplete'} · ${compactNumber(latest.score)} pts · ★ ${latest.stars}',
                                style: GameType.text(
                                  12.5,
                                  color: OutpostColors.mist,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: OutpostColors.mist,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],

            // Recommended Next Mission
            if (next != null) ...[
              Container(
                decoration: outpostGlass(
                  context,
                  edge: GameColors.forMode(next.mode.game.mode)
                      .withValues(alpha: 0.45),
                ),
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'NEXT RECOMMENDED MISSION',
                            style: outpostLabel(
                              10.5,
                              color: GameColors.forMode(next.mode.game.mode),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${next.mode.game.name} · Level ${next.level.number}',
                            style: GameType.text(15, weight: 760),
                          ),
                          Text(
                            next.level.title,
                            style: GameType.text(
                              12.5,
                              color: OutpostColors.mist,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    GameAction(
                      next.replay ? 'Replay' : 'Play',
                      key: const ValueKey('profile-next-mission'),
                      branded: true,
                      tint: GameColors.forMode(next.mode.game.mode),
                      onPressed: () => onPlayRecommended(next),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Headquarters Sections
            Text(
              'HEADQUARTERS',
              style: outpostLabel(11.5, color: GameColors.mint),
            ),
            const SizedBox(height: 8),
            if (onOpenCollection case final open?)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _HqNavTile(
                  key: const ValueKey('hq-nav-collection'),
                  icon: Icons.inventory_2_outlined,
                  tint: OutpostColors.lime,
                  title: 'My Collection',
                  subtitle: 'Outfits, avatar borders, game themes and titles',
                  onTap: open,
                ),
              ),
            if (onOpenWallet case final open?)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _HqNavTile(
                  key: const ValueKey('hq-nav-wallet'),
                  icon: Icons.savings_outlined,
                  tint: GameColors.gold,
                  title: 'EcoCoins Wallet',
                  subtitle:
                      '${compactNumber(lobby.economy?.balance ?? 0)} available · Rewards and purchase history',
                  onTap: open,
                ),
              ),
            if (onOpenAccount case final VoidCallback openAccount) ...[
              _HqNavTile(
                key: const ValueKey('hq-nav-account'),
                icon: Icons.badge_outlined,
                tint: GameColors.mint,
                title: 'Account Management',
                subtitle: 'Expedition identity, local session, and onboarding',
                onTap: openAccount,
              ),
              const SizedBox(height: 8),
            ],
            if (onOpenHonors != null) ...[
              _HqNavTile(
                key: const ValueKey('hq-nav-honors'),
                icon: Icons.emoji_events_rounded,
                tint: GameColors.gold,
                title: 'Hall of Honors',
                subtitle: achievementSnapshot == null
                    ? 'Achievements, badges, trophies & rewards'
                    : '${achievementSnapshot!.unlockedCount}/${achievementSnapshot!.totalCount} unlocked (${achievementSnapshot!.completionPercent}%)'
                          '${achievementSnapshot!.featuredHonor != null ? ' · Featured: ${achievementSnapshot!.featuredHonor!.definition.title}' : ''}',
                onTap: onOpenHonors!,
              ),
              const SizedBox(height: 8),
            ],
            _HqNavTile(
              key: const ValueKey('hq-nav-career'),
              icon: Icons.route_rounded,
              tint: GameColors.mint,
              title: 'Career Progression',
              subtitle: 'XP milestones, stars, and all 3 campaign stations',
              onTap: onOpenCareer,
            ),
            const SizedBox(height: 8),
            _HqNavTile(
              key: const ValueKey('hq-nav-analytics'),
              icon: Icons.insights_rounded,
              tint: const Color(0xFFA2DFFD),
              title: 'Performance Analytics',
              subtitle: 'Score trends, accuracy, and time-period filters',
              onTap: onOpenAnalytics,
            ),
            const SizedBox(height: 8),
            _HqNavTile(
              key: const ValueKey('hq-nav-mastery'),
              icon: Icons.military_tech_outlined,
              tint: GameColors.orange,
              title: 'Station Mastery',
              subtitle: 'Sorting Depot, Living Maze & Field Lab breakdowns',
              onTap: onOpenMastery,
            ),
            const SizedBox(height: 8),
            _HqNavTile(
              key: const ValueKey('hq-nav-history'),
              icon: Icons.history_rounded,
              tint: GameColors.lavender,
              title: 'Game History',
              subtitle:
                  '${snapshot.history.length} recorded mission${snapshot.history.length == 1 ? '' : 's'} & read-only reports',
              onTap: onOpenHistory,
            ),
            const SizedBox(height: 8),
            _HqNavTile(
              key: const ValueKey('hq-nav-records'),
              icon: Icons.emoji_events_outlined,
              tint: GameColors.gold,
              title: 'Personal Records',
              subtitle:
                  'Highest scores, best accuracy, streaks & fastest clears',
              onTap: onOpenRecords,
            ),
            const SizedBox(height: 8),
            _HqNavTile(
              key: const ValueKey('hq-nav-insights'),
              icon: Icons.psychology_outlined,
              tint: GameColors.mint,
              title: 'Learning Insights',
              subtitle: 'Classification strengths, gaps & Eco Archive links',
              onTap: onOpenInsights,
            ),
            if (onOpenSettings != null) ...[
              const SizedBox(height: 8),
              _HqNavTile(
                key: const ValueKey('hq-nav-settings'),
                icon: Icons.tune_rounded,
                tint: OutpostColors.mist,
                title: 'Outpost Control Center',
                subtitle:
                    'Audio, graphics, accessibility, and application settings',
                onTap: onOpenSettings!,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _OverviewTile extends StatelessWidget {
  const _OverviewTile(this.label, this.value, this.tint);
  final String label;
  final String value;
  final Color tint;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 92),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: BoxDecoration(
      color: GameColors.deep.withValues(alpha: 0.6),
      borderRadius: BorderRadius.circular(11),
      border: Border.all(color: GameColors.edge.withValues(alpha: 0.7)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GameType.label(9.5)),
        const SizedBox(height: 3),
        Text(value, style: GameType.text(16, weight: 820, color: tint)),
      ],
    ),
  );
}

class _HqNavTile extends StatelessWidget {
  const _HqNavTile({
    required this.icon,
    required this.tint,
    required this.title,
    required this.subtitle,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final Color tint;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Ink(
        decoration: outpostGlass(context, edge: OutpostColors.metal),
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: tint.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: tint.withValues(alpha: 0.42)),
              ),
              child: Icon(icon, color: tint, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: GameType.text(15.5, weight: 760)),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GameType.text(
                      12.5,
                      color: GameColors.muted,
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: GameColors.muted),
          ],
        ),
      ),
    ),
  );
}

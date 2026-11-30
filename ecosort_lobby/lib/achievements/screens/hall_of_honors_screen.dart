import 'package:flutter/material.dart';

import '../../models/lobby_data.dart';
import '../../profile/widgets/profile_widgets.dart';
import '../../theme/game_theme.dart';
import '../../ui/outpost_style.dart';
import '../../ui/game_controls.dart';
import '../models/achievement_models.dart';
import '../services/achievement_evaluator.dart';
import '../widgets/honors_widgets.dart';

class HallOfHonorsScreen extends StatelessWidget {
  const HallOfHonorsScreen({
    required this.snapshot,
    required this.player,
    required this.onOpenCollection,
    required this.onOpenCategory,
    required this.onInspectAchievement,
    required this.onOpenTrophies,
    required this.onOpenRewards,
    required this.onAcknowledgeNew,
    super.key,
  });

  final AchievementSnapshot snapshot;
  final PlayerSummary player;
  final VoidCallback onOpenCollection;
  final ValueChanged<AchievementCategory> onOpenCategory;
  final ValueChanged<AchievementItemState> onInspectAchievement;
  final VoidCallback onOpenTrophies;
  final VoidCallback onOpenRewards;
  final VoidCallback onAcknowledgeNew;

  @override
  Widget build(BuildContext context) {
    final featured = snapshot.featuredHonor;
    final suggestedId = const AchievementEvaluator().selectSuggestedFeaturedId(
      snapshot.items,
    );
    final spotlight =
        featured ??
        snapshot.items.cast<AchievementItemState?>().firstWhere(
          (i) => i?.definition.id == suggestedId,
          orElse: () => null,
        );
    final recent = snapshot.recentlyUnlocked.take(3).toList();

    return Scaffold(
      backgroundColor: OutpostColors.ink,
      appBar: outpostAppBar(context, title: 'Hall of Honors'),
      body: OutpostBackdrop(
        child: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
            children: [
              if (snapshot.pendingSessions > 0)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    '${snapshot.pendingSessions} campaign results awaiting sync. Honor progress below is confirmed.',
                    style: GameType.text(13),
                  ),
                ),
              if (snapshot.items.isEmpty)
                const Text('No honors are currently available.'),
              // Cinematic Hall of Honors Hero
              OutpostFrame(
                accent: false,
                padding: EdgeInsets.zero,
                child: Stack(
                  children: [
                    const Positioned.fill(
                      child: ProfileArtBackdrop(
                        'assets/art/leaderboard/records_hall_hero.jpg',
                        shade: 0.84,
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: GameColors.gold.withValues(alpha: 0.48),
                        ),
                      ),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              ExplorerPortrait(
                                asset: player.avatarAsset,
                                size: 52,
                                borderColor: GameColors.gold,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'TIDEGLASS HALL OF HONORS',
                                      style: outpostLabel(
                                        10.5,
                                        color: GameColors.gold,
                                      ),
                                    ),
                                    Text(
                                      player.displayName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GameType.text(19, weight: 830),
                                    ),
                                    Text(
                                      'Honor every step toward environmental mastery.',
                                      style: GameType.text(
                                        12.5,
                                        color: GameColors.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: LinearProgressIndicator(
                                    value: snapshot.completionFraction,
                                    minHeight: 8,
                                    backgroundColor: GameColors.deep.withValues(
                                      alpha: 0.8,
                                    ),
                                    valueColor:
                                        const AlwaysStoppedAnimation<Color>(
                                          GameColors.gold,
                                        ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                '${snapshot.unlockedCount}/${snapshot.totalCount} (${snapshot.completionPercent}%)',
                                style: GameType.text(
                                  13,
                                  weight: 800,
                                  color: GameColors.gold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // New Unlocks / Historical Reconciliation Banner
              if (snapshot.newlyUnlockedIds.isNotEmpty) ...[
                Container(
                  key: const ValueKey('honors-new-banner'),
                  decoration: profileCardDecoration(
                    edge: GameColors.gold.withValues(alpha: 0.6),
                  ),
                  padding: const EdgeInsets.all(13),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.auto_awesome_rounded,
                        color: GameColors.gold,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${snapshot.newlyUnlockedIds.length} newly unlocked honor${snapshot.newlyUnlockedIds.length == 1 ? '' : 's'} awaiting inspection!',
                          style: GameType.text(13.5, weight: 740),
                        ),
                      ),
                      TextButton(
                        key: const ValueKey('honors-ack-btn'),
                        onPressed: onAcknowledgeNew,
                        child: const Text('Dismiss'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ] else if (snapshot.reconciledCount > 0) ...[
                Container(
                  key: const ValueKey('honors-reconciled-banner'),
                  decoration: profileCardDecoration(
                    edge: GameColors.mint.withValues(alpha: 0.45),
                  ),
                  padding: const EdgeInsets.all(13),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.verified_rounded,
                        color: GameColors.mint,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Your previous accomplishments have been recognized (${snapshot.reconciledCount} honor${snapshot.reconciledCount == 1 ? '' : 's'}).',
                          style: GameType.text(13, color: GameColors.ink),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // Collection Overview KPIs
              Container(
                decoration: profileCardDecoration(),
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'COLLECTION OVERVIEW',
                      style: outpostLabel(11, color: GameColors.mint),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 14,
                      runSpacing: 10,
                      children: [
                        _StatPill(
                          'UNLOCKED',
                          '${snapshot.unlockedCount}/${snapshot.totalCount}',
                          GameColors.mint,
                        ),
                        _StatPill(
                          'IN PROGRESS',
                          '${snapshot.inProgressCount}',
                          const Color(0xFFA2DFFD),
                        ),
                        _StatPill(
                          'CLAIMABLE',
                          '${snapshot.claimableCount}',
                          GameColors.gold,
                        ),
                        _StatPill(
                          'CLAIMED',
                          '${snapshot.claimedCount}',
                          GameColors.mint,
                        ),
                        _StatPill(
                          'TROPHIES',
                          '${snapshot.trophiesEarned}/${snapshot.trophiesTotal}',
                          GameColors.gold,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Action Shortcuts: Collection, Trophies, Rewards
              Row(
                children: [
                  Expanded(
                    child: GameAction(
                      'All (${snapshot.totalCount})',
                      key: const ValueKey('honors-open-collection'),
                      onPressed: onOpenCollection,
                      branded: true,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: GameAction(
                      'Trophies (${snapshot.trophiesEarned}/${snapshot.trophiesTotal})',
                      key: const ValueKey('honors-open-trophies'),
                      tint: GameColors.gold,
                      onPressed: onOpenTrophies,
                      branded: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  key: const ValueKey('honors-open-rewards'),
                  onPressed: onOpenRewards,
                  icon: Icon(
                    Icons.card_giftcard_rounded,
                    color: snapshot.claimableCount > 0
                        ? GameColors.gold
                        : GameColors.mint,
                  ),
                  label: Text(
                    snapshot.claimableCount > 0
                        ? 'Reward Collection · ${snapshot.claimableCount} Claimable'
                        : 'Reward Collection (${snapshot.claimedCount} Claimed)',
                    style: GameType.text(14, weight: 740),
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    side: BorderSide(
                      color: snapshot.claimableCount > 0
                          ? GameColors.gold
                          : GameColors.edge,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Featured / Spotlight Honor
              if (spotlight != null) ...[
                Text(
                  featured != null ? 'FEATURED HONOR' : 'SPOTLIGHT ACHIEVEMENT',
                  style: outpostLabel(11.5, color: GameColors.gold),
                ),
                const SizedBox(height: 8),
                AchievementProgressCard(
                  item: spotlight,
                  isFeatured: featured != null,
                  onTap: () => onInspectAchievement(spotlight),
                ),
                const SizedBox(height: 16),
              ],

              // Recently Unlocked Honors
              Text(
                'RECENTLY UNLOCKED HONORS',
                style: outpostLabel(11.5, color: GameColors.mint),
              ),
              const SizedBox(height: 8),
              if (recent.isEmpty)
                Container(
                  decoration: profileCardDecoration(),
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    'Complete your first mission in Sorting Depot, Living Maze, or Field Laboratory to earn your first honor.',
                    style: GameType.text(13.5, color: GameColors.muted),
                  ),
                )
              else
                for (final item in recent) ...[
                  AchievementProgressCard(
                    item: item,
                    isFeatured: item.definition.id == snapshot.featuredHonorId,
                    onTap: () => onInspectAchievement(item),
                  ),
                  const SizedBox(height: 8),
                ],
              const SizedBox(height: 8),

              // Categories
              Text(
                'HONOR CATEGORIES',
                style: outpostLabel(11.5, color: GameColors.mint),
              ),
              const SizedBox(height: 8),
              for (final category in AchievementCategory.values) ...[
                _CategoryBannerTile(
                  category: category,
                  items: snapshot.items
                      .where((i) => i.definition.category == category)
                      .toList(),
                  onTap: () => onOpenCategory(category),
                ),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill(this.label, this.value, this.color);

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 88,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: outpostLabel(9.5, color: color)),
          const SizedBox(height: 2),
          Text(value, style: GameType.text(16, weight: 820)),
        ],
      ),
    );
  }
}

class _CategoryBannerTile extends StatelessWidget {
  const _CategoryBannerTile({
    required this.category,
    required this.items,
    required this.onTap,
  });

  final AchievementCategory category;
  final List<AchievementItemState> items;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final unlocked = items.where((i) => i.isUnlocked).length;
    final total = items.length;
    final fraction = total == 0 ? 0.0 : (unlocked / total).clamp(0.0, 1.0);
    final tint = category.mode != null
        ? GameColors.forMode(category.mode!)
        : GameColors.gold;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: ValueKey('honors-cat-${category.id}'),
        borderRadius: BorderRadius.circular(15),
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: Stack(
            children: [
              Positioned.fill(
                child: ProfileArtBackdrop(category.artAsset, shade: 0.82),
              ),
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: tint.withValues(alpha: 0.45)),
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      GameColors.deep.withValues(alpha: 0.72),
                      GameColors.deep.withValues(alpha: 0.25),
                    ],
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(13, 12, 13, 11),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 3.5,
                          height: 36,
                          decoration: BoxDecoration(
                            color: tint,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                category.title,
                                style: GameType.text(15.5, weight: 800),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                category.subtitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: GameType.text(
                                  12,
                                  color: GameColors.ink.withValues(alpha: 0.82),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '$unlocked/$total',
                              style: GameType.text(
                                15,
                                weight: 820,
                                color: tint,
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: GameColors.muted,
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 9),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: fraction,
                        minHeight: 4.5,
                        backgroundColor: GameColors.deep.withValues(
                          alpha: 0.75,
                        ),
                        valueColor: AlwaysStoppedAnimation<Color>(tint),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

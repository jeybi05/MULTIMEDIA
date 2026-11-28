import 'package:flutter/material.dart';

import '../../profile/widgets/profile_widgets.dart';
import '../../theme/game_theme.dart';
import '../../ui/outpost_style.dart';
import '../models/achievement_models.dart';
import '../widgets/honors_widgets.dart';

class TrophyGalleryScreen extends StatelessWidget {
  const TrophyGalleryScreen({
    required this.snapshot,
    required this.onInspectTrophy,
    super.key,
  });

  final AchievementSnapshot snapshot;
  final ValueChanged<AchievementItemState> onInspectTrophy;

  @override
  Widget build(BuildContext context) {
    final trophies = snapshot.trophies;

    return Scaffold(
      backgroundColor: OutpostColors.ink,
      appBar: outpostAppBar(context, title: 'Trophy Gallery'),
      body: OutpostBackdrop(
        child: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Stack(
                  children: [
                    const Positioned.fill(
                      child: ProfileArtBackdrop(
                        'assets/art/leaderboard/champions_podium_bg.jpg',
                        shade: 0.88,
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: GameColors.gold.withValues(alpha: 0.48),
                        ),
                      ),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'MAJOR ACCOMPLISHMENTS',
                            style: outpostLabel(10.5, color: GameColors.gold),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${snapshot.trophiesEarned} of ${snapshot.trophiesTotal} Trophies Earned',
                            style: GameType.text(20, weight: 830),
                          ),
                          Text(
                            'Trophies commemorate full station mastery, complete specimen discovery, and legendary honors.',
                            style: GameType.text(12.5, color: GameColors.muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: trophies.length,
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 200,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 0.74,
                ),
                itemBuilder: (_, index) {
                  final trophy = trophies[index];
                  final unlocked = trophy.isUnlocked;
                  final isFeatured =
                      trophy.definition.id == snapshot.featuredHonorId;
                  return Material(
                    color: Colors.transparent,
                    child: InkWell(
                      key: ValueKey('trophy-card-${trophy.definition.id}'),
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => onInspectTrophy(trophy),
                      child: Ink(
                        decoration: profileCardDecoration(
                          edge: unlocked
                              ? GameColors.gold.withValues(alpha: 0.6)
                              : GameColors.edge,
                        ),
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AchievementMedallion(
                              definition: trophy.definition,
                              unlocked: unlocked,
                              size: 68,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              trophy.definition.title,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: GameType.text(14, weight: 780),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isFeatured
                                  ? 'FEATURED'
                                  : (unlocked
                                        ? (trophy.isNewlyUnlocked
                                              ? 'NEWLY EARNED'
                                              : 'EARNED')
                                        : '${trophy.current}/${trophy.target}'),
                              style: outpostLabel(
                                10,
                                color: unlocked
                                    ? GameColors.gold
                                    : GameColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

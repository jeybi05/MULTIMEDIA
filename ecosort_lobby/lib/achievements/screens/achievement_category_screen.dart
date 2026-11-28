import 'package:flutter/material.dart';

import '../../profile/widgets/profile_widgets.dart';
import '../../theme/game_theme.dart';
import '../../ui/outpost_style.dart';
import '../../ui/game_controls.dart';
import '../models/achievement_models.dart';
import '../widgets/honors_widgets.dart';

class AchievementCategoryScreen extends StatelessWidget {
  const AchievementCategoryScreen({
    required this.category,
    required this.snapshot,
    required this.onInspectAchievement,
    required this.onContinueCategory,
    super.key,
  });

  final AchievementCategory category;
  final AchievementSnapshot snapshot;
  final ValueChanged<AchievementItemState> onInspectAchievement;
  final VoidCallback onContinueCategory;

  @override
  Widget build(BuildContext context) {
    final items = snapshot.items
        .where((i) => i.definition.category == category)
        .toList();
    final unlocked = items.where((i) => i.isUnlocked).length;
    final pct = items.isEmpty ? 0 : ((unlocked * 100.0) / items.length).round();
    final tint = category.mode != null
        ? GameColors.forMode(category.mode!)
        : GameColors.gold;

    return Scaffold(
      backgroundColor: OutpostColors.ink,
      appBar: outpostAppBar(context, title: category.title),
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
                    Positioned.fill(
                      child: ProfileArtBackdrop(category.artAsset, shade: 0.84),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: tint.withValues(alpha: 0.48)),
                      ),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'CATEGORY PROGRESS · $unlocked/${items.length} ($pct%)',
                            style: outpostLabel(10.5, color: tint),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            category.title,
                            style: GameType.text(21, weight: 830),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            category.subtitle,
                            style: GameType.text(
                              13,
                              color: GameColors.ink.withValues(alpha: 0.84),
                            ),
                          ),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: items.isEmpty
                                  ? 0
                                  : (unlocked / items.length).clamp(0.0, 1.0),
                              minHeight: 6,
                              backgroundColor: GameColors.deep.withValues(
                                alpha: 0.78,
                              ),
                              valueColor: AlwaysStoppedAnimation<Color>(tint),
                            ),
                          ),
                          const SizedBox(height: 12),
                          GameAction(
                            _actionLabel(category),
                            key: const ValueKey('honors-cat-continue'),
                            tint: tint,
                            onPressed: onContinueCategory,
                            branded: true,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              for (final item in items) ...[
                AchievementProgressCard(
                  item: item,
                  isFeatured: item.definition.id == snapshot.featuredHonorId,
                  onTap: () => onInspectAchievement(item),
                ),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _actionLabel(AchievementCategory cat) => switch (cat) {
    AchievementCategory.catcher => 'Open Sorting Depot',
    AchievementCategory.maze => 'Open Living Maze',
    AchievementCategory.quiz => 'Open Field Laboratory',
    AchievementCategory.archive ||
    AchievementCategory.mastery => 'Open Eco Archive',
    _ => 'Open Games Hub',
  };
}

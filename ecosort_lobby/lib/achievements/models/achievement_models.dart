import '../../models/lobby_data.dart';

const int currentAchievementCatalogVersion = 1;

enum AchievementCategory {
  journey(
    id: 'journey',
    title: "Explorer's Journey",
    subtitle:
        'Campaign progression and star milestones across Tideglass Outpost',
    artAsset: 'assets/art/profile/hq_hero.jpg',
  ),
  catcher(
    id: 'catcher',
    title: 'Sorting Depot',
    subtitle: 'Precision, combos, and speed at the Waste Catcher conveyor',
    artAsset: 'assets/art/stations/catcher.webp',
    mode: GameMode.catcher,
  ),
  maze(
    id: 'maze',
    title: 'Living Maze',
    subtitle: 'Clean material routing across all five botanical bays',
    artAsset: 'assets/art/maze/living-maze.jpg',
    mode: GameMode.maze,
  ),
  quiz(
    id: 'quiz',
    title: 'Field Laboratory',
    subtitle: 'Environmental reasoning across all six Eco Quiz disciplines',
    artAsset: 'assets/art/quiz/laboratory.jpg',
    mode: GameMode.quiz,
  ),
  archive(
    id: 'archive',
    title: 'Eco Archive',
    subtitle: 'Specimen discovery and mastery from real sorting evidence',
    artAsset: 'assets/art/guide/archive_hero.jpg',
  ),
  mastery(
    id: 'mastery',
    title: 'Environmental Mastery',
    subtitle: 'Sustained 80%+ classification accuracy across core streams',
    artAsset: 'assets/art/guide/specimen_pedestal.jpg',
  ),
  dedication(
    id: 'dedication',
    title: 'Dedication',
    subtitle: 'Consistent completed expeditions across all stations',
    artAsset: 'assets/art/leaderboard/records_hall_hero.jpg',
  ),
  legendary(
    id: 'legendary',
    title: 'Legendary Honors',
    subtitle: 'Pinnacle trophies uniting campaign, archive, and mastery',
    artAsset: 'assets/art/leaderboard/champions_podium_bg.jpg',
  );

  const AchievementCategory({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.artAsset,
    this.mode,
  });

  final String id;
  final String title;
  final String subtitle;
  final String artAsset;
  final GameMode? mode;
}

enum AchievementRarity {
  common(id: 'common', label: 'Common', rank: 1),
  rare(id: 'rare', label: 'Rare', rank: 2),
  epic(id: 'epic', label: 'Epic', rank: 3),
  legendary(id: 'legendary', label: 'Legendary', rank: 4);

  const AchievementRarity({
    required this.id,
    required this.label,
    required this.rank,
  });

  final String id;
  final String label;
  final int rank;
}

enum AchievementLifecycle {
  locked('Locked'),
  inProgress('In Progress'),
  unlocked('Unlocked'),
  rewardAvailable('Reward Available'),
  rewardClaimed('Reward Claimed');

  const AchievementLifecycle(this.label);
  final String label;

  bool get isUnlocked =>
      this == AchievementLifecycle.unlocked ||
      this == AchievementLifecycle.rewardAvailable ||
      this == AchievementLifecycle.rewardClaimed;
}

enum AchievementRewardType {
  title('Explorer Title'),
  seal('Honor Seal'),
  trophy('Major Trophy');

  const AchievementRewardType(this.label);
  final String label;
}

class AchievementReward {
  const AchievementReward({
    required this.id,
    required this.title,
    required this.description,
    required this.type,
  });

  final String id;
  final String title;
  final String description;
  final AchievementRewardType type;
}

enum AchievementRequirementType {
  campaignLevelsCompleted,
  campaignStarsEarned,
  modeLevelsCompleted,
  catcherCorrectActions,
  catcherPerfectRun,
  catcherBestCombo,
  mazeCorrectDeliveries,
  mazeCleanRun,
  mazeAllMaterials,
  quizCorrectOutcomes,
  quizPerfectRun,
  quizAllQuestionTypes,
  archiveDiscovered,
  archiveMastered,
  classificationMastery,
  completedSessions,
  allStationsCompleted,
  allCampaignStars,
  outpostLegend,
}

class AchievementDefinition {
  const AchievementDefinition({
    required this.id,
    required this.title,
    required this.description,
    required this.requirementText,
    required this.category,
    required this.rarity,
    required this.requirementType,
    required this.target,
    required this.iconKey,
    this.isTrophy = false,
    this.secondaryParam,
    this.reward,
    this.rewardCoins,
    this.catalogVersion = currentAchievementCatalogVersion,
  });

  final String id;
  final String title;
  final String description;
  final String requirementText;
  final AchievementCategory category;
  final AchievementRarity rarity;
  final AchievementRequirementType requirementType;
  final int target;
  final String iconKey;
  final bool isTrophy;
  final String? secondaryParam;
  final AchievementReward? reward;
  final int? rewardCoins;
  final int catalogVersion;
}

class AchievementConditionProgress {
  const AchievementConditionProgress({
    required this.label,
    required this.current,
    required this.target,
  });

  final String label;
  final int current;
  final int target;

  bool get satisfied => current >= target;
}

class AchievementUnlockRecord {
  const AchievementUnlockRecord({
    required this.achievementId,
    required this.unlockedAt,
    required this.recognizedFromHistory,
    this.catalogVersion = currentAchievementCatalogVersion,
  });

  factory AchievementUnlockRecord.fromJson(Map<String, dynamic> json) {
    return AchievementUnlockRecord(
      achievementId: json['achievementId'] as String,
      unlockedAt: DateTime.parse(json['unlockedAt'] as String),
      recognizedFromHistory: json['recognizedFromHistory'] == true,
      catalogVersion: (json['catalogVersion'] as int?) ?? 1,
    );
  }

  final String achievementId;
  final DateTime unlockedAt;
  final bool recognizedFromHistory;
  final int catalogVersion;

  Map<String, Object?> toJson() => {
    'achievementId': achievementId,
    'unlockedAt': unlockedAt.toUtc().toIso8601String(),
    'recognizedFromHistory': recognizedFromHistory,
    'catalogVersion': catalogVersion,
  };
}

class RewardClaimRecord {
  const RewardClaimRecord({
    required this.rewardId,
    required this.achievementId,
    required this.claimedAt,
  });

  factory RewardClaimRecord.fromJson(Map<String, dynamic> json) {
    return RewardClaimRecord(
      rewardId: json['rewardId'] as String,
      achievementId: json['achievementId'] as String,
      claimedAt: DateTime.parse(json['claimedAt'] as String),
    );
  }

  final String rewardId;
  final String achievementId;
  final DateTime claimedAt;

  Map<String, Object?> toJson() => {
    'rewardId': rewardId,
    'achievementId': achievementId,
    'claimedAt': claimedAt.toUtc().toIso8601String(),
  };
}

class AchievementItemState {
  const AchievementItemState({
    required this.definition,
    required this.current,
    required this.target,
    required this.lifecycle,
    required this.conditions,
    this.unlockRecord,
    this.claimRecord,
    this.isNewlyUnlocked = false,
  });

  final AchievementDefinition definition;
  final int current;
  final int target;
  final AchievementLifecycle lifecycle;
  final List<AchievementConditionProgress> conditions;
  final AchievementUnlockRecord? unlockRecord;
  final RewardClaimRecord? claimRecord;
  final bool isNewlyUnlocked;

  bool get isUnlocked => lifecycle.isUnlocked;
  bool get hasClaimableReward =>
      lifecycle == AchievementLifecycle.rewardAvailable;
  bool get hasClaimedReward => lifecycle == AchievementLifecycle.rewardClaimed;
  double get fraction => target <= 0 ? 0.0 : (current / target).clamp(0.0, 1.0);
  int get percent => (fraction * 100).round();
}

enum AchievementStateFilter {
  all('All'),
  inProgress('In Progress'),
  unlocked('Unlocked'),
  claimable('Claimable'),
  claimed('Claimed');

  const AchievementStateFilter(this.label);
  final String label;
}

enum AchievementSort {
  recommended('Recommended'),
  closest('Closest'),
  recent('Recently Unlocked'),
  rarity('Rarity'),
  alphabetical('A–Z');

  const AchievementSort(this.label);
  final String label;
}

class AchievementSnapshot {
  const AchievementSnapshot({
    required this.items,
    required this.featuredHonorId,
    required this.newlyUnlockedIds,
    required this.reconciledCount,
    this.pendingSessions = 0,
  });

  final List<AchievementItemState> items;
  final String? featuredHonorId;
  final List<String> newlyUnlockedIds;
  final int reconciledCount;
  final int pendingSessions;

  int get totalCount => items.length;
  int get unlockedCount => items.where((i) => i.isUnlocked).length;
  int get inProgressCount =>
      items.where((i) => i.lifecycle == AchievementLifecycle.inProgress).length;
  int get claimableCount => items.where((i) => i.hasClaimableReward).length;
  int get claimedCount => items.where((i) => i.hasClaimedReward).length;
  int get trophiesTotal => items.where((i) => i.definition.isTrophy).length;
  int get trophiesEarned =>
      items.where((i) => i.definition.isTrophy && i.isUnlocked).length;

  double get completionFraction =>
      totalCount == 0 ? 0.0 : unlockedCount / totalCount;
  int get completionPercent => (completionFraction * 100).round();

  int get badgeCount => newlyUnlockedIds.length + claimableCount;

  AchievementItemState? get featuredHonor {
    if (featuredHonorId == null) return null;
    for (final item in items) {
      if (item.definition.id == featuredHonorId && item.isUnlocked) {
        return item;
      }
    }
    return null;
  }

  List<AchievementItemState> get trophies => [
    for (final item in items)
      if (item.definition.isTrophy) item,
  ];

  List<AchievementItemState> get recentlyUnlocked {
    final unlocked =
        [
          for (final item in items)
            if (item.isUnlocked && item.unlockRecord != null) item,
        ]..sort(
          (a, b) =>
              b.unlockRecord!.unlockedAt.compareTo(a.unlockRecord!.unlockedAt),
        );
    return unlocked;
  }
}

import '../../data/local_sorting_progress.dart';
import '../models/achievement_models.dart';
import 'achievement_catalog.dart';
import 'achievement_repository.dart';

final class SharedAchievementRepository implements AchievementRepository {
  SharedAchievementRepository(this.progress);

  final LocalSortingProgress progress;
  String get _player => progress.ecoPlayer!;
  final _claims = <String>{};

  @override
  Future<AchievementSnapshot> loadAchievements() async {
    final data = await progress.progressRewardsGateway!.honors(_player);
    final items = <AchievementItemState>[];
    for (final row in (data['items'] as List).cast<Map<String, dynamic>>()) {
      final id = row['id'] as String;
      final bundled = achievementById(id);
      if (bundled == null) continue;
      final current = row['current'] as int;
      final target = row['target'] as int;
      final revision = row['revision'] as int;
      final unlockedAt = DateTime.tryParse(row['unlockedAt']?.toString() ?? '');
      final claimedAt = DateTime.tryParse(row['claimedAt']?.toString() ?? '');
      final reward = bundled.reward;
      final isNew = unlockedAt != null && row['acknowledged'] != true;
      final requirement = target == bundled.target
          ? bundled.requirementText
          : '${bundled.requirementText} · Updated target $target';
      items.add(
        AchievementItemState(
          definition: AchievementDefinition(
            id: id,
            title: row['title'] as String,
            description: row['description'] as String,
            requirementText: requirement,
            category: bundled.category,
            rarity: bundled.rarity,
            requirementType: bundled.requirementType,
            target: target,
            iconKey: bundled.iconKey,
            isTrophy: bundled.isTrophy,
            secondaryParam: bundled.secondaryParam,
            reward: reward,
            catalogVersion: revision,
            rewardCoins: row['coins'] as int,
          ),
          current: current,
          target: target,
          lifecycle: unlockedAt == null
              ? (current > 0
                    ? AchievementLifecycle.inProgress
                    : AchievementLifecycle.locked)
              : reward == null
              ? AchievementLifecycle.unlocked
              : claimedAt == null
              ? AchievementLifecycle.rewardAvailable
              : AchievementLifecycle.rewardClaimed,
          conditions: [
            AchievementConditionProgress(
              label: requirement,
              current: current,
              target: target,
            ),
          ],
          unlockRecord: unlockedAt == null
              ? null
              : AchievementUnlockRecord(
                  achievementId: id,
                  unlockedAt: unlockedAt,
                  recognizedFromHistory: false,
                  catalogVersion: revision,
                ),
          claimRecord: reward == null || claimedAt == null
              ? null
              : RewardClaimRecord(
                  rewardId: reward.id,
                  achievementId: id,
                  claimedAt: claimedAt,
                ),
          isNewlyUnlocked: isNew,
        ),
      );
    }
    return AchievementSnapshot(
      items: items,
      featuredHonorId: data['featured'] as String?,
      newlyUnlockedIds: [
        for (final item in items)
          if (item.isNewlyUnlocked) item.definition.id,
      ],
      reconciledCount: 0,
      pendingSessions: (await progress.campaignSyncState()).pending.length,
    );
  }

  @override
  Future<AchievementSnapshot> claimReward(String achievementId) async {
    if (!_claims.add(achievementId)) return loadAchievements();
    try {
      final snapshot = await loadAchievements();
      final item = snapshot.items
          .where((item) => item.definition.id == achievementId)
          .firstOrNull;
      if (item == null || !item.hasClaimableReward) return snapshot;
      final result = await progress.progressRewardsGateway!.claim(
        _player,
        'achievement',
        achievementId,
        item.definition.catalogVersion,
      );
      if (result != 'success' && result != 'alreadyClaimed') {
        throw StateError('Reward no longer available.');
      }
      try {
        await progress.refreshEco();
      } on Exception {
        // The reward is already recorded in the shared wallet.
      }
      return await loadAchievements();
    } finally {
      _claims.remove(achievementId);
    }
  }

  @override
  Future<AchievementSnapshot> setFeaturedHonor(String? achievementId) async {
    await progress.progressRewardsGateway!.feature(_player, achievementId);
    return loadAchievements();
  }

  @override
  Future<AchievementSnapshot> acknowledgeNotifications(List<String> ids) async {
    if (ids.isNotEmpty) {
      await progress.progressRewardsGateway!.acknowledge(_player, ids);
    }
    return loadAchievements();
  }
}

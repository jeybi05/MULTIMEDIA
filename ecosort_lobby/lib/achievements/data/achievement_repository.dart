import '../../data/lobby_repository.dart';
import '../../data/local_sorting_progress.dart';
import '../../guide/data/archive_repository.dart';
import '../data/achievement_catalog.dart';
import '../models/achievement_models.dart';
import '../services/achievement_evaluator.dart';

abstract interface class AchievementRepository {
  Future<AchievementSnapshot> loadAchievements();
  Future<AchievementSnapshot> claimReward(String achievementId);
  Future<AchievementSnapshot> setFeaturedHonor(String? achievementId);
  Future<AchievementSnapshot> acknowledgeNotifications(List<String> ids);
}

final class LocalAchievementRepository implements AchievementRepository {
  LocalAchievementRepository({
    required this.lobbyRepository,
    required this.archiveRepository,
    this.progress,
    this.evaluator = const AchievementEvaluator(),
    DateTime Function()? nowUtc,
  }) : _nowUtc = nowUtc ?? (() => DateTime.now().toUtc());

  final LobbyRepository lobbyRepository;
  final EcoArchiveRepository archiveRepository;
  final LocalSortingProgress? progress;
  final AchievementEvaluator evaluator;
  final DateTime Function() _nowUtc;

  final Set<String> _inFlightClaims = <String>{};
  final Map<String, AchievementUnlockRecord> _memoryUnlocks = {};
  final Map<String, RewardClaimRecord> _memoryClaims = {};
  final Set<String> _memoryAcknowledged = {};
  String? _memoryFeaturedId;

  @override
  Future<AchievementSnapshot> loadAchievements() async {
    final lobby = await lobbyRepository.loadLobby();
    final archive = await archiveRepository.loadArchive();
    final receipts = await progress?.read() ?? const <SortingReceipt>[];
    final evidence = evaluator.extractEvidence(
      lobby: lobby,
      archive: archive,
      receipts: receipts,
    );

    final stored = await progress?.readAchievementEnvelope();
    final unlocksById = <String, AchievementUnlockRecord>{..._memoryUnlocks};
    final claimsByRewardId = <String, RewardClaimRecord>{..._memoryClaims};
    final acknowledged = <String>{..._memoryAcknowledged};
    String? featuredId = _memoryFeaturedId;
    var storedVersion = 0;

    if (stored != null) {
      for (final raw
          in (stored['achievementUnlocks'] as List<dynamic>?) ?? const []) {
        if (raw is Map<String, dynamic>) {
          try {
            final rec = AchievementUnlockRecord.fromJson(raw);
            unlocksById[rec.achievementId] = rec;
          } catch (_) {}
        }
      }
      for (final raw in (stored['rewardClaims'] as List<dynamic>?) ?? const []) {
        if (raw is Map<String, dynamic>) {
          try {
            final rec = RewardClaimRecord.fromJson(raw);
            claimsByRewardId[rec.rewardId] = rec;
          } catch (_) {}
        }
      }
      for (final id
          in (stored['acknowledgedAchievementNotifications']
                  as List<dynamic>?) ??
              const []) {
        if (id is String) acknowledged.add(id);
      }
      featuredId = stored['featuredHonorId'] as String?;
      storedVersion = (stored['achievementCatalogVersion'] as int?) ?? 0;
    }

    final isInitialReconciliation =
        unlocksById.isEmpty && storedVersion == 0;
    final now = _nowUtc();
    final newUnlocks = <AchievementUnlockRecord>[];
    var reconciledCount = 0;

    for (final def in achievementCatalog) {
      final existing = unlocksById[def.id];
      final eval = evaluator.evaluateDefinition(def, evidence);
      if (existing == null && eval.satisfied) {
        final record = AchievementUnlockRecord(
          achievementId: def.id,
          unlockedAt: now,
          recognizedFromHistory: isInitialReconciliation,
          catalogVersion: currentAchievementCatalogVersion,
        );
        unlocksById[def.id] = record;
        _memoryUnlocks[def.id] = record;
        newUnlocks.add(record);
        if (isInitialReconciliation) {
          reconciledCount++;
          acknowledged.add(def.id);
          _memoryAcknowledged.add(def.id);
        }
      }
    }

    if (newUnlocks.isNotEmpty || storedVersion < currentAchievementCatalogVersion) {
      await progress?.saveAchievementUnlocks(
        [for (final u in newUnlocks) u.toJson()],
        catalogVersion: currentAchievementCatalogVersion,
      );
      if (isInitialReconciliation && newUnlocks.isNotEmpty) {
        await progress?.acknowledgeAchievementNotifications([
          for (final u in newUnlocks) u.achievementId,
        ]);
      }
    }

    final items = <AchievementItemState>[];
    final newlyUnlockedIds = <String>[];

    for (final def in achievementCatalog) {
      final eval = evaluator.evaluateDefinition(def, evidence);
      final unlock = unlocksById[def.id];
      final reward = def.reward;
      final claim = reward == null ? null : claimsByRewardId[reward.id];
      final isUnlocked = unlock != null;
      final isNew =
          isUnlocked &&
          !unlock.recognizedFromHistory &&
          !acknowledged.contains(def.id);
      if (isNew) newlyUnlockedIds.add(def.id);

      final AchievementLifecycle lifecycle;
      if (isUnlocked) {
        if (reward == null) {
          lifecycle = AchievementLifecycle.unlocked;
        } else if (claim != null) {
          lifecycle = AchievementLifecycle.rewardClaimed;
        } else {
          lifecycle = AchievementLifecycle.rewardAvailable;
        }
      } else if (eval.current > 0) {
        lifecycle = AchievementLifecycle.inProgress;
      } else {
        lifecycle = AchievementLifecycle.locked;
      }

      items.add(
        AchievementItemState(
          definition: def,
          current: isUnlocked ? def.target : eval.current,
          target: def.target,
          lifecycle: lifecycle,
          conditions: eval.conditions,
          unlockRecord: unlock,
          claimRecord: claim,
          isNewlyUnlocked: isNew,
        ),
      );
    }

    // Validate featured honor still points to an unlocked item
    final validFeatured =
        featuredId != null &&
            items.any(
              (i) => i.definition.id == featuredId && i.isUnlocked,
            )
        ? featuredId
        : null;

    return AchievementSnapshot(
      items: items,
      featuredHonorId: validFeatured,
      newlyUnlockedIds: newlyUnlockedIds,
      reconciledCount: reconciledCount,
    );
  }

  @override
  Future<AchievementSnapshot> claimReward(String achievementId) async {
    if (_inFlightClaims.contains(achievementId)) {
      return await loadAchievements();
    }
    _inFlightClaims.add(achievementId);
    try {
      final snapshot = await loadAchievements();
      final item = snapshot.items.cast<AchievementItemState?>().firstWhere(
        (i) => i?.definition.id == achievementId,
        orElse: () => null,
      );
      if (item == null || !item.isUnlocked) {
        throw StateError('Achievement is not unlocked.');
      }
      final reward = item.definition.reward;
      if (reward == null) {
        throw StateError('Achievement has no claimable reward.');
      }
      if (item.hasClaimedReward) {
        return snapshot;
      }
      final now = _nowUtc();
      if (progress != null) {
        await progress!.claimAchievementReward(
          rewardId: reward.id,
          achievementId: achievementId,
          claimedAt: now,
        );
      }
      _memoryClaims[reward.id] = RewardClaimRecord(
        rewardId: reward.id,
        achievementId: achievementId,
        claimedAt: now,
      );
      return await loadAchievements();
    } finally {
      _inFlightClaims.remove(achievementId);
    }
  }

  @override
  Future<AchievementSnapshot> setFeaturedHonor(String? achievementId) async {
    if (achievementId != null) {
      final snapshot = await loadAchievements();
      final unlocked = snapshot.items.any(
        (i) => i.definition.id == achievementId && i.isUnlocked,
      );
      if (!unlocked) {
        throw StateError('Only unlocked achievements can be featured.');
      }
    }
    _memoryFeaturedId = achievementId;
    await progress?.saveFeaturedHonorId(achievementId);
    return loadAchievements();
  }

  @override
  Future<AchievementSnapshot> acknowledgeNotifications(List<String> ids) async {
    _memoryAcknowledged.addAll(ids);
    await progress?.acknowledgeAchievementNotifications(ids);
    return loadAchievements();
  }
}

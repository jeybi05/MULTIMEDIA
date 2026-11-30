import 'dart:convert';

import 'package:ecosort/data/local_sorting_progress.dart';
import 'package:ecosort/economy/economy_account.dart';
import 'package:ecosort/economy/cosmetic_catalog.dart';
import 'package:ecosort/economy/eco_store.dart';
import 'package:ecosort/economy/eco_gateway.dart';
import 'package:ecosort/economy/daily_challenges.dart';
import 'package:ecosort/economy/player_progression.dart';
import 'package:ecosort/economy/reward_policy.dart';
import 'package:ecosort/models/sorting_result.dart';
import 'package:flutter_test/flutter_test.dart';

class EconomyTestStorage implements SortingProgressStorage {
  String? value;
  bool rejectWrite = false;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String value) async {
    if (rejectWrite) throw StateError('Storage unavailable');
    this.value = value;
  }
}

final testTime = DateTime.utc(2026, 11, 28, 10);

class _ConfirmedWallet implements EcoGateway {
  final account = EcoAccount('shared-player');
  bool offline = false;

  @override
  Future<Map<String, dynamic>> read(String player) async {
    expect(player, account.playerId);
    if (offline) throw StateError('offline');
    return {
      ...jsonDecode(jsonEncode(account.toJson())) as Map<String, dynamic>,
      'balance': account.balance,
      'level': 1,
      'catalog': [
        {
          'id': 'bins-nature',
          'category': 'catcherBinSkin',
          'name': 'Published bin set',
          'description': 'Shared offer',
          'price': 100,
          'min_level': 1,
          'status': 'published',
          'available': true,
          'included': false,
        },
      ],
    };
  }

  @override
  Future<String> buy(String player, String item, int price) async {
    if (offline) throw StateError('offline');
    expect(player, account.playerId);
    if (price != 100) return 'priceChanged';
    if (account.owned.containsKey(item)) return 'alreadyOwned';
    account.post(
      'purchase:$item',
      EcoTransactionType.purchase,
      -100,
      item,
      'Bin set',
      testTime,
    );
    account.owned[item] = CosmeticOwnership('Eco Shop', testTime);
    return 'success';
  }

  @override
  Future<String> equip(String player, String slot, String? item) async {
    expect(player, account.playerId);
    if (item == null) {
      account.equipped.remove(slot);
    } else {
      account.equipped[slot] = item;
    }
    return 'success';
  }

  @override
  String artworkUrl(String object) => 'https://example.test/$object';
}

SortingResult campaignResult(
  String id,
  String level, {
  int stars = 3,
  int xp = 80,
  int errors = 0,
  SessionState state = SessionState.completed,
  DateTime? at,
}) => SortingResult(
  sessionId: id,
  stageId: 'depot-training',
  levelId: level,
  startedAt: (at ?? testTime).subtract(const Duration(minutes: 1)),
  endedAt: at ?? testTime,
  duration: const Duration(minutes: 1),
  score: 1000,
  correct: 15,
  incorrect: errors,
  missed: 0,
  lives: 3,
  bestCombo: 8,
  state: state,
  stars: stars,
  xp: xp,
  events: const [],
);

void main() {
  const first = 'wc-sorting-basics';

  test('shared shop uses confirmed wallet, current prices, and cross-device equipment', () async {
    final gateway = _ConfirmedWallet();
    final storage = EconomyTestStorage();
    final progress = LocalSortingProgress(
      storage,
      rewards: const RewardPolicy('local-slot'),
      ecoPlayer: 'shared-player',
      ecoGateway: gateway,
    );
    await progress.changeEconomy(
      (account, _) => account.post(
        'legacy-coins',
        EcoTransactionType.migration,
        10000,
        'local',
        'Old balance',
        testTime,
      ),
    );
    final store = EcoStore(progress);
    expect((await store.load()).balance, 0);
    gateway.account.post(
      'clear',
      EcoTransactionType.firstClear,
      140,
      first,
      'Accepted session',
      testTime,
    );
    expect((await store.load()).balance, 140);
    expect(store.offer('bins-nature')!.name, 'Published bin set');
    expect(
      await store.buy('bins-nature', expectedPrice: 500),
      EcoChange.priceChanged,
    );
    gateway.offline = true;
    await expectLater(
      store.buy('bins-nature', expectedPrice: 100),
      throwsStateError,
    );
    expect((await progress.readEconomy())!.balance, 140);
    gateway.offline = false;
    expect(
      await store.buy('bins-nature', expectedPrice: 100),
      EcoChange.success,
    );
    expect(
      await store.buy('bins-nature', expectedPrice: 100),
      EcoChange.alreadyOwned,
    );
    expect(
      await store.equip(EquipmentSlot.catcherBinSkin, 'bins-nature'),
      EcoChange.success,
    );
    final otherDevice = EcoStore(
      LocalSortingProgress(
        EconomyTestStorage(),
        rewards: const RewardPolicy('different-local-slot'),
        ecoPlayer: 'shared-player',
        ecoGateway: gateway,
      ),
    );
    final restored = await otherDevice.load();
    expect(restored.balance, 40);
    expect(restored.owned['bins-nature']?.at, testTime);
    expect(
      otherDevice.selected(restored, EquipmentSlot.catcherBinSkin)?.id,
      'bins-nature',
    );
    expect((await progress.readLocalEconomy())!.balance, 10000);
  });

  test('daily tasks use marked receipts, Manila midnight, grace period and atomic claim keys', () async {
    DateTime now = DateTime.utc(2026, 11, 28, 15, 59);
    final storage = EconomyTestStorage();
    final progress = LocalSortingProgress(
      storage,
      rewards: const RewardPolicy('daily-player'),
      now: () => now,
    );
    final service = DailyService(progress);
    final before = await service.load();
    expect(before.active.tasks.length, 3);
    expect(before.active.id, '2026-11-28');
    expect(before.active.reset, DateTime.utc(2026, 11, 28, 16));
    expect(await service.claim(before.active.day), isFalse);
    final envelope = jsonDecode(storage.value!) as Map<String, dynamic>;
    final evidence = [
      for (final (index, level) in [first, 'maze-l1', 'quiz-l1'].indexed)
        SortingReceipt('daily-session-$index', level, 1500, 3, true, now, 0, {
          'correct': 15,
          'incorrect': 0,
          'missed': 0,
          'dailyEligible': true,
        }).toJson(),
      SortingReceipt('old-history', first, 5000, 3, true, now, 0, {
        'correct': 100,
      }).toJson(),
      SortingReceipt('tutorial', first, 5000, 3, true, now, 0, {
        'correct': 100,
        'practice': true,
        'dailyEligible': true,
      }).toJson(),
    ];
    envelope['sessions'] = [...evidence, evidence.first];
    storage.value = jsonEncode(envelope);
    if (before.active.tasks.first.template.target == 30) {
      expect((await service.load()).active.tasks.first.current, 15);
      envelope['sessions'] = [
        ...envelope['sessions'] as List,
        {...evidence.first, 'id': 'catcher-second'},
      ];
      storage.value = jsonEncode(envelope);
    }
    final completed = (await service.load()).active;
    expect(completed.completed, 3);
    final task = completed.tasks.first;
    expect(
      await Future.wait([
        service.claim(completed.day, mode: task.mode),
        service.claim(completed.day, mode: task.mode),
      ]),
      [true, false],
    );
    for (final task in completed.tasks.skip(1)) {
      expect(await service.claim(completed.day, mode: task.mode), isTrue);
    }
    expect(await service.claim(completed.day), isTrue);
    expect(await service.claim(completed.day), isFalse);
    final account = (await progress.readEconomy())!;
    expect(
      account.rewardXp,
      completed.tasks.fold(dailyBonusXp, (sum, t) => sum + t.template.xp),
    );
    now = now.add(const Duration(minutes: 2));
    final tomorrow = await service.load();
    expect(tomorrow.active.id, '2026-11-29');
    expect(tomorrow.history.first.bonusClaimed, isTrue);
    now = now.subtract(const Duration(days: 1));
    expect((await service.load()).active.id, '2026-11-29');
    now = now.add(const Duration(days: 6));
    expect(await service.claim(completed.day), isFalse);
  });

  test('Hall of Honors preserves existing reward IDs and adds one entitlement per verified claim', () async {
    final store = EconomyTestStorage();
    final progress = LocalSortingProgress(
      store,
      rewards: const RewardPolicy('honor-player'),
    );
    final old = await progress.readAchievementEnvelope();
    expect(
      await progress.claimAchievementReward(
        rewardId: 'reward-title-d03',
        achievementId: 'D03',
        claimedAt: testTime,
      ),
      isTrue,
    );
    expect(
      await progress.claimAchievementReward(
        rewardId: 'reward-title-d03',
        achievementId: 'D03',
        claimedAt: testTime,
      ),
      isFalse,
    );
    final after = await progress.readAchievementEnvelope();
    expect(after['achievementUnlocks'], old['achievementUnlocks']);
    expect(after['rewardClaims'], hasLength(1));
    final account = (await progress.readEconomy())!;
    expect(account.balance, 100);
    expect(account.owned, contains('title-scholar'));
  });
  test('validated purchase and collection operations are atomic and survive restart', () async {
    final storage = EconomyTestStorage();
    final progress = LocalSortingProgress(
      storage,
      rewards: const RewardPolicy('demo-player'),
      now: () => testTime,
    );
    final shop = EcoStore(progress);
    expect(await shop.buy('missing-item'), EcoChange.unavailable);
    expect(await shop.buy('mascot-legend'), EcoChange.unavailable);
    expect(await shop.buy('bins-gold'), EcoChange.insufficient);
    expect(
      await shop.equip(EquipmentSlot.avatarBorder, 'border-sapphire'),
      EcoChange.notOwned,
    );
    storage.rejectWrite = true;
    await expectLater(shop.buy('border-emerald'), throwsStateError);
    expect((await shop.load()).balance, 730);
    storage.rejectWrite = false;
    expect(
      await Future.wait([
        shop.buy('border-emerald'),
        shop.buy('border-emerald'),
      ]),
      [EcoChange.success, EcoChange.alreadyOwned],
    );
    expect(
      await shop.equip(EquipmentSlot.avatarBorder, 'border-emerald'),
      EcoChange.success,
    );
    expect(
      await shop.equip(EquipmentSlot.mazeTheme, 'border-emerald'),
      EcoChange.wrongSlot,
    );
    final reloaded = EcoStore(
      LocalSortingProgress(storage, rewards: const RewardPolicy('demo-player')),
    );
    final account = await reloaded.load();
    expect(account.balance, 430);
    expect(account.spent, 300);
    expect(
      reloaded.selected(account, EquipmentSlot.avatarBorder)!.id,
      'border-emerald',
    );
    expect(reloaded.owns(account, itemsById['bins-classic']!), isTrue);
    expect(
      await reloaded.equip(EquipmentSlot.avatarBorder, null),
      EcoChange.success,
    );
    expect(
      reloaded.selected(await reloaded.load(), EquipmentSlot.avatarBorder)!.id,
      'border-classic',
    );
    expect(
      filterCosmetics(
        cosmeticCatalog,
        search: ' emerald ',
        slot: EquipmentSlot.avatarBorder,
      ).single.id,
      'border-emerald',
    );
  });
  test('multiple level milestones grant once and are acknowledged once after restart', () async {
    final storage = EconomyTestStorage();
    const policy = RewardPolicy('test');
    final progress = LocalSortingProgress(
      storage,
      rewards: policy,
      now: () => testTime,
    );
    await progress.record(
      campaignResult('milestones', first, xp: 2100),
      alreadyCleared: false,
    );
    expect(rankForLevel(5), 'Eco Explorer');
    expect(rankForLevel(21), 'Eco Legend');
    await progress.changeEconomy((account, receipts) {
      expect(
        account.owned.keys,
        containsAll(['border-explorer', 'avatar-diver', 'mascot-forest']),
      );
      final celebration = policy.takeCelebration(account, receipts)!;
      expect(
        [celebration.previous, celebration.current, celebration.coins],
        [1, 5, 400],
      );
    });
    await LocalSortingProgress(storage, rewards: policy).changeEconomy((
      account,
      receipts,
    ) {
      expect(policy.takeCelebration(account, receipts), isNull);
    });
  });
  test(
    'first clear, new stars, perfect bonuses and replay caps are idempotent',
    () async {
      final store = EconomyTestStorage();
      final progress = LocalSortingProgress(
        store,
        rewards: const RewardPolicy('test'),
        now: () => testTime,
      );
      expect((await progress.readEconomy())!.balance, 0);
      final opening = campaignResult('first', first, stars: 1, errors: 1);
      await Future.wait(
        List.generate(
          3,
          (_) => progress.record(opening, alreadyCleared: false),
        ),
      );
      expect((await progress.readEconomy())!.balance, 70);
      await progress.record(
        campaignResult('improvement', first),
        alreadyCleared: true,
      );
      expect((await progress.readEconomy())!.balance, 150);
      for (var i = 0; i < 7; i++) {
        await progress.record(
          campaignResult('replay-$i', first),
          alreadyCleared: true,
        );
      }
      var account = (await progress.readEconomy())!;
      expect(account.balance, 190);
      expect(
        account.history
            .where((row) => row.type == EcoTransactionType.replay)
            .length,
        5,
      );
      expect((await progress.read()).first.xp, 80);
      await progress.record(
        campaignResult('tomorrow', first, at: DateTime.utc(2026, 11, 28, 16)),
        alreadyCleared: true,
      );
      account = (await progress.readEconomy())!;
      expect(account.balance, 200);
      expect(
        account.post(
          'unsafe',
          EcoTransactionType.purchase,
          -201,
          'test',
          'Too expensive',
          testTime,
        ),
        isFalse,
      );
    },
  );

  test('migration and gameplay commits preserve unrelated legacy data and recover after failure', () async {
    final store = EconomyTestStorage()
      ..value = jsonEncode({
        'version': 1,
        'sessions': [],
        'archiveBookmarks': ['banana'],
        'playerProfile': {'displayName': 'Mika Reyes', 'avatarId': 'mika'},
      });
    final progress = LocalSortingProgress(
      store,
      rewards: const RewardPolicy('demo-player'),
      now: () => testTime,
    );
    expect((await progress.readEconomy())!.balance, 730);
    final migrated = store.value;
    expect(await progress.readArchiveBookmarks(), ['banana']);
    final restarted = LocalSortingProgress(
      store,
      rewards: const RewardPolicy('demo-player'),
      now: () => testTime,
    );
    expect((await restarted.readEconomy())!.balance, 730);
    final result = campaignResult('real', first);
    store.rejectWrite = true;
    await expectLater(
      restarted.record(result, alreadyCleared: true),
      throwsStateError,
    );
    expect(store.value, migrated);
    store.rejectWrite = false;
    await restarted.record(result, alreadyCleared: true);
    expect((await restarted.readEconomy())!.balance, 770);
    expect((await restarted.read()).single.id, 'real');
    expect(
      (await LocalSortingProgress(
        EconomyTestStorage(),
        rewards: const RewardPolicy('other'),
      ).readEconomy())!.balance,
      0,
    );
  });

  test(
    'stage and level bonuses follow actual completed campaign receipts',
    () async {
      final progress = LocalSortingProgress(
        EconomyTestStorage(),
        rewards: const RewardPolicy('test'),
        now: () => testTime,
      );
      final stage = campaignStages.values.first;
      for (final id in stage) {
        await progress.record(
          campaignResult(id, id, xp: 100),
          alreadyCleared: false,
        );
      }
      final account = (await progress.readEconomy())!;
      expect(
        account.history
            .where((it) => it.type == EcoTransactionType.stage)
            .single
            .amount,
        250,
      );
      expect(
        account.history
            .where((it) => it.type == EcoTransactionType.level)
            .single
            .amount,
        100,
      );
      await progress.record(
        campaignResult('quit', first, state: SessionState.abandoned),
        alreadyCleared: true,
      );
      expect((await progress.readEconomy())!.balance, account.balance);
    },
  );
}

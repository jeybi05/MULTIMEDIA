import 'package:ecosort/achievements/data/shared_achievement_repository.dart';
import 'package:ecosort/data/local_sorting_progress.dart';
import 'package:ecosort/economy/daily_challenges.dart';
import 'package:ecosort/economy/progress_rewards_gateway.dart';
import 'package:ecosort/economy/reward_policy.dart';
import 'package:ecosort/models/lobby_data.dart';
import 'package:flutter_test/flutter_test.dart';

class _ReadOnlySave implements SortingProgressStorage {
  @override
  Future<String?> read() async =>
      '{"version":1,"sessions":[{"id":"waiting1","levelId":"wc-sorting-basics",'
      '"score":800,"stars":3,"completed":true,"at":"2026-11-30T03:00:00Z","xp":80}],'
      '"campaignOutbox":["waiting1"]}';

  @override
  Future<void> write(String value) async =>
      throw StateError('Shared claims must use the gateway.');
}

class _Rewards implements ProgressRewardsGateway {
  bool dailyClaimed = false;
  bool honorClaimed = false;
  bool acknowledged = false;
  String? featured;

  @override
  Future<Map<String, dynamic>> daily(String player) async {
    expect(player, 'player');
    return {
      'now': '2026-11-30T03:00:00Z',
      'active': {
        'day': '2026-11-30',
        'reset': '2026-11-30T16:00:00Z',
        'bonusClaimed': false,
        'bonusEligible': false,
        'expired': false,
        'tasks': [
          {
            'mode': 'catcher',
            'id': 'clean-shift',
            'objective': 'level',
            'title': 'Clean shift',
            'description': 'Clear the training level',
            'target': 1,
            'current': 1,
            'coins': 77,
            'revision': 4,
            'state': dailyClaimed ? 'claimed' : 'claimable',
          },
        ],
      },
      'history': [],
    };
  }

  @override
  Future<Map<String, dynamic>> honors(String player) async => {
    'featured': featured,
    'items': [
      {
        'id': 'A01',
        'title': 'First Expedition',
        'description': 'Clear a campaign level',
        'current': 1,
        'target': 1,
        'revision': 3,
        'coins': 55,
        'unlockedAt': '2026-11-30T02:00:00Z',
        'acknowledged': acknowledged,
        'claimedAt': honorClaimed ? '2026-11-30T03:00:00Z' : null,
      },
    ],
  };

  @override
  Future<String> claim(
    String player,
    String kind,
    String source,
    int revision, {
    String? day,
  }) async {
    expect(player, 'player');
    if (kind == 'daily') {
      expect((source, revision, day), ('catcher', 4, '2026-11-30'));
      if (dailyClaimed) return 'alreadyClaimed';
      dailyClaimed = true;
    } else {
      expect((kind, source, revision, day), ('achievement', 'A01', 3, null));
      honorClaimed = true;
    }
    return 'success';
  }

  @override
  Future<void> feature(String player, String? id) async {
    featured = id;
  }

  @override
  Future<void> acknowledge(String player, List<String> ids) async {
    expect(ids, ['A01']);
    acknowledged = true;
  }
}

void main() {
  test('signed-in reward screens distinguish pending evidence and use confirmed claim revisions', () async {
    final store = LocalSortingProgress(
      _ReadOnlySave(),
      rewards: const RewardPolicy('account-player'),
      ecoPlayer: 'player',
      progressRewardsGateway: _Rewards(),
    );
    final daily = DailyService(store);
    final snapshot = await daily.load();
    expect(snapshot.pending, 1);
    expect(snapshot.active.tasks.single.state, DailyState.claimable);
    expect(snapshot.active.reset, DateTime.utc(2026, 11, 30, 16));
    expect(
      await daily.claim(
        snapshot.active.day,
        mode: GameMode.catcher,
        revision: 4,
      ),
      isTrue,
    );
    expect(
      await daily.claim(
        snapshot.active.day,
        mode: GameMode.catcher,
        revision: 4,
      ),
      isFalse,
    );
    expect((await daily.load()).active.coins, 77);
    expect((await daily.load()).active.xp, 0);

    final honors = SharedAchievementRepository(store);
    final honor = (await honors.loadAchievements()).items.single;
    expect(honor.definition.iconKey, 'compass');
    expect(honor.definition.rewardCoins, 55);
    expect(honor.isNewlyUnlocked, isTrue);
    expect(
      (await honors.claimReward('A01')).items.single.hasClaimedReward,
      isTrue,
    );
    expect((await honors.setFeaturedHonor('A01')).featuredHonorId, 'A01');
    expect(
      (await honors.acknowledgeNotifications(['A01'])).newlyUnlockedIds,
      isEmpty,
    );
  });
}

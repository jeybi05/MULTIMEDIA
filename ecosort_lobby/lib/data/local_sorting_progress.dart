import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show mapEquals;
import 'package:flutter/services.dart';

import '../economy/economy_account.dart';
import '../economy/eco_gateway.dart';
import '../economy/progress_rewards_gateway.dart';
import '../economy/honor_entitlements.dart';
import '../economy/cosmetic_catalog.dart';
import '../economy/player_progression.dart';
import '../economy/reward_policy.dart';
import '../maze/maze_result.dart';
import '../models/sorting_result.dart';
import '../quiz/quiz_session.dart';
import 'sorting_receipt.dart';
import 'player_identity_gateway.dart';

export 'sorting_receipt.dart';

abstract interface class SortingProgressStorage {
  Future<String?> read();
  Future<void> write(String value);
}

final class AndroidSortingProgressStorage implements SortingProgressStorage {
  const AndroidSortingProgressStorage(this.profile);
  final String profile;
  static const channel = MethodChannel('ecosort/local');

  @override
  Future<String?> read() =>
      channel.invokeMethod<String>('readProgress', profile);

  @override
  Future<void> write(String value) => channel.invokeMethod<void>(
    'writeProgress',
    {'profile': profile, 'value': value},
  );
}

typedef CampaignDelivery = ({
  int attempts,
  DateTime? retryAt,
  String? rejection,
});

/// Serialized read–modify–write transactions prevent replay and duplicate XP.
final class LocalSortingProgress {
  LocalSortingProgress(
    this.storage, {
    this.rewards,
    this.queueCampaignSessions = false,
    this.onCampaignSessionSaved,
    this.ecoGateway,
    this.progressRewardsGateway,
    this.ecoPlayer,
    this.identityGateway,
    DateTime Function()? now,
  }) : now = now ?? DateTime.now;
  final SortingProgressStorage storage;
  final RewardPolicy? rewards;
  final bool queueCampaignSessions;
  final void Function()? onCampaignSessionSaved;
  final EcoGateway? ecoGateway;
  final ProgressRewardsGateway? progressRewardsGateway;
  final String? ecoPlayer;
  final PlayerIdentityGateway? identityGateway;
  Map<String, dynamic>? _confirmedEco;
  Future<bool>? _ecoRefresh;
  final DateTime Function() now;
  Future<void> _pending = Future<void>.value();

  Future<List<SortingReceipt>> read() async {
    await _pending;
    return _read();
  }

  Future<Map<String, dynamic>> _readEnvelope() async {
    final text = await storage.read();
    if (text == null) return {'version': 1, 'sessions': <dynamic>[]};
    final envelope = jsonDecode(text) as Map<String, dynamic>;
    if (envelope['version'] != 1) {
      throw const FormatException('Unsupported local game record version.');
    }
    return envelope;
  }

  Future<List<SortingReceipt>> _read() async =>
      _receipts(await _readEnvelope());

  List<SortingReceipt> _receipts(Map<String, dynamic> envelope) => [
    for (final entry in envelope['sessions'] as List<dynamic>)
      SortingReceipt.fromJson(entry as Map<String, dynamic>),
  ];

  /// Upgrades an already account-namespaced save in place. Its original
  /// committed data is kept independently of the migration marker.
  Future<void> prepareAccountSync(SortingProgressStorage recovery) async {
    final player = ecoPlayer;
    if (player == null) throw StateError('An account is required.');
    final original = await storage.read();
    if (original == null) return;
    await _write((envelope) async {
      final migration = envelope['campaignMigration'];
      if (migration != null) {
        if (migration is! Map ||
            migration['owner'] != player ||
            migration['schema'] != 1 ||
            migration['status'] != 'prepared') {
          throw const FormatException('Incompatible account migration.');
        }
        return null;
      }
      final receipts = _receipts(envelope);
      final eligible = {
        for (final receipt in receipts)
          if (isCampaignReceipt(receipt)) receipt.id,
      };
      final prior = envelope['campaignOutbox'] as List<dynamic>? ?? const [];
      final pending = prior
          .whereType<String>()
          .where(eligible.contains)
          .toSet();
      if (await recovery.read() == null) await recovery.write(original);
      envelope['campaignOutbox'] = pending.toList();
      envelope['campaignMigration'] = {
        'schema': 1,
        'owner': player,
        'status': 'prepared',
        'queued': pending.length,
        'unmatchedQueueEntries': prior.length - pending.length,
      };
      return 0;
    });
  }

  Future<int> record(SortingResult result, {required bool alreadyCleared}) {
    if (result.state != SessionState.completed &&
        result.state != SessionState.failed) {
      return Future.value(0);
    }
    return _record(
      id: result.sessionId,
      levelId: result.levelId,
      score: result.score,
      stars: result.stars,
      completed: result.completed,
      endedAt: result.endedAt,
      xp: result.xp,
      alreadyCleared: alreadyCleared,
      payload: {
        'stageId': result.stageId,
        'gameModeId': result.gameModeId,
        'catalogVersion': ?result.catalogVersion,
        'configurationVersion': ?result.configurationVersion,
        'failureReason': result.failureReason?.name,
        'startedAt': result.startedAt.toUtc().toIso8601String(),
        'durationMs': result.duration.inMilliseconds,
        'remainingLives': result.lives,
        'bestCombo': result.bestCombo,
        'correct': result.correct,
        'incorrect': result.incorrect,
        'missed': result.missed,
        'events': [
          for (final event in result.events)
            {
              'runtimeId': event.runtimeId,
              'itemId': event.itemId,
              'itemName': event.itemName,
              'correct': event.correctBin.name,
              'selected': event.selectedBin?.name,
              'outcome': event.outcome.name,
              'scoreChange': event.scoreChange,
              'explanation': event.explanation,
              'elapsedMs': event.elapsed.inMilliseconds,
              'artworkAsset': ?event.artworkAsset,
            },
        ],
      },
    );
  }

  Future<int> recordMaze(MazeResult result, {required bool alreadyCleared}) {
    if (result.state != SessionState.completed &&
        result.state != SessionState.failed) {
      return Future.value(0);
    }
    return _record(
      id: result.sessionId,
      levelId: result.levelId,
      score: result.score,
      stars: result.stars,
      completed: result.completed,
      endedAt: result.endedAt,
      xp: result.xp,
      alreadyCleared: alreadyCleared,
      payload: {
        ...result.toJson(),
        'startedAt': result.startedAt.toUtc().toIso8601String(),
      },
    );
  }

  Future<int> recordQuiz(QuizResult result, {required bool alreadyCleared}) {
    if (result.practice) return Future.value(0);
    return _record(
      id: result.sessionId,
      levelId: result.levelId,
      score: result.score,
      stars: result.stars,
      completed: result.completed,
      endedAt: result.endedAt,
      xp: result.xp,
      alreadyCleared: alreadyCleared,
      payload: {
        ...result.toJson(),
        'startedAt': result.startedAt.toUtc().toIso8601String(),
      },
    );
  }

  Future<int> _record({
    required String id,
    required String levelId,
    required int score,
    required int stars,
    required bool completed,
    required DateTime endedAt,
    required int xp,
    required bool alreadyCleared,
    required Map<String, Object?> payload,
  }) async {
    var queued = false;
    final awarded = await _write((envelope) {
      final records = _receipts(envelope);
      if (records.any((record) => record.id == id)) return null;
      final earned =
          completed &&
              !alreadyCleared &&
              !records.any(
                (record) => record.levelId == levelId && record.completed,
              )
          ? xp
          : 0;
      final receipt = SortingReceipt(
        id,
        levelId,
        score,
        stars,
        completed,
        endedAt,
        earned,
        {...payload, if (rewards != null) 'dailyEligible': true},
      );
      if (rewards case final policy? when ecoPlayer == null) {
        final account = _readAccount(envelope, policy, records);
        policy.record(account, records, receipt);
        envelope['economy'] = account.toJson();
      }
      (envelope['sessions'] as List<dynamic>).add(receipt.toJson());
      if (queueCampaignSessions && isCampaignReceipt(receipt)) {
        (envelope['campaignOutbox'] ??= <dynamic>[]).add(id);
        queued = true;
      }
      return earned;
    });
    if (queued) onCampaignSessionSaved?.call();
    return awarded;
  }

  Future<
    ({
      List<SortingReceipt> pending,
      int cursor,
      Map<String, CampaignDelivery> delivery,
    })
  >
  campaignSyncState() async {
    await _pending;
    final envelope = await _readEnvelope();
    final pending = (envelope['campaignOutbox'] as List<dynamic>? ?? const [])
        .toSet();
    return (
      pending: _receipts(envelope)
          .where((item) => pending.contains(item.id))
          .toList(),
      cursor: envelope['campaignCursor'] as int? ?? 0,
      delivery: {
        for (final entry in _campaignDelivery(envelope).entries)
          if (entry.value case final Map state)
            entry.key: (
              attempts: state['attempts'] as int? ?? 0,
              retryAt: DateTime.tryParse(state['retryAt'] as String? ?? ''),
              rejection: state['rejection'] as String?,
            ),
      },
    );
  }

  Map<String, dynamic> _campaignDelivery(Map<String, dynamic> envelope) =>
      (envelope['campaignDelivery'] ??= <String, dynamic>{})
          as Map<String, dynamic>;

  Future<void> deferCampaignSession(String id, {String? rejection}) async {
    await _write((envelope) {
      final pending = envelope['campaignOutbox'] as List<dynamic>? ?? [];
      if (!pending.contains(id)) return null;
      final delivery = _campaignDelivery(envelope);
      final previous = (delivery[id] as Map?)?['attempts'] as int? ?? 0;
      final attempts = previous < 6 ? previous + 1 : 6;
      delivery[id] = {
        'attempts': attempts,
        if (rejection == null)
          'retryAt': now()
              .toUtc()
              .add(Duration(seconds: 5 * (1 << attempts)))
              .toIso8601String()
        else
          'rejection': rejection,
      };
      if (rejection != null) pending.remove(id);
      return 0;
    });
  }

  Future<void> applyCampaignSync(
    Iterable<SortingReceipt> receipts, {
    int? cursor,
  }) async {
    await _write((envelope) {
      final existing = envelope['sessions'] as List<dynamic>;
      final pending = envelope['campaignOutbox'] as List<dynamic>? ?? [];
      final delivery = _campaignDelivery(envelope);
      final indexes = {
        for (final (index, item) in existing.indexed)
          (item as Map)['id']: index,
      };
      for (final receipt in receipts) {
        final index = indexes[receipt.id];
        if (index == null) {
          indexes[receipt.id] = existing.length;
          existing.add(receipt.toJson());
        } else {
          final local = SortingReceipt.fromJson(
            existing[index] as Map<String, dynamic>,
          );
          // Retain the original receipt in the recovery data if an identifier
          // ever collides with a different server session.
          if (local.levelId != receipt.levelId ||
              local.score != receipt.score ||
              local.stars != receipt.stars ||
              local.completed != receipt.completed ||
              !local.at.isAtSameMomentAs(receipt.at)) {
            delivery[receipt.id] = {
              'attempts': 0,
              'rejection': 'identifier-conflict',
              'localReceipt': local.toJson(),
            };
            existing[index] = receipt.toJson();
            pending.remove(receipt.id);
            continue;
          }
          existing[index] = receipt.toJson();
        }
        pending.remove(receipt.id);
        if ((delivery[receipt.id] as Map?)?['rejection'] !=
            'identifier-conflict') {
          delivery.remove(receipt.id);
        }
      }
      envelope['campaignOutbox'] = pending;
      if (cursor != null &&
          cursor > (envelope['campaignCursor'] as int? ?? 0)) {
        envelope['campaignCursor'] = cursor;
      }
      return 0;
    });
  }

  EcoAccount _readAccount(
    Map<String, dynamic> envelope,
    RewardPolicy policy,
    List<SortingReceipt> receipts,
  ) {
    final account = EcoAccount(
      policy.playerId,
      envelope['economy'] as Map<String, dynamic>?,
    );
    policy.reconcile(account, receipts, now());
    for (final claim
        in envelope['rewardClaims'] as List<dynamic>? ?? const []) {
      grantHonorEntitlement(account, claim, historical: true);
    }
    return account;
  }

  Future<EcoAccount?> readLocalEconomy() async {
    final policy = rewards;
    if (policy == null) return null;
    await _pending;
    final envelope = await _readEnvelope();
    return _readAccount(envelope, policy, _receipts(envelope));
  }

  Future<EcoAccount?> readEconomy() async {
    final player = ecoPlayer;
    if (player == null) return readLocalEconomy();
    await _pending;
    final envelope = await _readEnvelope();
    final confirmed = EcoAccount(player, _confirmedEco);
    confirmed.rankNames = Map.unmodifiable({
      ...parseRankNames(envelope['sharedRankNames']),
      ...parseRankNames(_confirmedEco?['rankNames']),
    });
    confirmed.sharedCosmetics.addAll(confirmedCosmetics);
    final original = envelope['economy'];
    for (final source in [
      if (original is Map) original['seenItems'],
      envelope['sharedCosmeticsSeen'],
    ]) {
      if (source is List) {
        confirmed.seenItems.addAll(source.whereType<String>());
      }
    }
    return confirmed;
  }

  Future<void> rememberSharedCosmetic(String id) async {
    await _write((envelope) {
      final seen = (envelope['sharedCosmeticsSeen'] ??= <dynamic>[]) as List;
      if (seen.contains(id)) return null;
      seen.add(id);
      return 0;
    });
  }

  Map<String, dynamic>? get confirmedEco => _confirmedEco;
  Map<String, CosmeticItem> _confirmedCosmetics = const {};
  Map<String, CosmeticItem> get confirmedCosmetics => _confirmedCosmetics;

  Future<bool> refreshEco() async {
    final player = ecoPlayer;
    final gateway = ecoGateway;
    if (player == null || gateway == null) return false;
    if (_ecoRefresh case final active?) return active;
    final request = _fetchEco(player, gateway);
    _ecoRefresh = request;
    try {
      return await request;
    } finally {
      _ecoRefresh = null;
    }
  }

  Future<bool> _fetchEco(String player, EcoGateway gateway) async {
    late final Map<String, dynamic> state;
    try {
      state = await gateway.read(player);
      final wallet = EcoAccount(player, state);
      if (wallet.balance != state['balance'] || state['catalog'] is! List) {
        throw const FormatException('Invalid confirmed wallet.');
      }
    } on TypeError {
      throw const FormatException('Invalid confirmed wallet.');
    }
    final previousRankNames = _confirmedEco?['rankNames'];
    final changed = jsonEncode(state) != jsonEncode(_confirmedEco);
    if (changed) {
      final level = state['level'] as int? ?? 1;
      final cosmetics = <String, CosmeticItem>{};
      final owned = state['owned'] as Map?;
      for (final row in (state['catalog'] as List).whereType<Map>()) {
        final item = sharedCosmetic(
          row,
          level,
          gateway.artworkUrl,
          owned: owned?.containsKey(row['id']) ?? false,
        );
        if (item != null) cosmetics[item.id] = item;
      }
      _confirmedCosmetics = Map.unmodifiable(cosmetics);
    }
    _confirmedEco = state;
    final names = parseRankNames(state['rankNames']);
    if (names.length == ranks.length &&
        !mapEquals(names, parseRankNames(previousRankNames))) {
      try {
        await _write((envelope) {
          if (mapEquals(names, parseRankNames(envelope['sharedRankNames']))) {
            return null;
          }
          envelope['sharedRankNames'] = {
            for (final entry in names.entries) '${entry.key}': entry.value,
          };
          return 0;
        });
      } on Object {
        // The current names remain available if the offline save fails.
      }
    }
    return changed;
  }

  Future<void> changeEconomy(
    void Function(EcoAccount, List<SortingReceipt>) change,
  ) async {
    final policy = rewards;
    if (policy == null) throw StateError('EcoCoin wallet is unavailable.');
    await _write((envelope) {
      final receipts = _receipts(envelope);
      final account = _readAccount(envelope, policy, receipts);
      change(account, receipts);
      final updated = account.toJson();
      if (jsonEncode(envelope['economy']) == jsonEncode(updated)) return null;
      envelope['economy'] = updated;
      return 0;
    });
  }

  Future<void> completeMazeTutorial() =>
      _completeTutorial('mazeTutorialCompleted');

  Future<void> completeQuizTutorial() =>
      _completeTutorial('quizTutorialCompleted');

  Future<List<String>> readArchiveBookmarks() async {
    await _pending;
    final envelope = await _readEnvelope();
    return [
      for (final id
          in (envelope['archiveBookmarks'] as List<dynamic>?) ?? const [])
        if (id is String) id,
    ];
  }

  Future<List<String>> toggleArchiveBookmark(String itemId) async {
    late List<String> updated;
    await _write((envelope) {
      final list = [
        for (final id
            in (envelope['archiveBookmarks'] as List<dynamic>?) ?? const [])
          if (id is String) id,
      ];
      if (list.contains(itemId)) {
        list.remove(itemId);
      } else {
        list.insert(0, itemId);
      }
      envelope['archiveBookmarks'] = list;
      updated = list;
      return 0;
    });
    return updated;
  }

  Future<List<String>> readArchiveRecentViews() async {
    await _pending;
    final envelope = await _readEnvelope();
    return [
      for (final id
          in (envelope['archiveRecentViews'] as List<dynamic>?) ?? const [])
        if (id is String) id,
    ];
  }

  Future<List<String>> recordArchiveView(
    String itemId, {
    int maxEntries = 20,
  }) async {
    late List<String> updated;
    await _write((envelope) {
      final list = [
        for (final id
            in (envelope['archiveRecentViews'] as List<dynamic>?) ?? const [])
          if (id is String && id != itemId) id,
      ];
      list.insert(0, itemId);
      if (list.length > maxEntries) {
        list.removeRange(maxEntries, list.length);
      }
      envelope['archiveRecentViews'] = list;
      updated = list;
      return 0;
    });
    return updated;
  }

  Future<({String displayName, String avatarId})?> readPlayerProfile() async {
    await _pending;
    final envelope = await _readEnvelope();
    final raw = envelope['playerProfile'];
    if (raw is! Map) return null;
    final name = raw['displayName'];
    final avatar = raw['avatarId'];
    if (name is! String || name.trim().isEmpty) return null;
    return (
      displayName: name.trim(),
      avatarId: avatar is String && avatar.isNotEmpty ? avatar : 'mika',
    );
  }

  Future<String?> readPlayerUsername() async {
    await _pending;
    return (await _readEnvelope())['profileUsername'] as String?;
  }

  Future<bool> refreshPlayerIdentity() async {
    final player = ecoPlayer;
    final gateway = identityGateway;
    if (player == null || gateway == null) return false;
    final identity = await gateway.read(player);
    await _applyPlayerIdentity(identity);
    return identity.guideFinished;
  }

  Future<void> _applyPlayerIdentity(PlayerIdentity identity) async {
    await _write((envelope) {
      final revision = envelope['profileIdentityRevision'] as int? ?? 0;
      if (identity.revision < revision) return null;
      if (identity.revision == revision &&
          envelope['profileUsername'] == identity.username) {
        return null;
      }
      envelope['profileUsername'] = identity.username;
      envelope['profileIdentityRevision'] = identity.revision;
      if (identity.revision > 0) {
        envelope['playerProfile'] = {
          'displayName': identity.displayName,
          'avatarId': identity.avatarId,
        };
      }
      return 0;
    });
  }

  Future<void> savePlayerProfile({
    required String displayName,
    required String avatarId,
  }) async {
    if (ecoPlayer case final player? when identityGateway != null) {
      await _pending;
      final data = await _readEnvelope();
      final identity = await identityGateway!.save(
        player,
        revision: data['profileIdentityRevision'] as int? ?? 0,
        displayName: displayName.trim(),
        avatarId: avatarId,
      );
      await _applyPlayerIdentity(identity);
      return;
    }
    await _write((envelope) {
      if (rewards case final policy?) {
        final account = _readAccount(envelope, policy, _receipts(envelope));
        final avatar = itemsById[avatarId];
        if (avatar?.slot != EquipmentSlot.playerAvatar ||
            !(avatar!.included || account.owned.containsKey(avatarId))) {
          throw StateError('This explorer portrait is unavailable.');
        }
        account.equipped.remove(EquipmentSlot.playerAvatar.name);
        if (envelope.containsKey('economy')) {
          envelope['economy'] = account.toJson();
        }
      }
      envelope['playerProfile'] = {
        'displayName': displayName.trim(),
        'avatarId': avatarId,
      };
      return 0;
    });
  }

  Future<Map<String, dynamic>> readAchievementEnvelope() async {
    await _pending;
    final envelope = await _readEnvelope();
    return {
      'achievementUnlocks':
          (envelope['achievementUnlocks'] as List<dynamic>?) ?? const [],
      'rewardClaims': (envelope['rewardClaims'] as List<dynamic>?) ?? const [],
      'featuredHonorId': envelope['featuredHonorId'] as String?,
      'acknowledgedAchievementNotifications':
          (envelope['acknowledgedAchievementNotifications']
              as List<dynamic>?) ??
          const [],
      'achievementCatalogVersion':
          (envelope['achievementCatalogVersion'] as int?) ?? 0,
    };
  }

  Future<void> saveAchievementUnlocks(
    List<Map<String, Object?>> unlocks, {
    required int catalogVersion,
  }) async {
    await _write((envelope) {
      final existing =
          (envelope['achievementUnlocks'] as List<dynamic>?) ?? const [];
      final byId = <String, Map<String, dynamic>>{};
      for (final raw in existing) {
        if (raw is Map<String, dynamic> && raw['achievementId'] is String) {
          byId[raw['achievementId'] as String] = raw;
        }
      }
      for (final item in unlocks) {
        final id = item['achievementId'];
        if (id is String && !byId.containsKey(id)) {
          byId[id] = Map<String, dynamic>.from(item);
        }
      }
      envelope['achievementUnlocks'] = byId.values.toList();
      envelope['achievementCatalogVersion'] = catalogVersion;
      return 0;
    });
  }

  Future<bool> claimAchievementReward({
    required String rewardId,
    required String achievementId,
    required DateTime claimedAt,
  }) async {
    var claimedNow = false;
    await _write((envelope) {
      final existing = (envelope['rewardClaims'] as List<dynamic>?) ?? const [];
      final alreadyClaimed = existing.any(
        (raw) => raw is Map && raw['rewardId'] == rewardId,
      );
      if (alreadyClaimed) return null;
      final claim = {
        'rewardId': rewardId,
        'achievementId': achievementId,
        'claimedAt': claimedAt.toUtc().toIso8601String(),
      };
      if (rewards case final policy?) {
        final account = _readAccount(envelope, policy, _receipts(envelope));
        grantHonorEntitlement(account, claim);
        envelope['economy'] = account.toJson();
      }
      envelope['rewardClaims'] = [...existing, claim];
      claimedNow = true;
      return 0;
    });
    return claimedNow;
  }

  Future<void> saveFeaturedHonorId(String? achievementId) async {
    await _write((envelope) {
      if (achievementId == null || achievementId.isEmpty) {
        envelope.remove('featuredHonorId');
      } else {
        envelope['featuredHonorId'] = achievementId;
      }
      return 0;
    });
  }

  Future<void> acknowledgeAchievementNotifications(List<String> ids) async {
    if (ids.isEmpty) return;
    await _write((envelope) {
      final existing = <String>{
        for (final id
            in (envelope['acknowledgedAchievementNotifications']
                    as List<dynamic>?) ??
                const [])
          if (id is String) id,
      };
      final before = existing.length;
      existing.addAll(ids);
      if (existing.length == before) return null;
      envelope['acknowledgedAchievementNotifications'] = existing.toList();
      return 0;
    });
  }

  Future<void> _completeTutorial(String key) async {
    await _write((envelope) {
      if (envelope[key] == true) return null;
      envelope[key] = true;
      return 0;
    });
  }

  Future<int> _write(FutureOr<int?> Function(Map<String, dynamic>) update) {
    final write = _pending.then((_) async {
      final envelope = await _readEnvelope();
      final earned = await update(envelope);
      if (earned == null) return 0;
      await storage.write(jsonEncode(envelope));
      return earned;
    });
    _pending = write.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return write;
  }
}

import 'dart:math' as math;

import '../data/mock_waste_catcher_levels.dart';
import '../data/sorting_receipt.dart';
import '../leaderboard/services/ranking_period.dart';
import '../maze/maze_levels.dart';
import '../models/level_definition.dart';
import '../models/lobby_data.dart';
import '../quiz/quiz_levels.dart';
import 'economy_account.dart';
import 'player_progression.dart';

const xpPerLevel = 500;
int playerLevelFor(int xp) => xp ~/ xpPerLevel + 1;

class EconomyRates {
  const EconomyRates({
    this.firstClear = 50,
    this.star = 20,
    this.replay = 10,
    this.replayDailyCap = 50,
    this.perfect = 30,
    this.stage = 250,
    this.level = 100,
  });
  final int firstClear, star, replay, replayDailyCap, perfect, stage, level;
}

final campaignLevels = <String, (GameMode, LevelDefinition)>{
  for (final level in mockWasteCatcherLevels)
    level.id: (GameMode.catcher, level),
  for (final level in mazeLevels)
    level.definition.id: (GameMode.maze, level.definition),
  for (final level in quizLevels)
    level.definition.id: (GameMode.quiz, level.definition),
};

const demoClearStars = {
  'wc-sorting-basics': 3,
  'wc-recycling-rush': 3,
  'maze-l1': 2,
  'quiz-l1': 3,
  'quiz-l2': 3,
};

DateTime manilaDay(DateTime at) {
  final local = at.toUtc().add(manilaUtcOffset);
  return DateTime.utc(local.year, local.month, local.day);
}

String manilaDate(DateTime at) =>
    manilaDay(at).toIso8601String().substring(0, 10);

bool isCampaignReceipt(SortingReceipt entry) =>
    campaignLevels.containsKey(entry.levelId) &&
    entry.result['practice'] != true &&
    entry.result['tutorial'] != true;

({int correct, int incorrect, int missed}) missionCounts(
  SortingReceipt receipt,
) {
  if (receipt.result['outcomes'] case final List<dynamic> outcomes) {
    final marks = outcomes.whereType<Map>().map((value) => value['mark']);
    return (
      correct: marks.where((mark) => mark == 'correct').length,
      incorrect: marks.where((mark) => mark == 'incorrect').length,
      missed: marks.where((mark) => mark == 'unanswered').length,
    );
  }
  return (
    correct: receipt.result['correct'] as int? ?? 0,
    incorrect: receipt.result['incorrect'] as int? ?? 0,
    missed:
        (receipt.result['missed'] ?? receipt.result['unfinished']) as int? ?? 0,
  );
}

class RewardPolicy {
  const RewardPolicy(this.playerId, {this.rates = const EconomyRates()});
  final String playerId;
  final EconomyRates rates;
  int get baseXp => playerId == 'demo-player' ? 1260 : 0;
  Map<String, int> get baseline =>
      playerId == 'demo-player' ? demoClearStars : const {};

  int totalXp(Iterable<SortingReceipt> records, EcoAccount account) =>
      records.fold(baseXp + account.rewardXp, (sum, entry) => sum + entry.xp);

  void reconcile(
    EcoAccount account,
    List<SortingReceipt> records,
    DateTime now,
  ) {
    if (account.historical) return;
    final best = <String, int>{...baseline};
    for (final record in records.where(
      (entry) => entry.completed && isCampaignReceipt(entry),
    )) {
      best.update(
        record.levelId,
        (stars) => math.max(stars, record.stars),
        ifAbsent: () => record.stars,
      );
      _perfect(account, record, now, historical: true);
    }
    for (final entry in best.entries) {
      _clear(account, entry.key, entry.value, now, historical: true);
    }
    _stages(account, best.keys.toSet(), now, historical: true);
    levels(account, totalXp(records, account), now, historical: true);
    account.celebratedLevel = playerLevelFor(totalXp(records, account));
    account.historical = true;
  }

  void record(
    EcoAccount account,
    List<SortingReceipt> previous,
    SortingReceipt entry,
  ) {
    if (!entry.completed || !isCampaignReceipt(entry)) return;
    final best = <String, int>{...baseline};
    for (final record in previous.where(
      (item) => item.completed && isCampaignReceipt(item),
    )) {
      best.update(
        record.levelId,
        (stars) => math.max(stars, record.stars),
        ifAbsent: () => record.stars,
      );
    }
    if (best.containsKey(entry.levelId)) {
      final date = manilaDate(entry.at);
      final dayTotal = account.history
          .where(
            (entry) =>
                entry.type == EcoTransactionType.replay &&
                manilaDate(entry.at) == date,
          )
          .fold(0, (sum, entry) => sum + entry.amount);
      _post(
        account,
        'replay:${entry.id}',
        EcoTransactionType.replay,
        math.min(rates.replay, rates.replayDailyCap - dayTotal),
        entry.levelId,
        'Successful replay',
        entry.at,
      );
    }
    _clear(account, entry.levelId, entry.stars, entry.at);
    _perfect(account, entry, entry.at);
    _stages(account, {...best.keys, entry.levelId}, entry.at);
    levels(account, totalXp(previous, account) + entry.xp, entry.at);
  }

  void _clear(
    EcoAccount account,
    String id,
    int stars,
    DateTime at, {
    bool historical = false,
  }) {
    _post(
      account,
      'clear:$id',
      EcoTransactionType.firstClear,
      rates.firstClear,
      id,
      'First clear',
      at,
      historical: historical,
    );
    for (var star = 1; star <= stars.clamp(0, 3); star++) {
      _post(
        account,
        'star:$id:$star',
        EcoTransactionType.star,
        rates.star,
        id,
        'Campaign star $star',
        at,
        historical: historical,
      );
    }
  }

  void _perfect(
    EcoAccount account,
    SortingReceipt record,
    DateTime at, {
    bool historical = false,
  }) {
    final counts = missionCounts(record);
    if (counts.correct == 0 || counts.incorrect != 0 || counts.missed != 0) {
      return;
    }
    _post(
      account,
      'perfect:${record.levelId}',
      EcoTransactionType.perfect,
      rates.perfect,
      record.levelId,
      'First flawless mission',
      at,
      historical: historical,
    );
  }

  void _stages(
    EcoAccount account,
    Set<String> clears,
    DateTime at, {
    bool historical = false,
  }) {
    for (final stage in campaignStages.entries) {
      if (stage.value.every(clears.contains)) {
        _post(
          account,
          'stage:${stage.key}',
          EcoTransactionType.stage,
          rates.stage,
          stage.key,
          'Campaign stage completed',
          at,
          historical: historical,
        );
      }
    }
  }

  void levels(
    EcoAccount account,
    int xp,
    DateTime at, {
    bool historical = false,
  }) {
    for (var level = 2; level <= playerLevelFor(xp); level++) {
      _post(
        account,
        'level:$level',
        EcoTransactionType.level,
        rates.level,
        '$level',
        'Reached level $level',
        at,
        historical: historical,
      );
    }
    for (final entry in levelRewards.entries) {
      if (entry.key <= playerLevelFor(xp)) {
        account.owned.putIfAbsent(
          entry.value.$1,
          () => CosmeticOwnership('Level ${entry.key}', at.toUtc()),
        );
      }
    }
  }

  LevelCelebration? takeCelebration(
    EcoAccount account,
    List<SortingReceipt> receipts,
  ) {
    final level = playerLevelFor(totalXp(receipts, account));
    if (level <= account.celebratedLevel) return null;
    final previous = account.celebratedLevel;
    account.celebratedLevel = level;
    final coins = account.history
        .where(
          (entry) =>
              entry.type == EcoTransactionType.level &&
              int.parse(entry.source) > previous,
        )
        .fold(0, (sum, entry) => sum + entry.amount);
    return LevelCelebration(previous, level, coins);
  }

  void _post(
    EcoAccount account,
    String key,
    EcoTransactionType type,
    int amount,
    String source,
    String description,
    DateTime at, {
    bool historical = false,
  }) {
    if (amount > 0) {
      account.post(
        key,
        historical ? EcoTransactionType.migration : type,
        amount,
        source,
        historical ? 'Historical $description' : description,
        at,
      );
    }
  }
}

final campaignStages = <String, List<String>>{
  for (final stage
      in campaignLevels.values
          .map((entry) => entry.$2.stage?.id)
          .nonNulls
          .toSet())
    stage: [
      for (final entry in campaignLevels.entries)
        if (entry.value.$2.stage?.id == stage) entry.key,
    ],
};

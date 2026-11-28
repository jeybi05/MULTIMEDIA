import 'dart:math' as math;

import '../data/local_sorting_progress.dart';
import '../leaderboard/services/ranking_period.dart';
import '../models/lobby_data.dart';
import 'economy_account.dart';
import 'reward_policy.dart';

enum DailyObjective { correct, clear, accurate, flawless }

enum DailyState { notStarted, inProgress, claimable, claimed, expired }

class DailyTemplate {
  const DailyTemplate(
    this.id,
    this.objective,
    this.target,
    this.text,
    this.xp,
    this.coins,
  );
  final String id, text;
  final DailyObjective objective;
  final int target, xp, coins;

  int count(SortingReceipt entry) {
    final counts = missionCounts(entry);
    final total = counts.correct + counts.incorrect + counts.missed;
    return switch (objective) {
      DailyObjective.correct => counts.correct,
      DailyObjective.clear => entry.completed ? 1 : 0,
      DailyObjective.accurate =>
        entry.completed && total > 0 && counts.correct * 100 >= total * 80
            ? 1
            : 0,
      DailyObjective.flawless =>
        entry.completed &&
                counts.correct > 0 &&
                counts.incorrect == 0 &&
                counts.missed == 0
            ? 1
            : 0,
    };
  }
}

const dailyPools = <GameMode, List<DailyTemplate>>{
  GameMode.catcher: [
    DailyTemplate(
      'sort-15',
      DailyObjective.correct,
      15,
      'Sort 15 items correctly',
      25,
      50,
    ),
    DailyTemplate(
      'sort-30',
      DailyObjective.correct,
      30,
      'Sort 30 items correctly',
      45,
      90,
    ),
    DailyTemplate(
      'catcher-clear',
      DailyObjective.clear,
      1,
      'Clear a Waste Catcher level',
      30,
      65,
    ),
    DailyTemplate(
      'catcher-80',
      DailyObjective.accurate,
      1,
      'Clear a level with 80% accuracy',
      50,
      100,
    ),
  ],
  GameMode.maze: [
    DailyTemplate(
      'maze-clear',
      DailyObjective.clear,
      1,
      'Clear a Living Maze level',
      30,
      65,
    ),
    DailyTemplate(
      'maze-deliver',
      DailyObjective.correct,
      8,
      'Deliver eight items correctly',
      35,
      75,
    ),
    DailyTemplate(
      'maze-80',
      DailyObjective.accurate,
      1,
      'Clear a maze with 80% accuracy',
      45,
      90,
    ),
    DailyTemplate(
      'maze-flawless',
      DailyObjective.flawless,
      1,
      'Clear a maze without incorrect deliveries',
      50,
      100,
    ),
  ],
  GameMode.quiz: [
    DailyTemplate(
      'quiz-5',
      DailyObjective.correct,
      5,
      'Answer five questions correctly',
      25,
      50,
    ),
    DailyTemplate(
      'quiz-10',
      DailyObjective.correct,
      10,
      'Answer ten questions correctly',
      45,
      90,
    ),
    DailyTemplate(
      'quiz-clear',
      DailyObjective.clear,
      1,
      'Clear an Eco Quiz mission',
      30,
      65,
    ),
    DailyTemplate(
      'quiz-flawless',
      DailyObjective.flawless,
      1,
      'Clear a quiz without incorrect answers',
      50,
      100,
    ),
  ],
};

const dailyBonusXp = 75;
const dailyBonusCoins = 150;
const dailyClaimDays = 2;
const historyDays = 14;

class DailyTask {
  const DailyTask(this.mode, this.template, this.current, this.state);
  final GameMode mode;
  final DailyTemplate template;
  final int current;
  final DailyState state;
  bool get completed => current >= template.target;
}

class DailyBoard {
  const DailyBoard(
    this.day,
    this.tasks,
    this.bonusClaimed,
    this.expired,
    this.bonusEligible,
  );
  final DateTime day;
  final List<DailyTask> tasks;
  final bool bonusClaimed, expired, bonusEligible;
  bool get bonusReady => bonusEligible && !bonusClaimed;
  bool get hasReward =>
      bonusReady || tasks.any((task) => task.state == DailyState.claimable);
  String get id => day.toIso8601String().substring(0, 10);
  DateTime get reset =>
      day.add(const Duration(days: 1)).subtract(manilaUtcOffset);
  int get completed => tasks.where((task) => task.completed).length;
  int get claimed =>
      tasks.where((task) => task.state == DailyState.claimed).length;
  int get xp => tasks
      .where((task) => task.state == DailyState.claimed)
      .fold(
        bonusClaimed ? dailyBonusXp : 0,
        (sum, task) => sum + task.template.xp,
      );
  int get coins => tasks
      .where((task) => task.state == DailyState.claimed)
      .fold(
        bonusClaimed ? dailyBonusCoins : 0,
        (sum, task) => sum + task.template.coins,
      );
}

class DailySnapshot {
  const DailySnapshot(this.active, this.history);
  final DailyBoard active;
  final List<DailyBoard> history;
}

class DailyService {
  const DailyService(this.progress);
  final LocalSortingProgress progress;

  Future<DailyBoard> preview() async {
    final account = (await progress.readEconomy())!;
    final day = currentDay(account, progress.now());
    return _board(account, await progress.read(), day, day);
  }

  static DateTime currentDay(EcoAccount account, DateTime now) {
    final current = manilaDay(now);
    final watermark = DateTime.tryParse('${account.latestDailyDate}T00:00:00Z');
    return watermark != null && watermark.isAfter(current)
        ? watermark
        : current;
  }

  static String _key(String date, GameMode mode) => 'daily:$date:${mode.name}';

  DailyBoard _board(
    EcoAccount account,
    Iterable<SortingReceipt> receipts,
    DateTime day,
    DateTime current,
  ) {
    final date = day.toIso8601String().substring(0, 10);
    final expired = current.difference(day).inDays > dailyClaimDays;
    final valid = <String, SortingReceipt>{
      for (final entry in receipts)
        if (isCampaignReceipt(entry) &&
            entry.result['dailyEligible'] == true &&
            manilaDate(entry.at) == date)
          entry.id: entry,
    }.values;
    final seed = day.difference(DateTime.utc(1970)).inDays;
    final tasks = [
      for (final mode in GameMode.values)
        () {
          final pool = dailyPools[mode]!;
          final template =
              pool[(seed ~/ (mode.index + 1) + mode.index) % pool.length];
          final count = math.min(
            template.target,
            valid
                .where((entry) => campaignLevels[entry.levelId]?.$1 == mode)
                .fold(0, (sum, entry) => sum + template.count(entry)),
          );
          final state = account.has(_key(date, mode))
              ? DailyState.claimed
              : expired
              ? DailyState.expired
              : count >= template.target
              ? DailyState.claimable
              : count > 0
              ? DailyState.inProgress
              : DailyState.notStarted;
          return DailyTask(mode, template, count, state);
        }(),
    ];
    return DailyBoard(
      day,
      tasks,
      account.has('daily-bonus:$date'),
      expired,
      !expired && tasks.every((task) => task.state == DailyState.claimed),
    );
  }

  Future<DailySnapshot> load() async {
    late DailySnapshot result;
    await progress.changeEconomy((account, receipts) {
      final today = currentDay(account, progress.now());
      account.latestDailyDate = today.toIso8601String().substring(0, 10);
      result = DailySnapshot(
        _board(account, receipts, today, today),
        [
              for (var age = 1; age < historyDays; age++)
                _board(
                  account,
                  receipts,
                  today.subtract(Duration(days: age)),
                  today,
                ),
            ]
            .where(
              (day) => day.tasks.any(
                (task) => task.current > 0 || task.state == DailyState.claimed,
              ),
            )
            .toList(),
      );
    });
    return result;
  }

  Future<bool> claim(DateTime day, {GameMode? mode}) async {
    final now = progress.now();
    var granted = false;
    await progress.changeEconomy((account, receipts) {
      final today = currentDay(account, now);
      final board = _board(account, receipts, day, today);
      if (day.isAfter(today) || board.expired) return;
      final task = board.tasks.where((task) => task.mode == mode).firstOrNull;
      if (mode == null
          ? !board.bonusReady
          : task?.state != DailyState.claimable) {
        return;
      }
      final key = mode == null
          ? 'daily-bonus:${board.id}'
          : _key(board.id, mode);
      granted = account.post(
        key,
        mode == null ? EcoTransactionType.bonus : EcoTransactionType.daily,
        task?.template.coins ?? dailyBonusCoins,
        task?.template.id ?? board.id,
        task?.template.text ?? 'Daily completion bonus',
        now,
      );
      if (granted) {
        account.rewardXp += task?.template.xp ?? dailyBonusXp;
        account.latestDailyDate = today.toIso8601String().substring(0, 10);
        final rewards = progress.rewards!;
        rewards.levels(account, rewards.totalXp(receipts, account), now);
      }
    });
    return granted;
  }
}

import '../models/leaderboard_models.dart';

/// Provisional competition timezone for Philippine deployment (Asia/Manila, UTC+08:00).
const Duration manilaUtcOffset = Duration(hours: 8);

class RankingPeriodWindow {
  const RankingPeriodWindow({this.startUtc, this.endUtc});

  /// Inclusive UTC start boundary, or null for All Time.
  final DateTime? startUtc;

  /// Exclusive UTC end boundary, or null for All Time.
  final DateTime? endUtc;

  bool contains(DateTime? timestamp) {
    if (startUtc == null || endUtc == null) return true;
    if (timestamp == null) return false;
    final utc = timestamp.toUtc();
    return !utc.isBefore(startUtc!) && utc.isBefore(endUtc!);
  }
}

class RankingPeriodCalculator {
  const RankingPeriodCalculator({this.offset = manilaUtcOffset});

  final Duration offset;

  RankingPeriodWindow windowFor(RankingPeriod period, DateTime nowUtc) {
    if (period == RankingPeriod.allTime) {
      return const RankingPeriodWindow();
    }
    final local = nowUtc.toUtc().add(offset);
    final DateTime localStart;
    final DateTime localEnd;

    switch (period) {
      case RankingPeriod.daily:
        localStart = DateTime.utc(local.year, local.month, local.day);
        localEnd = localStart.add(const Duration(days: 1));
      case RankingPeriod.weekly:
        final daysSinceMonday = local.weekday - DateTime.monday;
        final todayStart = DateTime.utc(local.year, local.month, local.day);
        localStart = todayStart.subtract(Duration(days: daysSinceMonday));
        localEnd = localStart.add(const Duration(days: 7));
      case RankingPeriod.monthly:
        localStart = DateTime.utc(local.year, local.month, 1);
        localEnd = DateTime.utc(local.year, local.month + 1, 1);
      case RankingPeriod.allTime:
        return const RankingPeriodWindow();
    }

    return RankingPeriodWindow(
      startUtc: localStart.subtract(offset),
      endUtc: localEnd.subtract(offset),
    );
  }
}

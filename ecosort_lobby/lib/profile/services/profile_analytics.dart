import '../../data/local_sorting_progress.dart';
import '../../guide/models/archive_models.dart';
import '../../guide/services/archive_evidence.dart';
import '../../leaderboard/services/ranking_period.dart';
import '../../maze/maze_levels.dart';
import '../../models/level_definition.dart';
import '../../models/lobby_data.dart';
import '../../models/maze_material.dart';
import '../../quiz/quiz_levels.dart';
import '../../quiz/quiz_question.dart';
import '../../data/mock_waste_catcher_levels.dart';
import '../models/profile_models.dart';

class ProfileAnalyticsService {
  const ProfileAnalyticsService();

  static final Map<String, ({GameMode mode, int number, String title, String stage})>
  _levelIndex = _buildLevelIndex();

  static Map<String, ({GameMode mode, int number, String title, String stage})>
  _buildLevelIndex() {
    final map = <String, ({GameMode mode, int number, String title, String stage})>{};
    for (final (i, lvl) in mockWasteCatcherLevels.indexed) {
      map[lvl.id] = (
        mode: GameMode.catcher,
        number: i + 1,
        title: lvl.title,
        stage: lvl.stage?.name ?? 'Sorting Depot',
      );
    }
    for (final (i, lvl) in mazeLevels.indexed) {
      map[lvl.definition.id] = (
        mode: GameMode.maze,
        number: i + 1,
        title: lvl.definition.title,
        stage: lvl.definition.stage?.name ?? 'Living Maze',
      );
    }
    for (final (i, lvl) in quizLevels.indexed) {
      map[lvl.definition.id] = (
        mode: GameMode.quiz,
        number: i + 1,
        title: lvl.definition.title,
        stage: lvl.definition.stage?.name ?? 'Field Laboratory',
      );
    }
    return map;
  }

  List<GameHistoryEntry> buildHistory(Iterable<SortingReceipt> receipts) {
    final seen = <String>{};
    final list = <GameHistoryEntry>[];
    for (final receipt in receipts) {
      if (!seen.add(receipt.id)) continue;
      final meta = _levelIndex[receipt.levelId];
      if (meta == null) continue;
      final payload = receipt.result;
      if (payload['practice'] == true || payload['tutorial'] == true) continue;

      int? correct;
      int? incorrect;
      int? missed;
      int? combo;
      double? accuracy;
      bool hasEvidence = false;

      switch (meta.mode) {
        case GameMode.catcher:
          final c = payload['correct'];
          final inc = payload['incorrect'];
          final m = payload['missed'];
          if (c is int && inc is int && m is int) {
            correct = c;
            incorrect = inc;
            missed = m;
            final total = c + inc + m;
            accuracy = total == 0 ? null : (c * 100.0) / total;
          }
          if (payload['bestCombo'] is int) combo = payload['bestCombo'] as int;
          hasEvidence = (payload['events'] as List?)?.isNotEmpty == true;
        case GameMode.maze:
          final c = payload['correct'];
          final inc = payload['incorrect'];
          if (c is int && inc is int) {
            correct = c;
            incorrect = inc;
            final total = c + inc;
            accuracy = total == 0 ? null : (c * 100.0) / total;
          }
          if (payload['bestCombo'] is int) combo = payload['bestCombo'] as int;
          hasEvidence = (payload['deliveries'] as List?)?.isNotEmpty == true;
        case GameMode.quiz:
          final outcomes = payload['outcomes'] as List<dynamic>? ?? const [];
          if (outcomes.isNotEmpty) {
            var c = 0;
            var inc = 0;
            for (final raw in outcomes) {
              if (raw is Map && raw['mark'] is String) {
                if (raw['mark'] == 'correct') c++;
                if (raw['mark'] == 'incorrect') inc++;
              }
            }
            correct = c;
            incorrect = inc;
            final total = c + inc;
            accuracy = total == 0 ? null : (c * 100.0) / total;
            hasEvidence = true;
          } else if (payload['accuracy'] is num) {
            accuracy = (payload['accuracy'] as num).toDouble();
          }
          if (payload['bestStreak'] is int) combo = payload['bestStreak'] as int;
      }

      final durationMs = payload['durationMs'];
      list.add(
        GameHistoryEntry(
          receipt: receipt,
          mode: meta.mode,
          levelNumber: meta.number,
          levelTitle: meta.title,
          stageName: meta.stage,
          playedAt: receipt.at.toUtc(),
          accuracy: accuracy,
          correct: correct,
          incorrect: incorrect,
          missed: missed,
          bestCombo: combo,
          duration:
              durationMs is int && durationMs > 0 ? Duration(milliseconds: durationMs) : null,
          hasDetailedEvidence: hasEvidence,
        ),
      );
    }
    list.sort((a, b) => b.playedAt.compareTo(a.playedAt));
    return list;
  }

  List<GameHistoryEntry> filterPerformance(
    List<GameHistoryEntry> history, {
    GameMode? mode,
    required PerformancePeriod period,
    required DateTime nowUtc,
  }) {
    final localNow = nowUtc.toUtc().add(manilaUtcOffset);
    final DateTime? cutoffUtc = switch (period) {
      PerformancePeriod.allTime => null,
      PerformancePeriod.today =>
        DateTime.utc(localNow.year, localNow.month, localNow.day)
            .subtract(manilaUtcOffset),
      PerformancePeriod.last7Days =>
        DateTime.utc(localNow.year, localNow.month, localNow.day)
            .subtract(const Duration(days: 6))
            .subtract(manilaUtcOffset),
      PerformancePeriod.last30Days =>
        DateTime.utc(localNow.year, localNow.month, localNow.day)
            .subtract(const Duration(days: 29))
            .subtract(manilaUtcOffset),
    };

    return [
      for (final entry in history)
        if ((mode == null || entry.mode == mode) &&
            (cutoffUtc == null || !entry.playedAt.isBefore(cutoffUtc)))
          entry,
    ];
  }

  PerformanceSnapshot computePerformance(List<GameHistoryEntry> entries) {
    final completed = entries.where((e) => e.completed).length;
    final failed = entries.length - completed;
    final totalScore = entries.fold<int>(0, (s, e) => s + e.score);
    int? best;
    var correctSum = 0;
    var incorrectSum = 0;
    var missedSum = 0;
    var denominatorSum = 0;
    var duration = Duration.zero;

    for (final entry in entries) {
      if (best == null || entry.score > best) best = entry.score;
      if (entry.duration != null) duration += entry.duration!;
      final c = entry.correct;
      final inc = entry.incorrect;
      final m = entry.missed ?? 0;
      if (c != null && inc != null) {
        correctSum += c;
        incorrectSum += inc;
        missedSum += m;
        denominatorSum += c + inc + (entry.mode == GameMode.catcher ? m : 0);
      }
    }

    final chrono = entries.take(10).toList().reversed.toList();
    final trends = [
      for (final (i, e) in chrono.indexed)
        PerformanceTrendPoint(
          label: 'R${i + 1}',
          score: e.score,
          accuracy: e.accuracy,
          at: e.playedAt,
          sessionId: e.sessionId,
          mode: e.mode,
          levelNumber: e.levelNumber,
          levelTitle: e.levelTitle,
          completed: e.completed,
        ),
    ];

    return PerformanceSnapshot(
      totalSessions: entries.length,
      completedSessions: completed,
      failedSessions: failed,
      totalScore: totalScore,
      bestScore: best,
      averageScore: entries.isEmpty ? null : totalScore / entries.length,
      overallAccuracy:
          denominatorSum == 0 ? null : (correctSum * 100.0) / denominatorSum,
      totalCorrect: correctSum,
      totalIncorrect: incorrectSum,
      totalMissed: missedSum,
      totalDuration: duration,
      trends: trends,
    );
  }

  StationMasteryData computeStationMastery(
    ModeProgress modeProgress,
    List<GameHistoryEntry> allHistory,
  ) {
    final mode = modeProgress.game.mode;
    final entries = allHistory.where((e) => e.mode == mode).toList();
    final perf = computePerformance(entries);
    int? highestCombo;
    for (final e in entries) {
      if (e.bestCombo != null && (highestCombo == null || e.bestCombo! > highestCombo)) {
        highestCombo = e.bestCombo;
      }
    }

    final catMap = <WasteClassification, ({int correct, int attempts})>{};
    final matMap = <MazeMaterial, ({int correct, int attempts})>{};
    final quizMap = <QuizKind, ({int correct, int attempts})>{};

    for (final e in entries) {
      final payload = e.receipt.result;
      if (mode == GameMode.catcher && payload['events'] is List) {
        for (final raw in payload['events'] as List) {
          if (raw is! Map) continue;
          final catName = raw['correct'] as String?;
          final outcome = raw['outcome'] as String?;
          final cat = WasteClassification.values
              .where((c) => c.name == catName)
              .firstOrNull;
          if (cat == null || outcome == null) continue;
          final prev = catMap[cat] ?? (correct: 0, attempts: 0);
          catMap[cat] = (
            correct: prev.correct + (outcome == 'correct' ? 1 : 0),
            attempts: prev.attempts + 1,
          );
        }
      } else if (mode == GameMode.maze && payload['deliveries'] is List) {
        for (final raw in payload['deliveries'] as List) {
          if (raw is! Map) continue;
          final matName = raw['expected'] as String?;
          final outcome = raw['outcome'] as String?;
          final mat = MazeMaterial.values
              .where((m) => m.name == matName)
              .firstOrNull;
          if (mat == null || outcome == null || outcome == 'unfinished') continue;
          final prev = matMap[mat] ?? (correct: 0, attempts: 0);
          matMap[mat] = (
            correct: prev.correct + (outcome == 'correct' ? 1 : 0),
            attempts: prev.attempts + 1,
          );
        }
      } else if (mode == GameMode.quiz && payload['outcomes'] is List) {
        for (final raw in payload['outcomes'] as List) {
          if (raw is! Map) continue;
          final typeName = raw['type'] as String?;
          final mark = raw['mark'] as String?;
          final kind = QuizKind.values.where((k) => k.name == typeName).firstOrNull;
          if (kind == null || mark == null || mark == 'unanswered') continue;
          final prev = quizMap[kind] ?? (correct: 0, attempts: 0);
          quizMap[kind] = (
            correct: prev.correct + (mark == 'correct' ? 1 : 0),
            attempts: prev.attempts + 1,
          );
        }
      }
    }

    return StationMasteryData(
      mode: mode,
      levelsCleared: modeProgress.cleared,
      totalLevels: modeProgress.totalPublishedLevels,
      starsEarned: modeProgress.stars,
      maxStars: modeProgress.maxStars,
      personalBestScore: perf.bestScore ?? modeProgress.personalBestScore,
      correctCount: perf.totalCorrect,
      incorrectCount: perf.totalIncorrect,
      missedCount: perf.totalMissed,
      accuracy: perf.overallAccuracy,
      highestCombo: highestCombo,
      categoryBreakdown: catMap,
      materialBreakdown: matMap,
      quizKindBreakdown: quizMap,
    );
  }

  List<PersonalRecordItem> computeRecords(List<GameHistoryEntry> history) {
    final eligible = history.where((e) => e.completed).toList();
    if (eligible.isEmpty) return const [];

    final records = <PersonalRecordItem>[];

    void addBestForMode(GameMode mode, String title) {
      final modeEntries = eligible.where((e) => e.mode == mode).toList();
      if (modeEntries.isEmpty) return;
      modeEntries.sort((a, b) => b.score.compareTo(a.score));
      final top = modeEntries.first;
      records.add(
        PersonalRecordItem(
          title: title,
          value: '${top.score} pts',
          mode: mode,
          missionTitle: 'L${top.levelNumber} · ${top.levelTitle}',
          recordedAt: top.playedAt,
          entry: top,
        ),
      );
    }

    addBestForMode(GameMode.catcher, 'Highest Waste Catcher Score');
    addBestForMode(GameMode.maze, 'Highest Living Maze Score');
    addBestForMode(GameMode.quiz, 'Highest Eco Quiz Score');

    final withAcc = eligible.where((e) => e.accuracy != null).toList();
    if (withAcc.isNotEmpty) {
      withAcc.sort((a, b) => b.accuracy!.compareTo(a.accuracy!));
      final top = withAcc.first;
      records.add(
        PersonalRecordItem(
          title: 'Best Mission Accuracy',
          value: '${top.accuracy!.round()}%',
          mode: top.mode,
          missionTitle: 'L${top.levelNumber} · ${top.levelTitle}',
          recordedAt: top.playedAt,
          entry: top,
        ),
      );
    }

    final withCombo = eligible.where((e) => (e.bestCombo ?? 0) > 0).toList();
    if (withCombo.isNotEmpty) {
      withCombo.sort((a, b) => b.bestCombo!.compareTo(a.bestCombo!));
      final top = withCombo.first;
      records.add(
        PersonalRecordItem(
          title: 'Longest Streak / Combo',
          value: '${top.bestCombo}×',
          mode: top.mode,
          missionTitle: 'L${top.levelNumber} · ${top.levelTitle}',
          recordedAt: top.playedAt,
          entry: top,
        ),
      );
    }

    final withDuration = eligible
        .where((e) => e.duration != null && e.duration! > Duration.zero)
        .toList();
    if (withDuration.isNotEmpty) {
      withDuration.sort((a, b) => a.duration!.compareTo(b.duration!));
      final fastest = withDuration.first;
      records.add(
        PersonalRecordItem(
          title: 'Fastest Eligible Clear',
          value: '${fastest.duration!.inSeconds}s',
          mode: fastest.mode,
          missionTitle: 'L${fastest.levelNumber} · ${fastest.levelTitle}',
          recordedAt: fastest.playedAt,
          entry: fastest,
        ),
      );
    }

    return records;
  }

  List<CategoryInsight> computeClassificationInsights(ArchiveSnapshot archive) {
    return [
      for (final category in WasteClassification.values)
        () {
          final items = archive.forCategory(category);
          final correct = items.fold(0, (s, i) => s + i.stats.correct);
          final incorrect = items.fold(0, (s, i) => s + i.stats.incorrect);
          final attempts = correct + incorrect;
          return CategoryInsight(
            label: category.label,
            category: category,
            attempts: attempts,
            correct: correct,
            incorrect: incorrect,
            accuracy: attempts == 0 ? null : (correct * 100.0) / attempts,
          );
        }(),
    ];
  }

  List<CategoryInsight> computeMaterialInsights(ArchiveSnapshot archive) {
    return [
      for (final material in MazeMaterial.values)
        () {
          final items = archive.specimens
              .where((s) => s.mazeMaterial == material)
              .toList();
          final correct = items.fold(0, (s, i) => s + i.stats.correct);
          final incorrect = items.fold(0, (s, i) => s + i.stats.incorrect);
          final attempts = correct + incorrect;
          return CategoryInsight(
            label: material.label,
            material: material,
            attempts: attempts,
            correct: correct,
            incorrect: incorrect,
            accuracy: attempts == 0 ? null : (correct * 100.0) / attempts,
          );
        }(),
    ];
  }

  Map<GameMode, PerformanceSnapshot> computeModeComparisons(
    List<GameHistoryEntry> history, {
    required PerformancePeriod period,
    required DateTime nowUtc,
  }) {
    return {
      for (final mode in GameMode.values)
        mode: computePerformance(
          filterPerformance(
            history,
            mode: mode,
            period: period,
            nowUtc: nowUtc,
          ),
        ),
    };
  }

  PerformanceInsightReport computePerformanceInsights(
    PerformanceSnapshot overall,
    Map<GameMode, PerformanceSnapshot> byMode,
  ) {
    if (overall.totalSessions == 0) {
      return const PerformanceInsightReport(
        hasSufficientData: false,
        observations: [
          'No recorded missions in this period yet. Play Waste Catcher, Living Maze, or Eco Quiz to generate performance insights.',
        ],
      );
    }

    final activeModes = [
      for (final entry in byMode.entries)
        if (entry.value.totalSessions > 0) entry,
    ];

    double rankScore(PerformanceSnapshot s) {
      final acc = s.overallAccuracy ?? 0;
      final comp = s.completionRate ?? 0;
      return acc * 0.65 + comp * 0.35;
    }

    GameMode? strongest;
    GameMode? practice;
    if (activeModes.isNotEmpty) {
      activeModes.sort((a, b) => rankScore(b.value).compareTo(rankScore(a.value)));
      if (activeModes.first.value.totalSessions >= 1 &&
          (activeModes.first.value.overallAccuracy != null ||
              activeModes.first.value.completedSessions > 0)) {
        strongest = activeModes.first.key;
      }
      if (activeModes.length >= 2) {
        practice = activeModes.last.key;
        if (practice == strongest) practice = null;
      } else if (activeModes.length == 1 &&
          ((activeModes.first.value.overallAccuracy ?? 100) < 70 ||
              (activeModes.first.value.completionRate ?? 100) < 60)) {
        practice = activeModes.first.key;
      }
    }

    final observations = <String>[];
    if (overall.overallAccuracy != null) {
      observations.add(
        'Weighted accuracy is ${overall.overallAccuracy!.round()}% across ${overall.totalCorrect} correct, ${overall.totalIncorrect} incorrect, and ${overall.totalMissed} missed actions.',
      );
    } else {
      observations.add(
        'Accuracy details are unavailable for older receipts lacking item-level counts.',
      );
    }

    if (overall.completionRate != null) {
      observations.add(
        '${overall.completedSessions} of ${overall.totalSessions} recorded missions were cleared (${overall.completionRate!.round()}% completion rate).',
      );
    }

    if (activeModes.length < 2) {
      observations.add(
        'More gameplay across multiple stations is needed for cross-mode comparison.',
      );
    }

    return PerformanceInsightReport(
      hasSufficientData: overall.totalSessions >= 2,
      strongestMode: strongest,
      practiceMode: practice,
      observations: observations,
    );
  }

  ProfileSnapshot buildSnapshot({
    required LobbyData lobby,
    required ArchiveSnapshot archive,
    required List<SortingReceipt> receipts,
  }) {
    final history = buildHistory(receipts);
    final overall = computePerformance(history);
    final stations = {
      for (final mode in lobby.modes)
        mode.game.mode: computeStationMastery(mode, history),
    };
    return ProfileSnapshot(
      lobby: lobby,
      archive: archive,
      history: history,
      overallPerformance: overall,
      stations: stations,
      records: computeRecords(history),
      classificationInsights: computeClassificationInsights(archive),
      materialInsights: computeMaterialInsights(archive),
      recommendations: const ArchiveEvidenceExtractor().recommendations(archive),
    );
  }
}

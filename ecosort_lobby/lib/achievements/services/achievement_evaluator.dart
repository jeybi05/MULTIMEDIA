import 'dart:math' as math;

import '../../data/local_sorting_progress.dart';
import '../../data/mock_waste_catcher_levels.dart';
import '../../guide/models/archive_models.dart';
import '../../maze/maze_levels.dart';
import '../../models/level_definition.dart';
import '../../models/lobby_data.dart';
import '../../models/maze_material.dart';
import '../../quiz/quiz_levels.dart';
import '../../quiz/quiz_question.dart';
import '../models/achievement_models.dart';

class AchievementEvidenceSummary {
  const AchievementEvidenceSummary({
    required this.completedLevelsTotal,
    required this.totalStars,
    required this.completedLevelsByMode,
    required this.completedSessions,
    required this.catcherCorrect,
    required this.catcherBestCombo,
    required this.catcherPerfectRun,
    required this.mazeCorrect,
    required this.mazeCleanRun,
    required this.mazeDeliveredMaterials,
    required this.quizCorrect,
    required this.quizPerfectRun,
    required this.quizSucceededKinds,
    required this.discoveredSpecimens,
    required this.masteredSpecimens,
    required this.classificationStats,
    this.earliestCompletedAt,
  });

  final int completedLevelsTotal;
  final int totalStars;
  final Map<GameMode, int> completedLevelsByMode;
  final int completedSessions;
  final int catcherCorrect;
  final int catcherBestCombo;
  final bool catcherPerfectRun;
  final int mazeCorrect;
  final bool mazeCleanRun;
  final Set<MazeMaterial> mazeDeliveredMaterials;
  final int quizCorrect;
  final bool quizPerfectRun;
  final Set<QuizKind> quizSucceededKinds;
  final int discoveredSpecimens;
  final int masteredSpecimens;
  final Map<WasteClassification, ({int correct, int attempts})>
  classificationStats;
  final DateTime? earliestCompletedAt;
}

class AchievementEvaluator {
  const AchievementEvaluator();

  static final Map<String, GameMode> _levelModeIndex = _buildLevelModeIndex();

  static Map<String, GameMode> _buildLevelModeIndex() {
    final map = <String, GameMode>{};
    for (final lvl in mockWasteCatcherLevels) {
      map[lvl.id] = GameMode.catcher;
    }
    for (final lvl in mazeLevels) {
      map[lvl.definition.id] = GameMode.maze;
    }
    for (final lvl in quizLevels) {
      map[lvl.definition.id] = GameMode.quiz;
    }
    return map;
  }

  AchievementEvidenceSummary extractEvidence({
    required LobbyData lobby,
    required ArchiveSnapshot archive,
    required Iterable<SortingReceipt> receipts,
  }) {
    final seenIds = <String>{};
    var completedSessions = 0;
    var catcherCorrect = 0;
    var catcherBestCombo = 0;
    var catcherPerfectRun = false;
    var mazeCorrect = 0;
    var mazeCleanRun = false;
    final mazeMaterials = <MazeMaterial>{};
    var quizCorrect = 0;
    var quizPerfectRun = false;
    final quizKinds = <QuizKind>{};
    DateTime? earliestCompleted;

    for (final receipt in receipts) {
      if (!seenIds.add(receipt.id)) continue;
      final mode = _levelModeIndex[receipt.levelId];
      if (mode == null) continue;
      final payload = receipt.result;
      if (payload['practice'] == true || payload['tutorial'] == true) continue;

      if (receipt.completed) {
        completedSessions++;
        final at = receipt.at.toUtc();
        if (earliestCompleted == null || at.isBefore(earliestCompleted)) {
          earliestCompleted = at;
        }
      }

      switch (mode) {
        case GameMode.catcher:
          final c = payload['correct'];
          final inc = payload['incorrect'];
          final m = payload['missed'];
          if (c is int && c > 0) catcherCorrect += c;
          if (payload['bestCombo'] is int) {
            catcherBestCombo = math.max(
              catcherBestCombo,
              payload['bestCombo'] as int,
            );
          }
          if (receipt.completed &&
              c is int &&
              inc is int &&
              m is int &&
              (c + inc + m) >= 5 &&
              inc == 0 &&
              m == 0) {
            catcherPerfectRun = true;
          }
        case GameMode.maze:
          final c = payload['correct'];
          final inc = payload['incorrect'];
          if (c is int && c > 0) mazeCorrect += c;
          if (receipt.completed &&
              c is int &&
              inc is int &&
              (c + inc) >= 2 &&
              inc == 0) {
            mazeCleanRun = true;
          }
          if (payload['deliveries'] is List) {
            for (final raw in payload['deliveries'] as List) {
              if (raw is! Map) continue;
              if (raw['outcome'] != 'correct') continue;
              final matName =
                  (raw['expected'] as String?) ?? (raw['material'] as String?);
              if (matName == null) continue;
              for (final mat in MazeMaterial.values) {
                if (mat.name == matName) mazeMaterials.add(mat);
              }
            }
          }
        case GameMode.quiz:
          final outcomes = payload['outcomes'];
          if (outcomes is List && outcomes.isNotEmpty) {
            var c = 0;
            var inc = 0;
            var unanswered = 0;
            for (final raw in outcomes) {
              if (raw is! Map) continue;
              final mark = raw['mark'];
              if (mark == 'correct') {
                c++;
                final kindName = raw['kind'];
                if (kindName is String) {
                  for (final k in QuizKind.values) {
                    if (k.name == kindName) quizKinds.add(k);
                  }
                }
              } else if (mark == 'incorrect') {
                inc++;
              } else {
                unanswered++;
              }
            }
            quizCorrect += c;
            if (receipt.completed &&
                c > 0 &&
                inc == 0 &&
                unanswered == 0) {
              quizPerfectRun = true;
            }
          }
      }
    }

    final completedByMode = <GameMode, int>{
      for (final mode in lobby.modes) mode.game.mode: mode.cleared,
    };

    final classificationStats =
        <WasteClassification, ({int correct, int attempts})>{};
    for (final cat in WasteClassification.values) {
      final specs = archive.forCategory(cat);
      var c = 0;
      var inc = 0;
      for (final s in specs) {
        c += s.stats.correct;
        inc += s.stats.incorrect;
      }
      classificationStats[cat] = (correct: c, attempts: c + inc);
    }

    return AchievementEvidenceSummary(
      completedLevelsTotal: lobby.completedLevels,
      totalStars: lobby.totalStars,
      completedLevelsByMode: completedByMode,
      completedSessions: completedSessions,
      catcherCorrect: catcherCorrect,
      catcherBestCombo: catcherBestCombo,
      catcherPerfectRun: catcherPerfectRun,
      mazeCorrect: mazeCorrect,
      mazeCleanRun: mazeCleanRun,
      mazeDeliveredMaterials: mazeMaterials,
      quizCorrect: quizCorrect,
      quizPerfectRun: quizPerfectRun,
      quizSucceededKinds: quizKinds,
      discoveredSpecimens: archive.discoveredCount,
      masteredSpecimens: archive.masteredCount,
      classificationStats: classificationStats,
      earliestCompletedAt: earliestCompleted,
    );
  }

  ({
    int current,
    int target,
    bool satisfied,
    List<AchievementConditionProgress> conditions,
  }) evaluateDefinition(
    AchievementDefinition def,
    AchievementEvidenceSummary ev,
  ) {
    switch (def.requirementType) {
      case AchievementRequirementType.campaignLevelsCompleted:
        return (
          current: math.min(ev.completedLevelsTotal, def.target),
          target: def.target,
          satisfied: ev.completedLevelsTotal >= def.target,
          conditions: [
            AchievementConditionProgress(
              label: 'Distinct levels cleared',
              current: ev.completedLevelsTotal,
              target: def.target,
            ),
          ],
        );
      case AchievementRequirementType.campaignStarsEarned:
        return (
          current: math.min(ev.totalStars, def.target),
          target: def.target,
          satisfied: ev.totalStars >= def.target,
          conditions: [
            AchievementConditionProgress(
              label: 'Campaign stars earned',
              current: ev.totalStars,
              target: def.target,
            ),
          ],
        );
      case AchievementRequirementType.modeLevelsCompleted:
        final mode = GameMode.values.firstWhere(
          (m) => m.name == def.secondaryParam,
          orElse: () => GameMode.catcher,
        );
        final count = ev.completedLevelsByMode[mode] ?? 0;
        return (
          current: math.min(count, def.target),
          target: def.target,
          satisfied: count >= def.target,
          conditions: [
            AchievementConditionProgress(
              label: '${mode.name.toUpperCase()} levels cleared',
              current: count,
              target: def.target,
            ),
          ],
        );
      case AchievementRequirementType.catcherCorrectActions:
        return (
          current: math.min(ev.catcherCorrect, def.target),
          target: def.target,
          satisfied: ev.catcherCorrect >= def.target,
          conditions: [
            AchievementConditionProgress(
              label: 'Correct Waste Catcher sorts',
              current: ev.catcherCorrect,
              target: def.target,
            ),
          ],
        );
      case AchievementRequirementType.catcherPerfectRun:
        final cur = ev.catcherPerfectRun ? 1 : 0;
        return (
          current: cur,
          target: 1,
          satisfied: ev.catcherPerfectRun,
          conditions: [
            AchievementConditionProgress(
              label: '100% accuracy run (5+ items)',
              current: cur,
              target: 1,
            ),
          ],
        );
      case AchievementRequirementType.catcherBestCombo:
        return (
          current: math.min(ev.catcherBestCombo, def.target),
          target: def.target,
          satisfied: ev.catcherBestCombo >= def.target,
          conditions: [
            AchievementConditionProgress(
              label: 'Highest recorded combo',
              current: ev.catcherBestCombo,
              target: def.target,
            ),
          ],
        );
      case AchievementRequirementType.mazeCorrectDeliveries:
        return (
          current: math.min(ev.mazeCorrect, def.target),
          target: def.target,
          satisfied: ev.mazeCorrect >= def.target,
          conditions: [
            AchievementConditionProgress(
              label: 'Correct Living Maze deliveries',
              current: ev.mazeCorrect,
              target: def.target,
            ),
          ],
        );
      case AchievementRequirementType.mazeCleanRun:
        final cur = ev.mazeCleanRun ? 1 : 0;
        return (
          current: cur,
          target: 1,
          satisfied: ev.mazeCleanRun,
          conditions: [
            AchievementConditionProgress(
              label: 'Zero-error Maze run (2+ items)',
              current: cur,
              target: 1,
            ),
          ],
        );
      case AchievementRequirementType.mazeAllMaterials:
        final cur = ev.mazeDeliveredMaterials.length;
        return (
          current: cur,
          target: def.target,
          satisfied: cur >= def.target,
          conditions: [
            AchievementConditionProgress(
              label: 'Maze material types delivered',
              current: cur,
              target: def.target,
            ),
          ],
        );
      case AchievementRequirementType.quizCorrectOutcomes:
        return (
          current: math.min(ev.quizCorrect, def.target),
          target: def.target,
          satisfied: ev.quizCorrect >= def.target,
          conditions: [
            AchievementConditionProgress(
              label: 'Correct Eco Quiz outcomes',
              current: ev.quizCorrect,
              target: def.target,
            ),
          ],
        );
      case AchievementRequirementType.quizPerfectRun:
        final cur = ev.quizPerfectRun ? 1 : 0;
        return (
          current: cur,
          target: 1,
          satisfied: ev.quizPerfectRun,
          conditions: [
            AchievementConditionProgress(
              label: '100% accuracy Eco Quiz clear',
              current: cur,
              target: 1,
            ),
          ],
        );
      case AchievementRequirementType.quizAllQuestionTypes:
        final cur = ev.quizSucceededKinds.length;
        return (
          current: cur,
          target: def.target,
          satisfied: cur >= def.target,
          conditions: [
            AchievementConditionProgress(
              label: 'Quiz question types mastered',
              current: cur,
              target: def.target,
            ),
          ],
        );
      case AchievementRequirementType.archiveDiscovered:
        return (
          current: math.min(ev.discoveredSpecimens, def.target),
          target: def.target,
          satisfied: ev.discoveredSpecimens >= def.target,
          conditions: [
            AchievementConditionProgress(
              label: 'Specimens discovered',
              current: ev.discoveredSpecimens,
              target: def.target,
            ),
          ],
        );
      case AchievementRequirementType.archiveMastered:
        return (
          current: math.min(ev.masteredSpecimens, def.target),
          target: def.target,
          satisfied: ev.masteredSpecimens >= def.target,
          conditions: [
            AchievementConditionProgress(
              label: 'Specimens mastered',
              current: ev.masteredSpecimens,
              target: def.target,
            ),
          ],
        );
      case AchievementRequirementType.classificationMastery:
        final cat = WasteClassification.values.firstWhere(
          (c) => c.name == def.secondaryParam,
          orElse: () => WasteClassification.biodegradable,
        );
        final stat = ev.classificationStats[cat] ?? (correct: 0, attempts: 0);
        final acc = stat.attempts == 0
            ? 0
            : ((stat.correct * 100.0) / stat.attempts).round();
        final ok = stat.attempts >= def.target && acc >= 80;
        return (
          current: math.min(stat.attempts, def.target),
          target: def.target,
          satisfied: ok,
          conditions: [
            AchievementConditionProgress(
              label: '${cat.label} attempts',
              current: stat.attempts,
              target: def.target,
            ),
            AchievementConditionProgress(
              label: '${cat.label} accuracy (%)',
              current: acc,
              target: 80,
            ),
          ],
        );
      case AchievementRequirementType.completedSessions:
        return (
          current: math.min(ev.completedSessions, def.target),
          target: def.target,
          satisfied: ev.completedSessions >= def.target,
          conditions: [
            AchievementConditionProgress(
              label: 'Completed eligible sessions',
              current: ev.completedSessions,
              target: def.target,
            ),
          ],
        );
      case AchievementRequirementType.allStationsCompleted:
        final c = (ev.completedLevelsByMode[GameMode.catcher] ?? 0) >= 20 ? 1 : 0;
        final m = (ev.completedLevelsByMode[GameMode.maze] ?? 0) >= 20 ? 1 : 0;
        final q = (ev.completedLevelsByMode[GameMode.quiz] ?? 0) >= 20 ? 1 : 0;
        final done = c + m + q;
        return (
          current: done,
          target: 3,
          satisfied: done == 3,
          conditions: [
            AchievementConditionProgress(
              label: 'Waste Catcher campaign',
              current: ev.completedLevelsByMode[GameMode.catcher] ?? 0,
              target: 20,
            ),
            AchievementConditionProgress(
              label: 'Living Maze campaign',
              current: ev.completedLevelsByMode[GameMode.maze] ?? 0,
              target: 20,
            ),
            AchievementConditionProgress(
              label: 'Eco Quiz campaign',
              current: ev.completedLevelsByMode[GameMode.quiz] ?? 0,
              target: 20,
            ),
          ],
        );
      case AchievementRequirementType.allCampaignStars:
        return (
          current: math.min(ev.totalStars, 180),
          target: 180,
          satisfied: ev.totalStars >= 180,
          conditions: [
            AchievementConditionProgress(
              label: 'Campaign stars earned',
              current: ev.totalStars,
              target: 180,
            ),
          ],
        );
      case AchievementRequirementType.outpostLegend:
        var masteries = 0;
        for (final cat in WasteClassification.values) {
          final st = ev.classificationStats[cat];
          if (st != null &&
              st.attempts >= 10 &&
              (st.correct * 100.0 / st.attempts) >= 80) {
            masteries++;
          }
        }
        final condCampaign = ev.completedLevelsTotal >= 60 ? 1 : 0;
        final condArchive = ev.discoveredSpecimens >= 40 ? 1 : 0;
        final condMastery = masteries >= 4 ? 1 : 0;
        final totalDone = condCampaign + condArchive + condMastery;
        return (
          current: totalDone,
          target: 3,
          satisfied: totalDone == 3,
          conditions: [
            AchievementConditionProgress(
              label: 'Campaign Completion',
              current: ev.completedLevelsTotal,
              target: 60,
            ),
            AchievementConditionProgress(
              label: 'Specimen Discovery',
              current: ev.discoveredSpecimens,
              target: 40,
            ),
            AchievementConditionProgress(
              label: 'Environmental Mastery',
              current: masteries,
              target: 4,
            ),
          ],
        );
    }
  }

  String? selectSuggestedFeaturedId(List<AchievementItemState> items) {
    // 1. Newly unlocked
    for (final item in items) {
      if (item.isNewlyUnlocked) return item.definition.id;
    }
    // 2. Claimable reward
    for (final item in items) {
      if (item.hasClaimableReward) return item.definition.id;
    }
    // 3. Closest to completion (among locked/in-progress)
    final inProg = items.where((i) => !i.isUnlocked && i.current > 0).toList()
      ..sort((a, b) => b.fraction.compareTo(a.fraction));
    if (inProg.isNotEmpty) return inProg.first.definition.id;
    // 4. First unlocked or beginner achievement
    final unlocked = items.where((i) => i.isUnlocked).toList();
    if (unlocked.isNotEmpty) return unlocked.last.definition.id;
    return items.isEmpty ? null : items.first.definition.id;
  }
}

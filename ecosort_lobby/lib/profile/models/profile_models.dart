import '../../data/local_sorting_progress.dart';
import '../../economy/cosmetic_catalog.dart';
import '../../economy/economy_account.dart';
import '../../guide/models/archive_models.dart';
import '../../models/level_definition.dart';
import '../../models/lobby_data.dart';
import '../../models/maze_material.dart';
import '../../quiz/quiz_question.dart';

class ExplorerAvatarOption {
  const ExplorerAvatarOption({
    required this.id,
    required this.name,
    required this.role,
    required this.asset,
  });

  final String id;
  final String name;
  final String role;
  final String asset;
}

List<ExplorerAvatarOption> profileAvatarOptions(EcoAccount? account) => [
  ...explorerAvatars,
  for (final item in cosmeticCatalog)
    if (item.slot == EquipmentSlot.playerAvatar &&
        !item.included &&
        account?.owned.containsKey(item.id) == true)
      ExplorerAvatarOption(
        id: item.id,
        name: item.name,
        role: item.rarity.label,
        asset: item.art!,
      ),
];

const explorerAvatars = <ExplorerAvatarOption>[
  ExplorerAvatarOption(
    id: 'mika',
    name: 'Mika Reyes',
    role: 'Coastal Ecologist',
    asset: 'assets/art/mika.webp',
  ),
  ExplorerAvatarOption(
    id: 'kai',
    name: 'Kai Navarro',
    role: 'Marine Conservationist',
    asset: 'assets/art/profile/avatar_kai.jpg',
  ),
  ExplorerAvatarOption(
    id: 'amara',
    name: 'Amara Santos',
    role: 'Botanical Researcher',
    asset: 'assets/art/profile/avatar_amara.jpg',
  ),
  ExplorerAvatarOption(
    id: 'mateo',
    name: 'Mateo Cruz',
    role: 'Materials Engineer',
    asset: 'assets/art/profile/avatar_mateo.jpg',
  ),
  ExplorerAvatarOption(
    id: 'lin',
    name: 'Lin Chen',
    role: 'Lab Analyst',
    asset: 'assets/art/profile/avatar_lin.jpg',
  ),
];

String careerTitleForLevel(int level) {
  if (level >= 10) return 'Tideglass Guardian';
  if (level >= 7) return 'Senior Ecologist';
  if (level >= 4) return 'Field Researcher';
  if (level >= 2) return 'Coastal Explorer';
  return 'Outpost Apprentice';
}

enum PerformancePeriod {
  allTime('All Time'),
  today('Today'),
  last7Days('Last 7 Days'),
  last30Days('Last 30 Days');

  const PerformancePeriod(this.label);
  final String label;
}

enum HistoryStatusFilter {
  all('All'),
  completed('Completed'),
  failed('Failed');

  const HistoryStatusFilter(this.label);
  final String label;
}

enum HistorySort {
  newest('Newest'),
  oldest('Oldest'),
  highestScore('Top Score'),
  highestAccuracy('Accuracy');

  const HistorySort(this.label);
  final String label;
}

class GameHistoryEntry {
  const GameHistoryEntry({
    required this.receipt,
    required this.mode,
    required this.levelNumber,
    required this.levelTitle,
    required this.stageName,
    required this.playedAt,
    this.accuracy,
    this.correct,
    this.incorrect,
    this.missed,
    this.bestCombo,
    this.duration,
    this.hasDetailedEvidence = false,
  });

  final SortingReceipt receipt;
  final GameMode mode;
  final int levelNumber;
  final String levelTitle;
  final String stageName;
  final DateTime playedAt;
  final double? accuracy;
  final int? correct;
  final int? incorrect;
  final int? missed;
  final int? bestCombo;
  final Duration? duration;
  final bool hasDetailedEvidence;

  String get sessionId => receipt.id;
  String get levelId => receipt.levelId;
  int get score => receipt.score;
  int get stars => receipt.stars;
  bool get completed => receipt.completed;
}

class PerformanceTrendPoint {
  const PerformanceTrendPoint({
    required this.label,
    required this.score,
    required this.accuracy,
    required this.at,
    this.sessionId = '',
    this.mode = GameMode.catcher,
    this.levelNumber = 1,
    this.levelTitle = '',
    this.completed = false,
  });

  final String label;
  final int score;
  final double? accuracy;
  final DateTime at;
  final String sessionId;
  final GameMode mode;
  final int levelNumber;
  final String levelTitle;
  final bool completed;
}

class PerformanceInsightReport {
  const PerformanceInsightReport({
    required this.hasSufficientData,
    required this.observations,
    this.strongestMode,
    this.practiceMode,
  });

  final bool hasSufficientData;
  final GameMode? strongestMode;
  final GameMode? practiceMode;
  final List<String> observations;
}

class PerformanceSnapshot {
  const PerformanceSnapshot({
    required this.totalSessions,
    required this.completedSessions,
    required this.failedSessions,
    required this.totalScore,
    required this.bestScore,
    required this.averageScore,
    required this.overallAccuracy,
    required this.totalCorrect,
    required this.totalIncorrect,
    required this.totalMissed,
    required this.totalDuration,
    required this.trends,
  });

  final int totalSessions;
  final int completedSessions;
  final int failedSessions;
  final int totalScore;
  final int? bestScore;
  final double? averageScore;
  final double? overallAccuracy;
  final int totalCorrect;
  final int totalIncorrect;
  final int totalMissed;
  final Duration totalDuration;
  final List<PerformanceTrendPoint> trends;

  double? get completionRate =>
      totalSessions == 0 ? null : (completedSessions * 100.0) / totalSessions;
}

class StationMasteryData {
  const StationMasteryData({
    required this.mode,
    required this.levelsCleared,
    required this.totalLevels,
    required this.starsEarned,
    required this.maxStars,
    required this.personalBestScore,
    required this.correctCount,
    required this.incorrectCount,
    required this.missedCount,
    required this.accuracy,
    required this.highestCombo,
    required this.categoryBreakdown,
    required this.materialBreakdown,
    required this.quizKindBreakdown,
  });

  final GameMode mode;
  final int levelsCleared;
  final int totalLevels;
  final int starsEarned;
  final int maxStars;
  final int? personalBestScore;
  final int correctCount;
  final int incorrectCount;
  final int missedCount;
  final double? accuracy;
  final int? highestCombo;
  final Map<WasteClassification, ({int correct, int attempts})>
  categoryBreakdown;
  final Map<MazeMaterial, ({int correct, int attempts})> materialBreakdown;
  final Map<QuizKind, ({int correct, int attempts})> quizKindBreakdown;
}

class PersonalRecordItem {
  const PersonalRecordItem({
    required this.title,
    required this.value,
    required this.mode,
    required this.missionTitle,
    required this.recordedAt,
    required this.entry,
  });

  final String title;
  final String value;
  final GameMode mode;
  final String missionTitle;
  final DateTime recordedAt;
  final GameHistoryEntry entry;
}

class CategoryInsight {
  const CategoryInsight({
    required this.label,
    required this.attempts,
    required this.correct,
    required this.incorrect,
    required this.accuracy,
    this.category,
    this.material,
  });

  final String label;
  final int attempts;
  final int correct;
  final int incorrect;
  final double? accuracy;
  final WasteClassification? category;
  final MazeMaterial? material;

  bool get hasEnoughEvidence => attempts >= 5;
}

class ProfileSnapshot {
  const ProfileSnapshot({
    required this.lobby,
    required this.archive,
    required this.history,
    required this.overallPerformance,
    required this.stations,
    required this.records,
    this.recordsError,
    required this.classificationInsights,
    required this.materialInsights,
    required this.recommendations,
  });

  final LobbyData lobby;
  final ArchiveSnapshot archive;
  final List<GameHistoryEntry> history;
  final PerformanceSnapshot overallPerformance;
  final Map<GameMode, StationMasteryData> stations;
  final List<PersonalRecordItem> records;
  final String? recordsError;
  final List<CategoryInsight> classificationInsights;
  final List<CategoryInsight> materialInsights;
  final List<LearningRecommendation> recommendations;
}

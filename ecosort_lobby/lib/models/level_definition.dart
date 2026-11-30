enum WasteClassification {
  biodegradable('Biodegradable'),
  recyclable('Recyclable'),
  residual('Residual'),
  special('Special Waste');

  const WasteClassification(this.label);
  final String label;
}

final class CampaignStage {
  const CampaignStage(this.id, this.name, this.order, this.art);

  final String id;
  final String name;
  final int order;
  final String art;
}

/// Catalog data supplied by the shared repository. Player results are separate.
final class LevelDefinition {
  const LevelDefinition({
    required this.id,
    required this.title,
    required this.difficulty,
    required this.description,
    this.objectives = const [],
    this.classifications = const [],
    this.published = true,
    this.enabled = true,
    this.maxStars = 3,
    this.unlockRequirement,
    this.completionRequirement,
    this.settings,
    this.stage,
    this.prerequisiteIds = const [],
  });

  final String id;
  final String title;
  final String difficulty;
  final String description;
  final List<String> objectives;
  final List<WasteClassification> classifications;
  final bool published;
  final bool enabled;
  final int maxStars;
  final String? unlockRequirement;
  final String? completionRequirement;
  final LevelSettings? settings;
  final CampaignStage? stage;
  final List<String> prerequisiteIds;

  LevelDefinition withPresentation({String? title, String? difficulty, bool? available}) =>
      LevelDefinition(
        id: id,
        title: title ?? this.title,
        difficulty: difficulty ?? this.difficulty,
        description: description,
        objectives: objectives,
        classifications: classifications,
        published: published,
        enabled: enabled && available != false,
        maxStars: maxStars,
        unlockRequirement: unlockRequirement,
        completionRequirement: completionRequirement,
        settings: settings,
        stage: stage,
        prerequisiteIds: prerequisiteIds,
      );
}

/// Published gameplay rules. Null fields also support informational levels.
final class LevelSettings {
  const LevelSettings({
    this.timeLimitSeconds,
    this.targetScore,
    this.requiredAccuracyPercent,
    this.startingLives,
    this.fallingSpeedLabel,
    this.fallingSpeed,
    this.spawn,
    this.minimumProcessed = 1,
    this.wasteItemIds = const [],
    this.scoring = const SortingRules(),
    this.starThresholds,
    this.xpReward,
    this.endWhenObjectivesMet = true,
  });

  final int? timeLimitSeconds;
  final int? targetScore;
  final double? requiredAccuracyPercent;
  final int? startingLives;
  final String? fallingSpeedLabel;
  final double? fallingSpeed;
  final SpawnRules? spawn;
  final int minimumProcessed;
  final List<String> wasteItemIds;
  final SortingRules scoring;
  final List<StarThreshold>? starThresholds;
  final int? xpReward;
  final bool endWhenObjectivesMet;
}

final class SpawnRules {
  const SpawnRules(this.interval, this.maxActive);

  final Duration interval;
  final int maxActive;
}

final class SortingRules {
  const SortingRules({
    this.correct = 100,
    this.incorrectPenalty = 25,
    this.missedPenalty = 15,
    this.incorrectLifeCost = 1,
    this.missedLifeCost = 1,
    this.comboMultipliers = const {3: 1.2, 5: 1.5, 10: 2},
    this.accuracyBonus = 0,
  });

  final int correct;
  final int incorrectPenalty;
  final int missedPenalty;
  final int incorrectLifeCost;
  final int missedLifeCost;
  final Map<int, double> comboMultipliers;
  final int accuracyBonus;
}

final class StarThreshold {
  const StarThreshold(this.score, this.accuracy, this.lives);

  final int score;
  final double accuracy;
  final int lives;
}

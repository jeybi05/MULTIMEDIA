import '../data/mock_waste_catalog.dart';
import '../data/waste_item_repository.dart';
import '../models/level_definition.dart';
import '../models/maze_material.dart';
import '../models/waste_item.dart';

const mazePanorama = 'assets/art/maze/living-maze.jpg';
const mazeStages = [
  CampaignStage(
    'maze-garden',
    'Garden Foundations',
    1,
    'assets/art/maze/garden.jpg',
  ),
  CampaignStage(
    'maze-coast',
    'Coastal Labyrinth',
    2,
    'assets/art/maze/coast.jpg',
  ),
  CampaignStage(
    'maze-research',
    'Research Gardens',
    3,
    'assets/art/maze/research.jpg',
  ),
  CampaignStage(
    'maze-mastery',
    'Living Maze Mastery',
    4,
    'assets/art/maze/mastery.jpg',
  ),
];

class MazeLevel {
  const MazeLevel({
    required this.definition,
    required this.seed,
    required this.columns,
    required this.rows,
    required this.materials,
    required this.itemIds,
    required this.requiredCorrect,
    required this.seconds,
    required this.lives,
    required this.targetScore,
    required this.accuracy,
    required this.rewardXp,
    required this.extraPassages,
    this.scoring = const SortingRules(),
  });

  final LevelDefinition definition;
  final int seed, columns, rows, requiredCorrect, seconds, lives;
  final int targetScore, accuracy, rewardXp, extraPassages;
  final List<MazeMaterial> materials;
  final List<String> itemIds;
  final SortingRules scoring;

  List<WasteItemDefinition> items(WasteItemRepository repository) => repository
      .resolve(itemIds)
      .where((item) => materials.contains(item.mazeMaterial))
      .toList();

  List<StarThreshold> get starThresholds => [
    StarThreshold(targetScore, accuracy.toDouble(), 1),
    StarThreshold(targetScore, (accuracy + 10).clamp(85, 95).toDouble(), 2),
    StarThreshold(targetScore + 20, 100, lives),
  ];
}

const _names = [
  'First Garden Path',
  'Material Discovery',
  'Recycling Crossroads',
  'Five-Way Garden',
  'Botanical Challenge',
  'Coastal Routes',
  'Seaside Sorting',
  'Lagoon Crossroads',
  'Mangrove Pathways',
  'Coastal Labyrinth',
  'Research Entrance',
  'Greenhouse Junction',
  'Material Investigation',
  'Botanical Network',
  'Research Challenge',
  'Master Garden',
  'Hidden Pathways',
  'Eco Navigation Trial',
  'Labyrinth Expert',
  'Living Maze Master',
];

const _seeds = [
  107,
  251,
  401,
  619,
  733,
  941,
  1153,
  1373,
  1559,
  1823,
  2063,
  2221,
  2423,
  2683,
  2903,
  3181,
  3373,
  3571,
  3779,
  4019,
];

final mazeLevels = List<MazeLevel>.unmodifiable([
  for (final (index, name) in _names.indexed) _makeLevel(index, name),
]);

MazeLevel? mazeLevelFor(String id) =>
    mazeLevels.where((level) => level.definition.id == id).firstOrNull;
String _id(int index) => 'maze-l${index + 1}';

MazeLevel _makeLevel(int index, String name) {
  final stage = mazeStages[index ~/ 5];
  final materialCount = switch (index) {
    0 => 2,
    1 => 3,
    2 => 4,
    _ => 5,
  };
  final materials = List<MazeMaterial>.unmodifiable(
    MazeMaterial.values.take(materialCount),
  );
  final columns = switch (stage.order) {
    1 => 7,
    2 => 9,
    _ => 11,
  };
  final rows = switch (stage.order) {
    1 => 9,
    2 => 11,
    3 => 13,
    _ => 15,
  };
  final requiredCorrect =
      materialCount + (stage.order - 1) + (index % 5 == 4 ? 1 : 0);
  final seconds =
      40 + requiredCorrect * (7 + stage.order * 3) + 5 * (index % 5);
  final accuracy = 60 + stage.order * 5;
  final score = requiredCorrect * 100 - 50;
  return MazeLevel(
    definition: LevelDefinition(
      id: _id(index),
      title: name,
      difficulty: const [
        'Beginner',
        'Intermediate',
        'Advanced',
        'Expert',
      ][stage.order - 1],
      description: const [
        'Follow limestone walks through the teaching garden.',
        'Read the junctions before crossing the coastal terraces.',
        'Guide the specimens around longer hedges and research plots.',
        'Find your route through the deepest part of the botanical park.',
      ][stage.order - 1],
      objectives: [
        'Deliver $requiredCorrect items correctly',
        'Earn $score points with $accuracy% accuracy',
        'Finish within $seconds seconds',
      ],
      stage: stage,
      prerequisiteIds: [if (index > 0) _id(index - 1)],
    ),
    seed: _seeds[index],
    columns: columns,
    rows: rows,
    materials: materials,
    itemIds: List.unmodifiable(
      wasteCatalog
          .where((item) => materials.contains(item.mazeMaterial))
          .map((item) => item.id),
    ),
    requiredCorrect: requiredCorrect,
    seconds: seconds,
    lives: switch (stage.order) {
      1 || 2 => 5,
      3 => 4,
      _ => 3,
    },
    targetScore: score,
    accuracy: accuracy,
    rewardXp: 90 + index * 10,
    extraPassages: switch (stage.order) {
      1 => 4,
      2 => 3,
      3 => 2,
      _ => 1,
    },
    scoring: SortingRules(
      comboMultipliers: index < 3 ? const {} : const {3: 1.2, 5: 1.5, 10: 2},
    ),
  );
}

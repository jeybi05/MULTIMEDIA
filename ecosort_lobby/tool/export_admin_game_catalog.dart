// Run from ecosort_lobby with dart tool/export_admin_game_catalog.dart.
import 'dart:convert';
import 'dart:io';

import 'package:ecosort/data/mock_waste_catalog.dart';
import 'package:ecosort/data/mock_waste_catcher_levels.dart';
import 'package:ecosort/maze/maze_levels.dart';
import 'package:ecosort/models/level_definition.dart';
import 'package:ecosort/models/maze_material.dart';
import 'package:ecosort/quiz/quiz_bank.dart';
import 'package:ecosort/quiz/quiz_levels.dart';
import 'package:ecosort/quiz/quiz_question.dart';

Map<String, Object?> scoring(SortingRules rules) => {
  'correctPoints': rules.correct,
  'incorrectPenalty': rules.incorrectPenalty,
  'missedPenalty': rules.missedPenalty,
  'comboMultipliers': rules.comboMultipliers.map(
    (threshold, multiplier) => MapEntry('$threshold', multiplier),
  ),
};

Map<String, Object?> level(
  LevelDefinition definition,
  Map<String, Object?> settings,
) => {
  'id': definition.id,
  'title': definition.title,
  'published': definition.published,
  'stage': definition.stage!.order,
  'settings': {'difficulty': definition.difficulty, ...settings},
};

Map<String, Object?> game(
  String title,
  String description,
  String instructions,
  int displayOrder,
  String art,
  List<String> objectives,
  List<Map<String, Object?>> levels,
) => {
  'general': {
    'title': title,
    'description': description,
    'instructions': instructions,
    'displayOrder': displayOrder,
    'thumbnail': 'assets/expedition/games/$art.jpg',
    'banner': 'assets/expedition/games/$art.jpg',
    'learningObjectives': objectives,
    'available': true,
    'maintenanceMessage': '',
  },
  'levels': levels,
};

void main() {
  final catalog = {
    'games': {
      'catcher': game(
        'Waste Catcher',
        'Sort falling items into four waste categories.',
        'Drag each item to the correct bin before it reaches the bottom.',
        1,
        'catcher',
        [
          'Recognize the four waste classifications.',
          'Sort accurately under time pressure.',
        ],
        [
          for (final definition in mockWasteCatcherLevels)
            if (definition.settings case final settings?)
              level(definition, {
                ...scoring(settings.scoring),
                'scoreFloor': 0,
                'seconds': settings.timeLimitSeconds,
                'lives': settings.startingLives,
                'fallingSpeed': settings.fallingSpeed,
                'spawnIntervalMs': settings.spawn?.interval.inMilliseconds,
                'itemIds': settings.wasteItemIds,
                'minimumProcessed': settings.minimumProcessed,
                'minimumAccuracy': settings.requiredAccuracyPercent,
                'targetScore': settings.targetScore,
              }),
        ],
      ),
      'maze': game(
        'Maze Waste Sorting',
        'Trace paths to five material-specific destinations across the campaign.',
        'Hold an item and guide it along a corridor to its material bay.',
        2,
        'maze',
        [
          'Recognize paper, organic material, plastic, glass, and metal.',
          'Navigate a valid path to the correct destination.',
        ],
        [
          for (final entry in mazeLevels)
            level(entry.definition, {
              ...scoring(entry.scoring),
              'templateId': entry.definition.id,
              'materials': entry.materials
                  .map((material) => material.name)
                  .toList(),
              'itemIds': entry.itemIds,
              'requiredMatches': entry.requiredCorrect,
              'seconds': entry.seconds,
              'minimumAccuracy': entry.accuracy,
              'targetScore': entry.targetScore,
              'theme': entry.definition.stage!.id,
            }),
        ],
      ),
      'quiz': game(
        'Eco Quiz',
        'Complete research missions using six educational question formats.',
        'Identify, match, or order answers, then review the explanation.',
        3,
        'quiz',
        [
          'Recognize waste and recoverable materials.',
          'Apply sorting and prevention guidance to field scenarios.',
        ],
        [
          for (final entry in quizLevels)
            level(entry.definition, {
              ...scoring(entry.rules),
              'seconds': entry.seconds,
              'minimumCorrect': entry.minimumCorrect,
              'minimumAccuracy': entry.minimumAccuracy,
              'targetScore': entry.target,
              'showExplanations': true,
              'allowReview': true,
              'slots': [
                for (final slot in entry.slots)
                  {
                    'kind': slot.kind.name,
                    'topic': slot.topic?.name,
                    'tag': slot.tag,
                  },
              ],
            }),
        ],
      ),
    },
    'items': [
      for (final item in wasteCatalog)
        if (item.enabled)
          {
            'id': item.id,
            'label': item.name,
            'material': item.mazeMaterial?.name,
          },
    ],
    'materials': {
      for (final material in MazeMaterial.values) material.name: material.label,
    },
    'quizFormats': {for (final kind in QuizKind.values) kind.name: kind.label},
    'quizTopics': {
      for (final topic in QuizTopic.values) topic.name: topic.label,
    },
    'questions': [
      for (final question in localQuizQuestions)
        if (question.active)
          {
            'kind': question.kind.name,
            'topic': question.topic.name,
            'tag': question.tag,
            'difficulty': question.difficulty,
          },
    ],
    'mazeThemes': {for (final stage in mazeStages) stage.id: stage.name},
  };
  File('../flutter_application_1/assets/expedition/games/game_catalog.json')
      .writeAsStringSync(
        '${const JsonEncoder.withIndent('  ').convert(catalog)}\n',
      );
}

// This web-admin tool reads the sibling mobile catalog without modifying it.
// ignore_for_file: avoid_relative_lib_imports

import 'dart:convert';
import 'dart:io';

import '../../ecosort_lobby/lib/data/mock_waste_catalog.dart';
import '../../ecosort_lobby/lib/data/mock_waste_catcher_levels.dart';
import '../../ecosort_lobby/lib/maze/maze_levels.dart';
import '../../ecosort_lobby/lib/models/level_definition.dart';
import '../../ecosort_lobby/lib/quiz/quiz_bank.dart';
import '../../ecosort_lobby/lib/quiz/quiz_levels.dart';
import '../../ecosort_lobby/lib/quiz/quiz_question.dart';

const _mobile = '../ecosort_lobby';
const _output = 'assets/expedition/games';

Map<String, Object?> _index(
  List<CampaignStage> stages,
  List<LevelDefinition> definitions,
  List<Map<String, Object?>> rewards,
) {
  return {
    'stages': [
      for (final stage in stages)
        {
          'id': stage.id,
          'name': stage.name,
          'order': stage.order,
          'banner': _copyBanner(stage),
          'prerequisiteIds': [
            if (stage.order > 1)
              definitions
                  .lastWhere((level) => level.stage!.order == stage.order - 1)
                  .id,
          ],
        },
    ],
    'levels': {
      for (final (index, level) in definitions.indexed)
        level.id: {
          'stageId': level.stage!.id,
          'description': level.description,
          'instructions': level.objectives.join('\n'),
          'prerequisiteIds': level.prerequisiteIds,
          'maxStars': level.maxStars,
          ...rewards[index],
        },
    },
  };
}

String _copyBanner(CampaignStage stage) {
  final suffix = stage.art.split('.').last;
  final path = '$_output/stages/${stage.id}.$suffix';
  File('$_mobile/${stage.art}').copySync(path);
  return path;
}

List<Map<String, Object?>> _thresholds(List<StarThreshold>? source) => [
  for (final threshold in source ?? const <StarThreshold>[])
    {
      'score': threshold.score,
      'accuracy': threshold.accuracy,
      'lives': threshold.lives,
    },
];

void main() {
  Directory('$_output/stages').createSync(recursive: true);
  final artworkItems = {
    for (final item in wasteCatalog)
      if (item.enabled && File('$_mobile/${item.asset}').existsSync()) item.id,
  };
  final data = {
    'wasteItemsWithArtwork': artworkItems.toList(),
    'quizQuestionsWithArtwork': [
      for (final question in localQuizQuestions)
        if (question.active &&
            (question.art == null ||
                File('$_mobile/${question.art}').existsSync()) &&
            (question.itemId == null ||
                artworkItems.contains(question.itemId)) &&
            (question.task is! MatchTask ||
                (question.task as MatchTask).answers.keys.every(
                  artworkItems.contains,
                )))
          {
            'kind': question.kind.name,
            'topic': question.topic.name,
            'tag': question.tag,
            'difficulty': question.difficulty,
          },
    ],
    'catcher': _index(sortingDepotStages, mockWasteCatcherLevels, [
      for (final level in mockWasteCatcherLevels)
        {
          'xpReward': level.settings!.xpReward,
          'starThresholds': _thresholds(level.settings!.starThresholds),
        },
    ]),
    'maze': _index(
      mazeStages,
      [for (final level in mazeLevels) level.definition],
      [
        for (final level in mazeLevels)
          {
            'xpReward': level.rewardXp,
            'starThresholds': _thresholds(level.starThresholds),
          },
      ],
    ),
    'quiz': _index(
      quizStages,
      [for (final level in quizLevels) level.definition],
      [
        for (final level in quizLevels) {'xpReward': level.xp},
      ],
    ),
  };
  File(
    '$_output/campaign_index.json',
  ).writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(data)}\n');
}

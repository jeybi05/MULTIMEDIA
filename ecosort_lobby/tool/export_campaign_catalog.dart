import 'dart:convert';
import 'dart:io';

import 'package:ecosort/data/mock_waste_catalog.dart';
import 'package:ecosort/data/mock_waste_catcher_levels.dart';
import 'package:ecosort/maze/maze_levels.dart';
import 'package:ecosort/models/level_definition.dart';
import 'package:ecosort/quiz/quiz_bank.dart';
import 'package:ecosort/quiz/quiz_levels.dart';
import 'package:ecosort/quiz/quiz_question.dart';

// Prints the catalog rows embedded in the campaign migration. Snapshot new
// rules in a new migration when changing the bundled campaign.
void main() {
  for (final (mode, count) in [
    ('catcher', mockWasteCatcherLevels.length),
    ('maze', mazeLevels.length),
    ('quiz', quizLevels.length),
  ]) {
    final rows = <String>[];
    for (var index = 0; index < count; index++) {
      final catcher = mode == 'catcher' ? mockWasteCatcherLevels[index] : null;
      final maze = mode == 'maze' ? mazeLevels[index] : null;
      final quiz = mode == 'quiz' ? quizLevels[index] : null;
      final level = catcher ?? maze?.definition ?? quiz!.definition;
      final settings = catcher?.settings;
      final rules = settings?.scoring ?? maze?.scoring ?? quiz!.rules;
      final scoring = {
        'correct': rules.correct,
        'incorrectPenalty': rules.incorrectPenalty,
        'missedPenalty': rules.missedPenalty,
        'incorrectLifeCost': rules.incorrectLifeCost,
        'missedLifeCost': rules.missedLifeCost,
        'combo': {
          for (final entry in rules.comboMultipliers.entries)
            entry.key.toString(): entry.value,
        },
        'accuracyBonus': rules.accuracyBonus,
      };
      final stage = level.stage!;
      final config = {
        'minimumProcessed':
            settings?.minimumProcessed ?? quiz?.slots.length ?? 0,
        'minimumCorrect': maze?.requiredCorrect ?? quiz?.minimumCorrect ?? 0,
        'score': settings?.targetScore ?? maze?.targetScore ?? quiz!.target,
        'accuracy':
            settings?.requiredAccuracyPercent ??
            maze?.accuracy ??
            quiz!.minimumAccuracy,
        'lives': settings?.startingLives ?? maze?.lives ?? quiz!.energy,
        'seconds': settings?.timeLimitSeconds ?? maze?.seconds ?? quiz?.seconds,
        'stars': [
          for (final StarThreshold t
              in settings?.starThresholds ?? maze?.starThresholds ?? const [])
            [t.score, t.accuracy, t.lives],
        ],
        'scoring': scoring,
        if (catcher != null)
          'spawnInterval': settings!.spawn!.interval.inMilliseconds,
        if (quiz != null) ...{
          'partial': quiz.partialScores,
          'slots': [
            for (final slot in quiz.slots)
              {
                'kind': slot.kind.name,
                'topic': slot.topic?.name,
                'tag': slot.tag,
              },
          ],
        } else
          'items': settings?.wasteItemIds ?? maze!.itemIds,
      };
      rows.add(
        '(${[_sql(mode), _sql(level.id), _sql(level.title), _sql(stage.id), (index + 1).toString(), (settings?.xpReward ?? maze?.rewardXp ?? quiz!.xp).toString(), _json(config)].join(', ')})',
      );
    }
    stdout.writeln(
      'insert into ecosort_private.campaign_levels values\n  ${rows.join(',\n  ')};',
    );
  }
  final items = [
    for (final item in wasteCatalog)
      '(${_sql(item.id)}, ${_sql(item.category.name)}, ${_sql(item.mazeMaterial?.name)})',
  ];
  stdout.writeln(
    'insert into ecosort_private.campaign_items values\n  ${items.join(',\n  ')};',
  );
  final questions = [
    for (final question in localQuizQuestions.where(
      (question) => question.active,
    ))
      '(${_sql(question.id)}, ${question.version}, ${_json({'kind': question.kind.name, 'topic': question.topic.name, 'tag': question.tag, 'difficulty': question.difficulty, 'answer': question.task.answerKey.toJson(), 'options': switch (question.task) {
        ChoiceTask(:final options) => options.map((option) => option.id).toList(),
        MatchTask(:final destinations) => destinations.map((option) => option.id).toList(),
        SequenceTask(:final steps) => steps.map((option) => option.id).toList(),
      }, if (question.task case SequenceTask(:final acceptedOrders)) 'orders': acceptedOrders})})',
  ];
  stdout.writeln(
    'insert into ecosort_private.campaign_questions values\n  ${questions.join(',\n  ')};',
  );
}

String _sql(String? value) =>
    value == null ? 'null' : "'${value.replaceAll("'", "''")}'";

String _json(Object value) => '${_sql(jsonEncode(value))}::jsonb';

import 'dart:math';

import 'package:ecosort/data/campaign_configuration.dart';
import 'package:ecosort/data/mock_waste_catcher_levels.dart';
import 'package:ecosort/quiz/quiz_levels.dart';
import 'package:ecosort/quiz/quiz_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a published Catcher configuration applies on a new level instance', () {
    final original = mockWasteCatcherLevels.first.settings!;
    final config = CampaignConfiguration.parse(
      {
        'schema': 1,
        'levelId': 'wc-sorting-basics',
        'mode': 'catcher',
        'version': 2,
        'xp': 100,
        'rules': {
          'seconds': 75,
          'lives': 6,
          'score': 600,
          'accuracy': 70,
          'fallingSpeed': .2,
          'spawnInterval': 1900,
          'minimumProcessed': 8,
          'stars': [
            [600, 70, 1],
            [600, 80, 1],
            [648, 92, 2],
          ],
        },
      },
      'wc-sorting-basics',
      'catcher',
    );
    final settings = config.catcherSettings(original);
    expect(settings.timeLimitSeconds, 75);
    expect(settings.startingLives, 6);
    expect(settings.xpReward, 100);
    expect(original.timeLimitSeconds, 60);
    expect(settings.scoring, same(original.scoring));
  });

  test('a published quiz plan decodes a versioned assigned question', () {
    final level = quizLevels.first;
    final ids = defaultQuizRepository
        .select(level, Random(11))
        .map((round) => round.question.id)
        .toList();
    ids[1] = 'test-published-truth';
    final feed = {
      'schema': 1,
      'levelId': level.definition.id,
      'mode': 'quiz',
      'quizVersion': 2,
      'plan': ids,
      'questions': {
        ids[1]: {
          'version': 1000002,
          'specimens': <String, dynamic>{},
          'record': {
            'kind': 'truth',
            'topic': 'sorting',
            'difficulty': 1,
            'prompt': 'Sort clean paper separately?',
            'explanation': 'Keep paper dry.',
            'task': {
              'options': [
                {'id': 'true', 'label': 'True'},
                {'id': 'false', 'label': 'False'},
              ],
              'answer': 'true',
            },
          },
        },
      },
    };
    final config = CampaignConfiguration.parse(
      feed,
      level.definition.id,
      'quiz',
    );
    final rounds = config.quizRounds(level, Random(10))!;
    expect(rounds[1].question.version, 1000002);
    expect(rounds[1].question.task.answerKey.toJson(), 'true');
    expect(config.quizVersion, 2);
    final bad = [...ids]..removeLast();
    expect(
      () => CampaignConfiguration.parse(
        {...feed, 'plan': bad},
        level.definition.id,
        'quiz',
      ),
      throwsFormatException,
    );
  });
}

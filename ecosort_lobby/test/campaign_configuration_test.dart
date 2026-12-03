import 'dart:math';

import 'package:ecosort/data/campaign_configuration.dart';
import 'package:ecosort/data/mock_lobby_repository.dart';
import 'package:ecosort/data/mock_waste_catcher_levels.dart';
import 'package:ecosort/maze/maze_levels.dart';
import 'package:ecosort/models/lobby_data.dart';
import 'package:ecosort/quiz/quiz_levels.dart';
import 'package:ecosort/quiz/quiz_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('campaign mode availability blocks launches and recommendations', () async {
    final repo = MockLobbyRepository(levelPresentation: {}, modeAvailability: {});
    final initial = await repo.loadLobby();
    final legacy = CampaignPresentation.parse({
      'schema': 1,
      'levels': <String, Object?>{},
    });
    expect(legacy.modeAvailability, isEmpty);

    for (final mode in GameMode.values) {
      final presentation = CampaignPresentation.parse({
        'schema': 1,
        'levels': <String, Object?>{},
        'modes': {mode.name: false},
      });
      expect(
        repo.replaceLevelPresentation(
          presentation.levels,
          modes: presentation.modeAvailability,
        ),
        isTrue,
      );
      final lobby = await repo.loadLobby();
      final disabled = lobby.mode(mode);
      expect(disabled.available, isFalse);
      expect(disabled.launch, isNull);
      expect(disabled.launchLevel(disabled.levels.first), isNull);
      expect(disabled.stars, initial.mode(mode).stars);
      expect(lobby.recommendation?.mode.game.mode, isNot(mode));
      expect(lobby.modes.where((entry) => entry.available), hasLength(2));
    }

    final reenabled = CampaignPresentation.parse({
      'schema': 1,
      'levels': <String, Object?>{},
      'modes': {'quiz': true},
    });
    expect(
      repo.replaceLevelPresentation(
        reenabled.levels,
        modes: reenabled.modeAvailability,
      ),
      isTrue,
    );
    expect((await repo.loadLobby()).mode(GameMode.quiz).launch, isNotNull);
  });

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

  test('Maze applies the new rules while preserving the level identity and layout', () {
    final original = mazeLevels.first;
    final config = CampaignConfiguration.parse(
      {
        'schema': 1,
        'levelId': original.definition.id,
        'mode': 'maze',
        'version': 2,
        'xp': 120,
        'presentation': {'title': 'Resupply Route', 'difficulty': 'Hard'},
        'rules': {
          'seconds': 85,
          'lives': 4,
          'score': 300,
          'accuracy': 75,
          'minimumCorrect': 5,
        },
      },
      original.definition.id,
      'maze',
    );
    final updated = config.mazeSettings(original);
    expect(updated.definition.title, 'Resupply Route');
    expect(updated.definition.difficulty, 'Hard');
    expect(updated.seconds, 85);
    expect(updated.requiredCorrect, 5);
    expect(updated.definition.id, original.definition.id);
    expect(updated.definition.prerequisiteIds, original.definition.prerequisiteIds);
    expect(updated.seed, original.seed);
    expect(updated.materials, original.materials);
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

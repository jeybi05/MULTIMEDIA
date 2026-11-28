import 'dart:async';

import 'package:ecosort/data/mock_lobby_repository.dart';
import 'package:ecosort/models/level_definition.dart';
import 'package:ecosort/models/lobby_data.dart';
import 'package:ecosort/theme/game_theme.dart';
import 'package:ecosort/ui/game_controls.dart';
import 'package:ecosort/waste_catcher/campaign_screen.dart';
import 'package:ecosort/waste_catcher/depot_route.dart';
import 'package:ecosort/waste_catcher/gameplay/sorting_game_screen.dart';
import 'package:ecosort/waste_catcher/stage_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_support.dart';

Finder levelNode(int number) => find.byKey(ValueKey('depot-level-$number'));
final _launch = find.byKey(const ValueKey('depot-launch'));
final _briefing = find.byKey(const ValueKey('depot-briefing-title'));

Future<ModeProgress> _catcher() async =>
    (await const MockLobbyRepository().loadLobby()).mode(GameMode.catcher);

Future<void> _waitForGameplayCountdown(WidgetTester tester) async {
  for (var i = 0; i < 15 && find.text('SHIFT BEGINS').evaluate().isEmpty; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUpAll(loadGameFonts);

  test('Campaign selection uses the shared 20-level records and rejects locked launches', () async {
    final mode = await _catcher();
    expect(mode.totalPublishedLevels, 20);
    expect(mode.cleared, 2);
    expect(mode.stars, 6);
    expect(mode.maxStars, 60);
    expect(mode.completion, .1);
    expect(mode.personalBestScore, 1840);
    expect(mode.nextLevel?.title, 'Waste Challenge');
    expect(mode.nextLevel?.definition?.id, 'wc-waste-challenge');
    expect(mode.levels[1].personalBestScore, 1840);
    expect(mode.launchLevel(mode.levels[1])?.replay, isTrue);
    expect(mode.launchLevel(mode.levels[2])?.replay, isFalse);
    expect(mode.launchLevel(mode.levels[3]), isNull);
    expect(mode.levels[2].definition?.settings, isNotNull);
  });

  testWidgets(
    'Games Continue highlights Level 3, launches gameplay, and Back returns to Catcher tab',
    (tester) async {
      await openLobby(tester);
      await tapKey(tester, 'nav-games');
      await tapKey(tester, 'games-play');
      expect(find.byType(WasteCatcherLevelScreen), findsOneWidget);
      for (var number = 1; number <= 5; number++) {
        expect(levelNode(number), findsOneWidget);
      }
      final stageScroll = find.descendant(
        of: find.byType(StageSelector),
        matching: find.byType(Scrollable),
      );
      expect(find.byKey(const ValueKey('stage-tab-depot')), findsOneWidget);
      expect(find.byKey(const ValueKey('stage-tab-coastal')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('stage-tab-industrial')),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('stage-tab-mastery')),
        120,
        scrollable: stageScroll,
      );
      await advance(tester);
      expect(find.byKey(const ValueKey('stage-tab-mastery')), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('stage-tab-depot')),
        -120,
        scrollable: stageScroll,
      );
      await advance(tester);
      expect(find.text('2 / 20'), findsOneWidget);
      expect(find.text('6 / 60'), findsOneWidget);
      expect(find.text('1,840'), findsOneWidget);
      expect(find.text('10% complete'), findsOneWidget);
      expect(tester.widget<Text>(_briefing).data, 'Waste Challenge');
      expect(find.text('Play Level'), findsOneWidget);

      await tapKey(tester, 'depot-launch');
      expect(find.byType(SortingGameScreen), findsOneWidget);
      await _waitForGameplayCountdown(tester);
      await tapKey(tester, 'pause-sorting');
      expect(find.text('Shift paused'), findsOneWidget);
      await tapKey(tester, 'exit-sorting');
      await tapKey(tester, 'confirm-exit-sorting');
      await advance(tester);

      expect(tester.widget<Text>(_briefing).data, 'Waste Challenge');
      expect(find.text('2 / 20'), findsOneWidget);
      await closePanel(tester);
      expect(find.byKey(const ValueKey('games-art-catcher')), findsOneWidget);
      expect(find.text('2 / 20'), findsOneWidget);
    },
  );

  testWidgets(
    'Replay, stage tabs, locked inspection, tutorial, and back preserve context',
    (tester) async {
      await openLobby(tester);
      await tapKey(tester, 'station-catcher');
      await tapKey(tester, 'depot-level-2');
      expect(tester.widget<Text>(_briefing).data, 'Recycling Rush');
      expect(find.text('Best 1,840'), findsOneWidget);
      expect(find.text('Replay Level'), findsOneWidget);
      await tapKey(tester, 'depot-launch');
      expect(find.byType(SortingGameScreen), findsOneWidget);
      await _waitForGameplayCountdown(tester);
      await tapKey(tester, 'pause-sorting');
      await tapKey(tester, 'exit-sorting');
      await tapKey(tester, 'confirm-exit-sorting');
      await advance(tester);

      await tapKey(tester, 'stage-tab-coastal');
      expect(levelNode(6), findsOneWidget);
      expect(tester.widget<Text>(_briefing).data, 'Shoreline Sweep');
      expect(
        find.text(
          'Complete Level 5, Eco Sorting Master, to unlock this level.',
        ),
        findsOneWidget,
      );
      expect(tester.widget<GameAction>(_launch).onPressed, isNull);

      await tapKey(tester, 'stage-tab-depot');
      await tapKey(tester, 'depot-level-4');
      expect(tester.widget<Text>(_briefing).data, 'Sorting Under Pressure');
      expect(
        find.text('Complete Level 3, Waste Challenge, to unlock this level.'),
        findsOneWidget,
      );
      expect(tester.widget<GameAction>(_launch).onPressed, isNull);
      await tapKey(tester, 'depot-how-to-play');
      expect(find.text('Touch, drag and sort'), findsOneWidget);
      await closePanel(tester);
      expect(tester.widget<Text>(_briefing).data, 'Sorting Under Pressure');
      expect(tester.widget<GameAction>(_launch).onPressed, isNull);
      await tapKey(tester, 'depot-back');
      expect(find.text('Mika Reyes'), findsOneWidget);
    },
  );

  testWidgets(
    'Compact new player can inspect the last locked level at larger text',
    (tester) async {
      await openLobby(
        tester,
        newPlayer: true,
        size: const Size(320, 568),
        scale: 1.55,
      );
      await tapKey(tester, 'continue-playing');
      expect(tester.widget<Text>(_briefing).data, 'Sorting Basics');
      expect(find.text('0 / 20'), findsOneWidget);
      expect(find.text('0 / 60'), findsOneWidget);
      expect(find.text('Play Level'), findsOneWidget);
      await tester.ensureVisible(levelNode(5));
      await advance(tester);
      await tapKey(tester, 'depot-level-5');
      expect(tester.widget<Text>(_briefing).data, 'Eco Sorting Master');
      expect(
        find.text(
          'Complete Level 4, Sorting Under Pressure, to unlock this level.',
        ),
        findsOneWidget,
      );
      expect(tester.widget<GameAction>(_launch).onPressed, isNull);
      expect(_launch.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Published additions extend the route and disabled levels cannot launch',
    (tester) async {
      final mode = await _catcher();
      final stageOne = mode.levels.first.definition?.stage;
      final expansion = ModeProgress(
        game: mode.game,
        levels: [
          ...mode.levels,
          LevelProgress(
            21,
            LevelState.available,
            definition: LevelDefinition(
              id: 'wc-harbor-test',
              title: 'Harbor Test',
              difficulty: 'Expert',
              description: 'Fixture for a future published level.',
              enabled: false,
              stage: stageOne,
              settings: const LevelSettings(targetScore: 123),
            ),
          ),
          LevelProgress(
            22,
            LevelState.available,
            definition: LevelDefinition(
              id: 'wc-draft',
              title: 'Draft Trial',
              difficulty: 'Expert',
              description: 'Unpublished fixture.',
              published: false,
              stage: stageOne,
            ),
          ),
        ],
      );
      var launches = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: GameTheme.data,
          home: WasteCatcherLevelScreen(
            campaign: Future.value(expansion),
            onRetry: () async => expansion,
            onPlay: (_) async {
              launches++;
              return null;
            },
            onHowToPlay: (_, _) async => null,
          ),
        ),
      );
      await advance(tester);
      expect(expansion.totalPublishedLevels, 21);
      expect(find.text('ROUTE EXTENSION'), findsOneWidget);
      expect(levelNode(22), findsNothing);
      await tester.ensureVisible(levelNode(21));
      await advance(tester);
      await tapKey(tester, 'depot-level-21');
      expect(tester.widget<Text>(_briefing).data, 'Harbor Test');
      expect(find.text('This level is currently unavailable.'), findsOneWidget);
      expect(find.text('Target score · 123'), findsOneWidget);
      expect(tester.widget<GameAction>(_launch).onPressed, isNull);
      expect(expansion.launchLevel(expansion.levels[20]), isNull);
      expect(expansion.launchLevel(expansion.levels[21]), isNull);
      expect(launches, 0);
    },
  );

  testWidgets('Campaign has its own loading, error and working retry states', (
    tester,
  ) async {
    final mode = await _catcher();
    final first = Completer<ModeProgress>();
    await tester.pumpWidget(
      MaterialApp(
        theme: GameTheme.data,
        home: WasteCatcherLevelScreen(
          campaign: first.future,
          onRetry: () async => mode,
          onPlay: (_) async => null,
          onHowToPlay: (_, _) async => null,
        ),
      ),
    );
    expect(find.text('Opening the Sorting Depot'), findsOneWidget);
    first.completeError(StateError('fixture'));
    await advance(tester);
    expect(find.text('The depot could not load'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await advance(tester);
    expect(find.byType(DepotRoute), findsOneWidget);
    expect(find.text('Play Level'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

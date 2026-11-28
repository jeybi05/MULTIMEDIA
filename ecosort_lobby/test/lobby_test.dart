import 'package:ecosort/maze/maze_campaign.dart';
import 'package:ecosort/quiz/quiz_campaign.dart';
import 'package:ecosort/data/lobby_repository.dart';
import 'package:ecosort/data/mock_lobby_repository.dart';
import 'package:ecosort/games/games_screen.dart';
import 'package:ecosort/models/lobby_data.dart';
import 'package:ecosort/navigation/lobby_navigation.dart';
import 'package:ecosort/ui/game_controls.dart';
import 'package:ecosort/waste_catcher/campaign_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_support.dart';

void main() {
  setUpAll(loadGameFonts);

  test(
    'Mock progress includes 60 levels and a data-driven next level',
    () async {
      final data = await const MockLobbyRepository().loadLobby();
      expect(data.totalLevels, 60);
      expect(data.completedLevels, 5);
      expect(data.totalStars, 14);
      expect(data.totalPossibleStars, 180);
      expect(data.player.xpInLevel, 260);
      expect(data.player.xpTarget, 500);
      expect(data.recommendation?.mode.game.mode, GameMode.catcher);
      expect(data.recommendation?.level.number, 3);
      final unavailable = LobbyData(
        player: data.player,
        activity: data.activity,
        preferredMode: GameMode.catcher,
        modes: [
          for (final mode in data.modes)
            ModeProgress(
              game: mode.game,
              levels: mode.levels,
              available: mode.game.mode != GameMode.catcher,
            ),
        ],
      );
      expect(unavailable.recommendation?.mode.game.mode, GameMode.maze);
    },
  );

  testWidgets('Three world entrances open distinct station panels', (
    tester,
  ) async {
    await openLobby(tester);
    expect(find.text('Mika Reyes'), findsOneWidget);
    expect(find.text('1,260 XP total'), findsOneWidget);
    expect(find.text('260/500 to LV 4'), findsOneWidget);
    expect(find.text('8%'), findsOneWidget);
    expect(find.text('14'), findsOneWidget);

    await tapKey(tester, 'station-catcher');
    expect(find.text('Biodegradable'), findsOneWidget);
    expect(find.text('Special Waste'), findsOneWidget);
    expect(find.byType(WasteCatcherLevelScreen), findsOneWidget);
    expect(find.text('Play Level'), findsOneWidget);
    await closePanel(tester);

    await tapKey(tester, 'station-maze');
    expect(find.byType(MazeCampaignScreen), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('maze-level-4')));
    await tapKey(tester, 'maze-level-4');
    expect(find.text('Clear the previous level to unlock'), findsOneWidget);
    for (final material in ['Paper', 'Organic', 'Plastic', 'Glass', 'Metal']) {
      expect(find.text(material), findsOneWidget);
    }
    await closePanel(tester);

    await tapKey(tester, 'landmark-quiz');
    expect(find.byType(QuizCampaignScreen), findsOneWidget);
    expect(find.text('Field Laboratory'), findsOneWidget);
    await closePanel(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Navigation includes five destinations and exposes progress and history',
    (tester) async {
      await openLobby(tester);
      expect(find.byType(OutpostNavigation), findsOneWidget);
      for (final tab in LobbyDestination.values) {
        expect(find.byKey(ValueKey('nav-${tab.name}')), findsOneWidget);
      }

      await tapKey(tester, 'nav-games');
      expect(find.byType(GamesScreen), findsOneWidget);
      await tapKey(tester, 'nav-home');
      expect(find.text('Mika Reyes'), findsOneWidget);
      await tapKey(tester, 'nav-guide');
      expect(find.text('Eco Archive'), findsOneWidget);
      await closePanel(tester);
      await tapKey(tester, 'nav-leaderboard');
      expect(find.text('OUTPOST RECORDS'), findsOneWidget);
      await closePanel(tester);
      await tapKey(tester, 'nav-profile');
      expect(find.text('Player Record'), findsOneWidget);
      await closePanel(tester);

      await tapKey(tester, 'avatar-profile');
      expect(find.text('Player Record'), findsOneWidget);
      await closePanel(tester);

      await tapKey(tester, 'player-progress');
      expect(find.text('5 of 60 levels cleared'), findsOneWidget);
      expect(find.text('Latest score · 1,840'), findsOneWidget);
      expect(
        find.text('Last cleared · Waste Catcher, Level 2'),
        findsOneWidget,
      );
      await tester.tap(find.text('Game History'));
      await advance(tester);
      expect(find.textContaining('Attempted'), findsOneWidget);
    },
  );

  testWidgets('First-time player starts at Level 1 on a compact phone', (
    tester,
  ) async {
    await openLobby(tester, newPlayer: true, size: const Size(320, 568));
    expect(find.text('Start playing'), findsOneWidget);
    await tapKey(tester, 'continue-playing');
    expect(find.text('Sorting Basics'), findsWidgets);
    expect(find.text('0 / 20'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Returning player continues at Level 3', (tester) async {
    await openLobby(tester, size: const Size(360, 640), scale: 1.45);
    await tapKey(tester, 'continue-playing');
    expect(find.text('Waste Challenge'), findsWidgets);
    expect(find.text('2 / 20'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Games shares the lobby data and remembers the mode selection', (
    tester,
  ) async {
    await openLobby(tester);
    await tapKey(tester, 'nav-games');
    expect(find.text('5 / 60'), findsOneWidget);
    expect(find.text('14'), findsOneWidget);
    expect(find.text('8%'), findsOneWidget);
    expect(find.text('1,840'), findsOneWidget);
    expect(find.byKey(const ValueKey('games-art-catcher')), findsOneWidget);
    expect(find.text('Biodegradable'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);

    await tapKey(tester, 'games-select-maze');
    expect(find.byKey(const ValueKey('games-art-maze')), findsOneWidget);
    expect(find.text('1 / 20'), findsOneWidget);
    expect(find.text('680'), findsOneWidget);
    expect(find.text('Metal'), findsOneWidget);
    await tapKey(tester, 'games-play');
    expect(find.byType(MazeCampaignScreen), findsOneWidget);
    expect(find.byKey(const ValueKey('maze-play-level')), findsOneWidget);
    await closePanel(tester);
    await closePanel(tester);
    expect(find.text('Mika Reyes'), findsOneWidget);
    await tapKey(tester, 'nav-games');
    expect(find.byKey(const ValueKey('games-art-maze')), findsOneWidget);
    await tapKey(tester, 'games-select-quiz');
    expect(find.byKey(const ValueKey('games-art-quiz')), findsOneWidget);
    expect(find.text('900'), findsOneWidget);
    expect(find.text('Responsible disposal'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Compact Games keeps enlarged text and the first Play action accessible',
    (tester) async {
      await openLobby(
        tester,
        newPlayer: true,
        size: const Size(320, 568),
        scale: 1.65,
      );
      await tapKey(tester, 'nav-games');
      await tester.ensureVisible(
        find.byKey(const ValueKey('games-select-maze')),
      );
      await advance(tester);
      await tapKey(tester, 'games-select-maze');
      expect(find.byKey(const ValueKey('games-art-maze')), findsOneWidget);
      final action = find.byKey(const ValueKey('games-play'));
      await tester.scrollUntilVisible(action, 150);
      await advance(tester);
      expect(find.text('0 / 60'), findsOneWidget);
      expect(find.text('Play'), findsOneWidget);
      await tapKey(tester, 'games-play');
      expect(find.byType(MazeCampaignScreen), findsOneWidget);
      expect(find.byKey(const ValueKey('maze-play-level')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Cleared stations can replay and closed stations cannot launch', (
    tester,
  ) async {
    final source = await const MockLobbyRepository().loadLobby();
    final data = LobbyData(
      player: source.player,
      activity: source.activity,
      preferredMode: GameMode.catcher,
      modes: [
        for (final mode in source.modes)
          ModeProgress(
            game: mode.game,
            available: mode.game.mode != GameMode.maze,
            levels: mode.game.mode == GameMode.catcher
                ? [
                    for (final level in mode.levels)
                      LevelProgress(level.number, LevelState.cleared, stars: 3),
                  ]
                : mode.levels,
            personalBestScore: mode.personalBestScore,
          ),
      ],
    );
    await openLobby(tester, repository: _FixedLobbyRepository(data));
    await tapKey(tester, 'nav-games');
    await tapKey(tester, 'games-select-catcher');
    expect(find.text('ALL LEVELS CLEARED'), findsOneWidget);
    expect(find.text('Replay'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('games-play')));
    await advance(tester);
    await tapKey(tester, 'games-play');
    expect(find.text('Campaign mastered'), findsOneWidget);
    expect(find.text('Replay Level'), findsOneWidget);
    await closePanel(tester);
    await tester.ensureVisible(find.byKey(const ValueKey('games-select-maze')));
    await advance(tester);
    await tapKey(tester, 'games-select-maze');
    expect(find.text('STATION CLOSED'), findsOneWidget);
    expect(find.text('Unavailable'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('games-play')));
    await advance(tester);
    final action = tester.widget<GameAction>(
      find.byKey(const ValueKey('games-play')),
    );
    expect(action.onPressed, isNull);
    expect(find.text('Ready to play'), findsNothing);
    expect(find.byType(GamesScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _FixedLobbyRepository implements LobbyRepository {
  const _FixedLobbyRepository(this.data);

  final LobbyData data;

  @override
  Future<LobbyData> loadLobby() async => data;
}

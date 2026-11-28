import 'package:ecosort/data/local_sorting_progress.dart';
import 'package:ecosort/data/mock_lobby_repository.dart';
import 'package:ecosort/maze/maze_board.dart';
import 'package:ecosort/maze/maze_campaign.dart';
import 'package:ecosort/maze/maze_game.dart';
import 'package:ecosort/maze/maze_layout.dart';
import 'package:ecosort/maze/maze_result_screen.dart';
import 'package:ecosort/maze/maze_session.dart';
import 'package:ecosort/models/lobby_data.dart';
import 'package:ecosort/models/maze_material.dart';
import 'package:ecosort/models/sorting_result.dart';
import 'package:ecosort/ui/game_controls.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_support.dart';

const _board = ValueKey('maze-board');
MazeSession _session(WidgetTester tester) =>
    tester.widget<MazeBoard>(find.byType(MazeBoard)).session;

class _Storage implements SortingProgressStorage {
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String value) async => this.value = value;
}

Future<void> _drag(WidgetTester tester, List<Offset> points) async {
  final finder = find.byKey(_board);
  final session = _session(tester);
  final bounds = tester.getRect(finder);
  final cell = bounds.width / session.layout.columns;
  final finger = await tester.startGesture(
    bounds.topLeft + session.position * cell,
  );
  for (final point in points) {
    await finger.moveTo(bounds.topLeft + point * cell);
  }
  await finger.up();
  await tester.pump();
}

Future<void> _deliver(WidgetTester tester, MazeMaterial material) async {
  final route = _session(tester).layout.routeTo(material);
  await _drag(tester, route.skip(1).map(cellCenter).toList());
}

void main() {
  setUpAll(loadGameFonts);

  testWidgets(
    'Home campaign, locked stage, touch gameplay, victory, review, unlock, and Next Level',
    (tester) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final progress = LocalSortingProgress(_Storage());
      final repo = MockLobbyRepository(
        newPlayer: true,
        sortingProgress: progress,
      );
      await openLobby(tester, repository: repo);
      await tapKey(tester, 'station-maze');
      expect(find.byType(MazeCampaignScreen), findsOneWidget);
      for (final stage in [2, 3, 4, 1]) {
        final chip = find.byKey(ValueKey('maze-stage-$stage'));
        await tester.ensureVisible(chip);
        await tapKey(tester, 'maze-stage-$stage');
        final play = tester.widget<GameAction>(
          find.byKey(const ValueKey('maze-play-level')),
        );
        expect(play.onPressed == null, stage != 1);
      }
      await tapKey(tester, 'maze-play-level');
      await tester.pump(const Duration(seconds: 4));
      expect(find.byType(MazeGameScreen), findsOneWidget);
      var session = _session(tester);
      expect(session.state, SessionState.playing);
      expect(session.item, isNotNull);

      await tapKey(tester, 'maze-pause');
      final pausedTime = session.timeLeft;
      await tester.pump(const Duration(seconds: 2));
      expect(session.timeLeft, pausedTime);
      await tapKey(tester, 'maze-resume');
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(session.state, SessionState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(session.state, SessionState.paused);
      await tapKey(tester, 'maze-resume');

      for (var delivery = 0; delivery < 2; delivery++) {
        await _deliver(tester, session.item!.mazeMaterial!);
        await tester.pump(const Duration(seconds: 1));
      }
      await advance(tester);
      expect(find.text('Trail Cleared'), findsOneWidget);
      expect(find.text('+90 XP'), findsOneWidget);
      final review = find.byKey(const ValueKey('maze-review'));
      await tester.scrollUntilVisible(review, 120);
      await tapKey(tester, 'maze-review');
      expect(find.byType(MazeReviewScreen), findsOneWidget);
      expect(find.text('Correct (2)'), findsOneWidget);
      final first = find.byKey(const ValueKey('maze-delivery-0'));
      await tester.tap(first);
      await advance(tester);
      expect(find.textContaining('Correct bay'), findsOneWidget);
      await closePanel(tester);
      expect(find.text('Trail Cleared'), findsOneWidget);
      expect((await progress.read()).length, 1);
      expect((await repo.loadLobby()).mode(GameMode.maze).nextLevel?.number, 2);
      expect((await repo.loadLobby()).player.totalXp, 90);
      await tester.ensureVisible(
        find.byKey(const ValueKey('maze-result-primary')),
      );
      await tapKey(tester, 'maze-result-primary');
      await tester.pump(const Duration(seconds: 4));
      session = _session(tester);
      expect(session.level.definition.id, 'maze-l2');
      expect(session.correct, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Maze tutorial gates exercise completion through the actual touch board',
    (tester) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final storage = _Storage();
      await openLobby(
        tester,
        repository: MockLobbyRepository(
          newPlayer: true,
          sortingProgress: LocalSortingProgress(storage),
        ),
      );
      await tapKey(tester, 'station-maze');
      await tapKey(tester, 'maze-how-to-play');
      expect(find.text('Welcome to Living Maze'), findsOneWidget);
      await tapKey(tester, 'maze-tutorial-continue');
      expect(find.byKey(const ValueKey('training-metal')), findsOneWidget);
      await tapKey(tester, 'maze-tutorial-continue');
      final button = find.byKey(const ValueKey('maze-tutorial-continue'));
      expect(tester.widget<GameAction>(button).onPressed, isNull);
      await _drag(tester, [const Offset(3.5, 4.5)]);
      expect(find.text('Exercise complete'), findsOneWidget);
      await tapKey(tester, 'maze-tutorial-continue');
      await _drag(tester, [const Offset(1.5, 5.5)]);
      expect(_session(tester).wallContacts, 1);
      await _drag(tester, [const Offset(3.5, 4.5), const Offset(3.5, 3.5)]);
      expect(find.text('Exercise complete'), findsOneWidget);
      await tapKey(tester, 'maze-tutorial-continue');
      await _deliver(tester, _session(tester).item!.mazeMaterial!);
      expect(find.text('Exercise complete'), findsOneWidget);
      await tapKey(tester, 'maze-tutorial-continue');
      final wrong = _session(tester).layout.destinations.keys
          .firstWhere((kind) => kind != _session(tester).item!.mazeMaterial);
      await _deliver(tester, wrong);
      expect(find.text('Exercise complete'), findsOneWidget);
      await tapKey(tester, 'maze-tutorial-continue');
      await tapKey(tester, 'maze-tutorial-continue');
      for (var item = 0; item < 2; item++) {
        await _deliver(tester, _session(tester).item!.mazeMaterial!);
        await tester.pump(const Duration(seconds: 1));
      }
      await tapKey(tester, 'maze-tutorial-continue');
      expect(find.text('Ready for Living Maze'), findsOneWidget);
      expect(storage.value, contains('"mazeTutorialCompleted":true'));
      await tapKey(tester, 'maze-tutorial-continue');
      expect(find.byType(MazeGameScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'compact Maze HUD, Skip Tutorial, restart confirmation, failure, and Retry',
    (tester) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await openLobby(
        tester,
        newPlayer: true,
        size: const Size(320, 568),
        scale: 1.25,
      );
      await tapKey(tester, 'station-maze');
      await tapKey(tester, 'maze-how-to-play');
      await tapKey(tester, 'maze-skip-tutorial');
      await tester.pump(const Duration(seconds: 4));
      expect(find.byKey(_board), findsOneWidget);
      final initial = _session(tester);
      await tapKey(tester, 'maze-pause');
      await tester.tap(find.text('Restart Level'));
      await advance(tester);
      await tapKey(tester, 'maze-confirm-restart');
      await tester.pump(const Duration(seconds: 4));
      final restarted = _session(tester);
      expect(restarted, isNot(same(initial)));
      restarted.advance(restarted.timeLeft);
      await advance(tester);
      expect(find.text('Trail Incomplete'), findsOneWidget);
      final review = find.byKey(const ValueKey('maze-review'));
      await tester.scrollUntilVisible(review, 120);
      await tapKey(tester, 'maze-review');
      expect(find.text('Unfinished (1)'), findsOneWidget);
      await closePanel(tester);
      final primary = find.byKey(const ValueKey('maze-result-primary'));
      await tester.ensureVisible(primary);
      await tapKey(tester, 'maze-result-primary');
      expect(
        _session(tester).level.definition.id,
        restarted.level.definition.id,
      );
      expect(_session(tester), isNot(same(restarted)));
      expect(tester.takeException(), isNull);
    },
  );
}

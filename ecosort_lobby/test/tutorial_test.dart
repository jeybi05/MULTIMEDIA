import 'package:ecosort/data/lobby_repository.dart';
import 'package:ecosort/data/mock_lobby_repository.dart';
import 'package:ecosort/models/level_definition.dart';
import 'package:ecosort/models/lobby_data.dart';
import 'package:ecosort/models/sorting_result.dart';
import 'package:ecosort/ui/game_controls.dart';
import 'package:ecosort/waste_catcher/gameplay/sorting_board.dart';
import 'package:ecosort/waste_catcher/gameplay/sorting_game_screen.dart';
import 'package:ecosort/waste_catcher/tutorial/practice_controller.dart';
import 'package:ecosort/waste_catcher/tutorial/tutorial_content.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_support.dart';

const _primary = 'tutorial-primary';
const _arena = ValueKey('sorting-arena');

Future<void> _enter(WidgetTester tester) async {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tapKey(tester, 'station-catcher');
  await tapKey(tester, 'depot-how-to-play');
}

/// Drags the active falling item in the SortingArena into the target bin drop zone.
Future<void> _dragToBin(
  WidgetTester tester,
  WasteClassification bin, {
  Offset? itemNorm,
}) async {
  final arena = find.byKey(_arena);
  await tester.ensureVisible(arena);
  await advance(tester);
  final box = tester.renderObject<RenderBox>(arena);
  final topLeft = box.localToGlobal(Offset.zero);
  final size = box.size;

  // Locate the falling sprite center in global coordinates.
  final spriteFinder = find.descendant(
    of: arena,
    matching: find.byWidgetPredicate(
      (w) =>
          w is Semantics && (w.properties.label?.contains('falling') ?? false),
    ),
  );
  final start = itemNorm != null
      ? topLeft + Offset(itemNorm.dx * size.width, itemNorm.dy * size.height)
      : tester.getCenter(spriteFinder.first);

  final drop = find.byKey(ValueKey('drop-${bin.name}'));
  final end = tester.getCenter(drop);

  final gesture = await tester.startGesture(start);
  await tester.pump(const Duration(milliseconds: 32));
  await gesture.moveTo(Offset.lerp(start, end, .5)!);
  await tester.pump(const Duration(milliseconds: 32));
  await gesture.moveTo(end);
  await tester.pump(const Duration(milliseconds: 32));
  await gesture.up();
  await advance(tester);
}

void main() {
  setUpAll(loadGameFonts);

  test('PracticeController uses SortingBoard drag-and-drop, handles invalid releases, and prevents late grabs after miss', () {
    final round = PracticeController(TutorialStage.practice);
    addTearDown(round.dispose);

    // Item starts near the top and falls automatically.
    final initial = round.board.items.single;
    final startPos = initial.position;
    round.advance(const Duration(seconds: 1));
    expect(initial.position.dy, greaterThan(startPos.dy));

    // Invalid release outside all bins resumes falling without resetting upward.
    expect(round.grab(initial.position, .12, .12), isTrue);
    final grabbedY = initial.position.dy;
    round.drag(const Offset(.50, .15)); // drag upward
    round.release();
    expect(round.result, isNull);
    expect(round.running, isTrue);
    expect(initial.position.dy, greaterThanOrEqualTo(grabbedY));

    // Letting the item reach the bottom records a miss and prevents late grab.
    round.advance(const Duration(seconds: 12));
    expect(round.result?.outcome, SortOutcome.missed);
    expect(round.missedCount, 1);
    expect(round.grab(const Offset(.25, .90), .2, .2), isFalse);

    // Retry spawns the same item again; wrong bin records incorrect.
    round.retry();
    expect(round.item, bananaPeel);
    expect(round.result, isNull);
    final retryItem = round.board.items.single;
    expect(round.grab(retryItem.position, .12, .12), isTrue);
    round.drag(SortingGeometry.opening(WasteClassification.special).center);
    round.release();
    expect(round.result?.outcome, SortOutcome.incorrect);
    expect(round.result?.bin, WasteClassification.special);
    expect(round.incorrectCount, 1);
    expect(round.correctCount, 0);
    round.nextItem();
    expect(round.item, bananaPeel);
  });

  test('Practice needs all four matching drag-and-drops and restart clears its local stats', () {
    final round = PracticeController(TutorialStage.practice);
    addTearDown(round.dispose);
    for (final item in tutorialItems) {
      expect(round.item, item);
      final active = round.board.items.single;
      expect(round.grab(active.position, .12, .12), isTrue);
      round.drag(SortingGeometry.opening(item.category).center);
      round.release();
      expect(round.result?.outcome, SortOutcome.correct);
      expect(round.board.items, isEmpty);
      round.nextItem();
    }
    expect(round.correctCount, 4);
    expect(round.passed, isTrue);

    round.enter(TutorialStage.practice);
    expect(round.correctCount, 0);
    expect(round.passed, isFalse);
    expect(round.item, bananaPeel);
    expect(round.result, isNull);
  });

  testWidgets(
    'All nine drag-and-drop stages require interaction, practice completes, and Start Playing launches Level 3',
    (tester) async {
      await openLobby(tester);
      await _enter(tester);

      // Stage 1: Depot orientation
      expect(find.text('Touch, drag and sort'), findsOneWidget);
      await tapKey(tester, _primary);

      // Stage 2: Touch, hold and drag
      expect(find.text('Touch, hold and drag'), findsOneWidget);
      expect(
        tester
            .widget<GameAction>(find.byKey(const ValueKey(_primary)))
            .onPressed,
        isNull,
      );
      await _dragToBin(tester, WasteClassification.biodegradable);
      expect(find.text('Correct sort!'), findsOneWidget);
      await tapKey(tester, _primary);

      // Stage 3: Meet the four bins
      expect(find.text('Meet the four bins'), findsOneWidget);
      await tapKey(tester, 'bin-lesson-special');
      expect(find.text('Used batteries'), findsOneWidget);
      await tapKey(tester, _primary);

      // Stage 4: Sort it correctly (wrong first, retry, then correct)
      expect(find.text('Sort it correctly'), findsOneWidget);
      await _dragToBin(tester, WasteClassification.recyclable);
      expect(find.text('Wrong bin — try again'), findsOneWidget);
      await tapKey(tester, _primary);
      await _dragToBin(tester, WasteClassification.biodegradable);
      expect(find.text('Correct sort!'), findsOneWidget);
      await tapKey(tester, _primary);

      // Stage 5: Learn from a mix-up (battery -> wrong bin)
      expect(find.text('Learn from a mix-up'), findsOneWidget);
      await _dragToBin(tester, WasteClassification.recyclable);
      expect(
        find.textContaining('Used battery belongs in Special Waste.'),
        findsOneWidget,
      );
      await tapKey(tester, _primary);

      // Stage 6: Do not let it escape (let tissue fall to bottom)
      expect(find.text('Do not let it escape'), findsOneWidget);
      await tester.pump(const Duration(seconds: 7));
      await advance(tester);
      expect(find.text('Item escaped'), findsOneWidget);
      await tapKey(tester, _primary);

      // Stage 7: Read the game HUD
      expect(find.text('Read the game HUD'), findsOneWidget);
      await tester.tap(find.text('Ⅱ  Pause demo'));
      await advance(tester);
      expect(find.text('DEMO PAUSED'), findsOneWidget);
      await tapKey(tester, _primary);

      // Stage 8: Live practice (all 4 items)
      expect(find.text('Sort all four items'), findsOneWidget);
      for (final item in tutorialItems) {
        await _dragToBin(tester, item.category);
        expect(find.text('Correct sort!'), findsOneWidget);
        await tapKey(tester, _primary);
      }

      // Stage 9: Ready for your shift
      expect(find.text('Ready for your shift'), findsOneWidget);
      expect(find.text('4 / 4 ITEMS SORTED'), findsOneWidget);
      expect(find.text('Start Playing'), findsOneWidget);
      await tapKey(tester, _primary);

      // Launches actual SortingGameScreen for Level 3, and exiting leaves demo stats untouched.
      expect(find.byType(SortingGameScreen), findsOneWidget);
      for (
        var i = 0;
        i < 15 && find.text('SHIFT BEGINS').evaluate().isEmpty;
        i++
      ) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tapKey(tester, 'pause-sorting');
      await tapKey(tester, 'exit-sorting');
      await tapKey(tester, 'confirm-exit-sorting');
      await advance(tester);
      expect(find.text('2 / 20'), findsOneWidget);
      expect(find.text('6 / 60'), findsOneWidget);
      expect(find.text('1,840'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Correct sorts can advance the correction and timing drills', (
    tester,
  ) async {
    await openLobby(tester);
    await _enter(tester);
    await tapKey(tester, _primary);
    await _dragToBin(tester, WasteClassification.biodegradable);
    await tapKey(tester, _primary);
    await tapKey(tester, _primary);
    await _dragToBin(tester, WasteClassification.biodegradable);
    await tapKey(tester, _primary);

    for (final (title, bin) in [
      ('Learn from a mix-up', WasteClassification.special),
      ('Do not let it escape', WasteClassification.residual),
    ]) {
      expect(find.text(title), findsOneWidget);
      await _dragToBin(tester, bin);
      expect(find.text('Correct sort!'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);
      await tapKey(tester, _primary);
    }

    expect(find.text('Read the game HUD'), findsOneWidget);
  });

  testWidgets(
    'Skip preserves the locked selection and closed stations cannot launch',
    (tester) async {
      await openLobby(tester, size: const Size(320, 568), scale: 1.45);
      await _enter(tester);
      await closePanel(tester);
      final locked = find.byKey(const ValueKey('depot-level-4'));
      await tester.ensureVisible(locked);
      await advance(tester);
      await tapKey(tester, 'depot-level-4');
      await tapKey(tester, 'depot-how-to-play');
      await tapKey(tester, 'tutorial-skip');
      expect(find.byType(SortingGameScreen), findsNothing);
      expect(find.text('LEVEL 4 · LOCKED'), findsOneWidget);
      expect(tester.takeException(), isNull);

      final snapshot = await const MockLobbyRepository().loadLobby();
      final closed = LobbyData(
        player: snapshot.player,
        activity: snapshot.activity,
        modes: [
          for (final mode in snapshot.modes)
            if (mode.game.mode == GameMode.catcher)
              ModeProgress(
                game: mode.game,
                levels: mode.levels,
                available: false,
              )
            else
              mode,
        ],
      );
      await tester.pumpWidget(const SizedBox());
      await openLobby(tester, repository: _ClosedRepository(closed));
      await tapKey(tester, 'station-catcher');
      expect(find.text('Station closed'), findsOneWidget);
      expect(find.byType(SortingGameScreen), findsNothing);
      expect(find.byKey(const ValueKey('depot-how-to-play')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Skip with a playable level launches SortingGameScreen', (
    tester,
  ) async {
    await openLobby(tester);
    await _enter(tester);
    await tapKey(tester, 'tutorial-skip');
    expect(find.byType(SortingGameScreen), findsOneWidget);
    expect(find.text('Waste Challenge'), findsOneWidget);
  });

  testWidgets(
    'Leaving the foreground freezes a falling item and resume has no catch-up',
    (tester) async {
      await openLobby(tester);
      await _enter(tester);
      await tapKey(tester, _primary);
      await _dragToBin(tester, WasteClassification.biodegradable);
      await tapKey(tester, _primary);
      await tapKey(tester, _primary);
      await _dragToBin(tester, WasteClassification.biodegradable);
      await tapKey(tester, _primary);
      await _dragToBin(tester, WasteClassification.special);
      await tapKey(tester, _primary);

      // Now on Stage 6 (Do not let it escape) where tissue falls at 0.18/s (~4.8s).
      expect(find.text('Do not let it escape'), findsOneWidget);
      expect(find.text('Item falling…'), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(seconds: 8));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await advance(tester);
      expect(find.text('Item falling…'), findsOneWidget);

      await tester.pump(const Duration(seconds: 6));
      await advance(tester);
      expect(find.text('Item escaped'), findsOneWidget);
      await tapKey(tester, 'tutorial-back');
      expect(tester.takeException(), isNull);
    },
  );
}

class _ClosedRepository implements LobbyRepository {
  const _ClosedRepository(this.snapshot);
  final LobbyData snapshot;
  @override
  Future<LobbyData> loadLobby() async => snapshot;
}

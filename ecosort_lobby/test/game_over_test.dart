import 'dart:math' as math;

import 'package:ecosort/data/local_sorting_progress.dart';
import 'package:ecosort/data/mock_lobby_repository.dart';
import 'package:ecosort/data/mock_waste_catalog.dart';
import 'package:ecosort/data/mock_waste_catcher_levels.dart';
import 'package:ecosort/models/level_definition.dart';
import 'package:ecosort/models/lobby_data.dart';
import 'package:ecosort/models/sorting_result.dart';
import 'package:ecosort/waste_catcher/gameplay/game_over_screen.dart';
import 'package:ecosort/waste_catcher/gameplay/sorting_audio.dart';
import 'package:ecosort/waste_catcher/gameplay/sorting_board.dart';
import 'package:ecosort/waste_catcher/gameplay/sorting_overlays.dart';
import 'package:ecosort/waste_catcher/gameplay/sorting_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemoryStorage implements SortingProgressStorage {
  String? _data;

  @override
  Future<String?> read() async => _data;

  @override
  Future<void> write(String value) async {
    _data = value;
  }
}

void main() {
  test('SortingSession detects authoritative failure reasons and freezes state', () {
    final level3 = mockWasteCatcherLevels[2];
    final pool = defaultWasteItemRepository.resolve(level3.settings!.wasteItemIds);

    // 1) No lives remaining -> FailureReason.noLivesRemaining
    final noLives = SortingSession(
      level: level3,
      settings: level3.settings!,
      pool: pool,
      random: math.Random(1),
      countdownLength: Duration.zero,
    );
    noLives.prepare();
    noLives.begin();
    final spawn = level3.settings!.spawn!;
    for (var i = 0; i < level3.settings!.startingLives!; i++) {
      if (noLives.board.items.isEmpty) {
        noLives.advance(spawn.interval * spawn.maxActive);
      }
      final active = noLives.board.items.first;
      final wrong = WasteClassification.values.firstWhere(
        (b) => b != active.definition.category,
      );
      noLives.grab(active.position, .2, .2);
      noLives.drag(SortingGeometry.opening(wrong).center);
      noLives.release();
    }
    expect(noLives.state, SessionState.failed);
    expect(noLives.result?.failureReason, FailureReason.noLivesRemaining);
    expect(noLives.result?.xp, 0);
    expect(noLives.result?.stars, 0);
    expect(noLives.board.items, isEmpty);

    // Advancing after failure does not mutate result or elapsed
    final frozenElapsed = noLives.elapsed;
    noLives.advance(const Duration(seconds: 10));
    expect(noLives.elapsed, frozenElapsed);

    // 2) Time expired with target score unmet -> FailureReason.targetScoreNotReached
    final timedOut = SortingSession(
      level: level3,
      settings: level3.settings!,
      pool: pool,
      random: math.Random(2),
      countdownLength: Duration.zero,
    );
    timedOut.prepare();
    timedOut.begin();
    timedOut.advance(Duration(seconds: level3.settings!.timeLimitSeconds!));
    expect(timedOut.state, SessionState.failed);
    expect(timedOut.result?.failureReason, FailureReason.targetScoreNotReached);
  });

  test('Failed attempts award 0 XP, preserve 3-star records, and persist failureReason', () async {
    final storage = _MemoryStorage();
    final progress = LocalSortingProgress(storage);
    final repo = MockLobbyRepository(sortingProgress: progress);

    final failL2 = SortingResult(
      sessionId: 'fail-l2',
      stageId: 'depot',
      levelId: 'wc-recycling-rush',
      startedAt: DateTime(2026, 11, 28, 3, 0),
      endedAt: DateTime(2026, 11, 28, 3, 1),
      duration: const Duration(seconds: 30),
      score: 400,
      correct: 4,
      incorrect: 5,
      missed: 1,
      lives: 0,
      bestCombo: 2,
      state: SessionState.failed,
      stars: 0,
      xp: 100,
      events: const [],
      failureReason: FailureReason.noLivesRemaining,
    );

    expect(await repo.recordSortingResult(failL2), 0);
    // Duplicate callback does not duplicate receipt
    expect(await repo.recordSortingResult(failL2), 0);

    final receipts = await progress.read();
    expect(receipts.length, 1);
    expect(receipts.single.completed, isFalse);
    expect(receipts.single.xp, 0);
    expect(receipts.single.result['failureReason'], 'noLivesRemaining');

    final lobby = await repo.loadLobby();
    final catcher = lobby.mode(GameMode.catcher);
    // Previously earned 3 stars on Level 2 remain intact; Level 4 remains locked
    expect(catcher.levels[1].stars, 3);
    expect(catcher.levels[3].state, LevelState.locked);
    expect(lobby.player.totalXp, 1260);
  });

  testWidgets(
    'GameOverOverlay renders failure reason, objective progress, recommendations, mistake review, and double-tap guarded actions on compact screen',
    (tester) async {
      final repo = MockLobbyRepository(
        sortingProgress: LocalSortingProgress(_MemoryStorage()),
      );
      final lobby = await repo.loadLobby();
      final mode = lobby.mode(GameMode.catcher);
      final level3 = mode.levels[2];
      final launch = mode.launchLevel(level3)!;

      final result = SortingResult(
        sessionId: 'go-ui-1',
        stageId: 'depot',
        levelId: level3.selectionId,
        startedAt: DateTime(2026, 11, 28, 3, 0),
        endedAt: DateTime(2026, 11, 28, 3, 1),
        duration: const Duration(seconds: 45),
        score: 720,
        correct: 8,
        incorrect: 3,
        missed: 2,
        lives: 0,
        bestCombo: 2,
        state: SessionState.failed,
        stars: 0,
        xp: 0,
        failureReason: FailureReason.noLivesRemaining,
        events: const [
          SortingEvent(
            runtimeId: 1,
            itemId: 'bottle',
            itemName: 'Plastic Bottle',
            correctBin: WasteClassification.recyclable,
            selectedBin: WasteClassification.residual,
            outcome: SortOutcome.incorrect,
            scoreChange: -25,
            explanation: 'Clean plastic bottles belong in Recyclable.',
            elapsed: Duration(seconds: 5),
          ),
          SortingEvent(
            runtimeId: 2,
            itemId: 'battery',
            itemName: 'Used Battery',
            correctBin: WasteClassification.special,
            selectedBin: null,
            outcome: SortOutcome.missed,
            scoreChange: -15,
            explanation: 'Batteries require Special Waste handling.',
            elapsed: Duration(seconds: 12),
          ),
        ],
      );

      var retries = 0;
      var exits = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(size: Size(320, 568)),
            child: Scaffold(
              body: ShiftResultPanel(
                launch: launch,
                result: result,
                saved: SavedSortingRun(
                  0,
                  mode,
                  previousBestScore: 810,
                  previousStars: 0,
                ),
                saveFailed: false,
                retrySave: () {},
                audio: SortingAudio()..reducedMotion = true,
                onRestart: () => retries++,
                onExit: () => exits++,
                onNext: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(GameOverOverlay), findsOneWidget);
      expect(find.text('Shift Ended'), findsOneWidget);
      expect(find.text('Level 3 · Waste Challenge'), findsOneWidget);
      expect(find.text('No Lives Remaining'), findsOneWidget);
      expect(find.text('Score 720 / 950'), findsOneWidget);
      expect(find.text('230 pts short'), findsOneWidget);
      expect(find.text('FAILURE ANALYSIS & TIPS'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Mistake review opens and returns cleanly
      await tester.ensureVisible(find.byKey(const ValueKey('gameover-review-mistakes')));
      await tester.tap(find.byKey(const ValueKey('gameover-review-mistakes')));
      await tester.pumpAndSettle();
      expect(find.text('SHIFT MISTAKE REVIEW'), findsOneWidget);
      expect(find.text('Plastic Bottle'), findsOneWidget);
      expect(find.text('Used Battery'), findsOneWidget);
      await tester.ensureVisible(find.text('Back to Report'));
      await tester.tap(find.text('Back to Report'));
      await tester.pumpAndSettle();

      // Try Again double-tap guard
      await tester.ensureVisible(find.byKey(const ValueKey('gameover-try-again')));
      await tester.tap(find.byKey(const ValueKey('gameover-try-again')));
      await tester.tap(find.byKey(const ValueKey('gameover-try-again')));
      expect(retries, 1);
      expect(exits, 0);
    },
  );
}

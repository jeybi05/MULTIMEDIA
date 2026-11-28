import 'package:ecosort/data/local_sorting_progress.dart';
import 'package:ecosort/data/mock_lobby_repository.dart';
import 'package:ecosort/models/level_definition.dart';
import 'package:ecosort/models/lobby_data.dart';
import 'package:ecosort/models/sorting_result.dart';
import 'package:ecosort/waste_catcher/gameplay/answer_review_screen.dart';
import 'package:ecosort/waste_catcher/gameplay/review_analysis.dart';
import 'package:ecosort/waste_catcher/gameplay/sorting_audio.dart';
import 'package:ecosort/waste_catcher/gameplay/sorting_arena.dart';
import 'package:ecosort/waste_catcher/gameplay/sorting_board.dart';
import 'package:ecosort/waste_catcher/gameplay/sorting_game_screen.dart';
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

SortingResult _sampleReviewResult({
  bool completed = false,
  List<SortingEvent>? events,
}) => SortingResult(
  sessionId: 'rev-1',
  stageId: 'depot',
  levelId: 'wc-waste-challenge',
  startedAt: DateTime(2026, 11, 28, 3, 0),
  endedAt: DateTime(2026, 11, 28, 3, 1),
  duration: const Duration(seconds: 40),
  score: completed ? 1100 : 620,
  correct: 2,
  incorrect: 2,
  missed: 1,
  lives: completed ? 3 : 0,
  bestCombo: 2,
  state: completed ? SessionState.completed : SessionState.failed,
  stars: completed ? 2 : 0,
  xp: completed ? 100 : 0,
  failureReason: completed ? null : FailureReason.noLivesRemaining,
  events:
      events ??
      const [
        SortingEvent(
          runtimeId: 1,
          itemId: 'banana',
          itemName: 'Banana peel',
          correctBin: WasteClassification.biodegradable,
          selectedBin: WasteClassification.biodegradable,
          outcome: SortOutcome.correct,
          scoreChange: 100,
          explanation:
              'Banana peels can break down with other compostable food scraps.',
          elapsed: Duration(seconds: 3),
        ),
        SortingEvent(
          runtimeId: 2,
          itemId: 'apple',
          itemName: 'Apple core',
          correctBin: WasteClassification.biodegradable,
          selectedBin: WasteClassification.biodegradable,
          outcome: SortOutcome.correct,
          scoreChange: 100,
          explanation: 'Compost apple cores with other food scraps.',
          elapsed: Duration(seconds: 6),
        ),
        SortingEvent(
          runtimeId: 3,
          itemId: 'bottle',
          itemName: 'Clean plastic beverage bottle',
          correctBin: WasteClassification.recyclable,
          selectedBin: WasteClassification.residual,
          outcome: SortOutcome.incorrect,
          scoreChange: -25,
          explanation: 'Empty and rinse an accepted plastic beverage bottle for recycling.',
          elapsed: Duration(seconds: 10),
        ),
        SortingEvent(
          runtimeId: 4,
          itemId: 'bottle',
          itemName: 'Clean plastic beverage bottle',
          correctBin: WasteClassification.recyclable,
          selectedBin: WasteClassification.residual,
          outcome: SortOutcome.incorrect,
          scoreChange: -25,
          explanation: 'Empty and rinse an accepted plastic beverage bottle for recycling.',
          elapsed: Duration(seconds: 14),
        ),
        SortingEvent(
          runtimeId: 5,
          itemId: 'battery',
          itemName: 'Used battery',
          correctBin: WasteClassification.special,
          selectedBin: null,
          outcome: SortOutcome.missed,
          scoreChange: -15,
          explanation: 'Use a separate designated battery collection channel.',
          elapsed: Duration(seconds: 20),
        ),
      ],
);

void main() {
  for (final completed in [false, true]) {
    testWidgets(
      'Finalized ${completed ? 'victory' : 'failure'} opens the correct attempt and saves only once',
      (tester) async {
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        final progress = LocalSortingProgress(_MemoryStorage());
        final repo = MockLobbyRepository(sortingProgress: progress);
        final lobby = await repo.loadLobby();
        final catcher = lobby.mode(GameMode.catcher);
        final next = LevelProgress(
          4,
          LevelState.available,
          definition: catcher.levels[3].definition,
        );
        final level = LevelProgress(
          3,
          LevelState.available,
          definition: LevelDefinition(
            id: catcher.levels[2].selectionId,
            title: 'Waste Challenge',
            difficulty: 'Training',
            description: 'Deterministic review fixture.',
            stage: catcher.levels[2].definition?.stage,
            settings: LevelSettings(
              timeLimitSeconds: 30,
              targetScore: completed ? 100 : 500,
              requiredAccuracyPercent: 70,
              startingLives: 2,
              wasteItemIds: const ['banana'],
              fallingSpeed: .4,
              spawn: const SpawnRules(Duration(milliseconds: 150), 1),
              xpReward: 100,
            ),
          ),
        );
        final mode = ModeProgress(game: catcher.game, levels: [level, next]);
        var saveCalls = 0;
        await tester.pumpWidget(
          MaterialApp(
            home: SortingGameScreen(
              launch: mode.launchLevel(level)!,
              saveResult: (result) async {
                saveCalls++;
                final xp = await repo.recordSortingResult(result);
                return SavedSortingRun(
                  xp,
                  mode,
                  nextLevel: mode.launchLevel(next),
                );
              },
            ),
          ),
        );

        final arena = find.byType(SortingArena);
        for (
          var attempt = 0;
          attempt < 30 && find.text('SHIFT BEGINS').evaluate().isEmpty;
          attempt++
        ) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)),
          );
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(arena, findsOneWidget);
        final session =
            tester.widget<SortingArena>(arena).repaint as SortingSession;
        expect(session.state, SessionState.countdown);
        session.advance(session.countdown);
        void sort(Offset target) {
          final active = session.board.items.single;
          expect(session.grab(active.position, .1, .1), isTrue);
          session.drag(target);
          session.release();
        }

        sort(const Offset(.5, .3));
        expect(session.processed, 0);
        sort(SortingGeometry.opening(WasteClassification.biodegradable).center);
        if (!completed) {
          session.advance(const Duration(milliseconds: 200));
          sort(SortingGeometry.opening(WasteClassification.residual).center);
          session.advance(const Duration(milliseconds: 200));
          session.advance(const Duration(seconds: 3));
        }
        await tester.pumpAndSettle();

        final result = session.result!;
        expect(result.completed, completed);
        expect(result.events.length, result.processed);
        expect(
          result.events.map((event) => event.outcome),
          completed
              ? [SortOutcome.correct]
              : [
                  SortOutcome.correct,
                  SortOutcome.incorrect,
                  SortOutcome.missed,
                ],
        );
        expect(
          result.events.map((event) => event.runtimeId).toSet().length,
          result.processed,
        );
        expect(
          result.events.every(
            (event) => event.itemId == 'banana' && event.artworkAsset != null,
          ),
          isTrue,
        );
        expect(
          result.events.map((event) => event.selectedBin),
          completed
              ? [WasteClassification.biodegradable]
              : [
                  WasteClassification.biodegradable,
                  WasteClassification.residual,
                  null,
                ],
        );
        expect(() => result.events.clear(), throwsUnsupportedError);
        expect(saveCalls, 1);
        final beforeReview = await repo.loadLobby();
        final button = find.byKey(
          ValueKey(
            completed ? 'victory-review-answers' : 'gameover-review-mistakes',
          ),
        );
        final title = find.text(completed ? 'Mission Complete' : 'Shift Ended');
        for (var opening = 0; opening < 2; opening++) {
          await tester.ensureVisible(button);
          await tester.tap(button);
          await tester.pumpAndSettle();
          expect(find.byType(AnswerReviewScreen), findsOneWidget);
          expect(find.text(completed ? 'All (1)' : 'All (3)'), findsOneWidget);
          expect(
            find.byKey(const ValueKey('review-next-level')),
            completed ? findsOneWidget : findsNothing,
          );
          if (opening == 0) {
            await tester.binding.handlePopRoute();
            await tester.pumpAndSettle();
            expect(title, findsOneWidget);
            expect(session.result, same(result));
          }
        }
        final afterReview = await repo.loadLobby();
        expect(afterReview.player.totalXp, beforeReview.player.totalXp);
        expect(afterReview.totalStars, beforeReview.totalStars);
        expect(
          afterReview.mode(GameMode.catcher).levels[3].state,
          beforeReview.mode(GameMode.catcher).levels[3].state,
        );
        expect(saveCalls, 1);
        expect((await progress.read()).length, 1);
        await tester.tap(
          find.byKey(
            ValueKey(completed ? 'review-next-level' : 'review-retry-level'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(AnswerReviewScreen), findsNothing);
        final fresh =
            tester.widget<SortingArena>(arena).repaint as SortingSession;
        expect(fresh, isNot(same(session)));
        expect(
          fresh.level.id,
          completed ? next.selectionId : level.selectionId,
        );
        expect(fresh.result, isNull);
        expect(saveCalls, 1);
      },
    );
  }

  test('ReviewAnalysis calculates category accuracy, repeated items, confusions, and recommendations', () {
    final result = _sampleReviewResult();
    final analysis = ReviewAnalysis.fromResult(result);

    expect(analysis.totalOutcomes, 5);
    expect(analysis.filterCounts[ReviewFilter.all], 5);
    expect(analysis.filterCounts[ReviewFilter.correct], 2);
    expect(analysis.filterCounts[ReviewFilter.incorrect], 2);
    expect(analysis.filterCounts[ReviewFilter.missed], 1);

    final bio = analysis.categories.firstWhere(
      (c) => c.category == WasteClassification.biodegradable,
    );
    expect(bio.encountered, 2);
    expect(bio.correct, 2);
    expect(bio.accuracyPercent, 100);

    final residual = analysis.categories.firstWhere(
      (c) => c.category == WasteClassification.residual,
    );
    expect(residual.encountered, 0);
    expect(residual.accuracyPercent, isNull);

    expect(analysis.strongestCategory, WasteClassification.biodegradable);
    expect(analysis.weakestCategory, WasteClassification.recyclable);
    expect(
      analysis.confusedPairs.first.expected,
      WasteClassification.recyclable,
    );
    expect(analysis.confusedPairs.first.selected, WasteClassification.residual);
    expect(analysis.confusedPairs.first.count, 2);
    expect(
      analysis.recommendations.first.message,
      contains('2 recyclable items went into the Residual bin'),
    );
    expect(analysis.recommendations.last.message, contains('used battery'));
    expect(() => analysis.filterCounts.clear(), throwsUnsupportedError);
  });

  testWidgets(
    'AnswerReviewScreen supports filters, empty states, item inspection with back preserving filter, and compact layout',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
      tester.platformDispatcher.textScaleFactorTestValue = 1.25;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final repo = MockLobbyRepository(
        sortingProgress: LocalSortingProgress(_MemoryStorage()),
      );
      final lobby = await repo.loadLobby();
      final mode = lobby.mode(GameMode.catcher);
      final level3 = mode.levels[2];
      final launch = mode.launchLevel(level3)!;
      final result = _sampleReviewResult(completed: false);

      ReviewAction? popped;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () async {
                    popped = await Navigator.of(context).push<ReviewAction>(
                      MaterialPageRoute(
                        builder: (_) => AnswerReviewScreen(
                          launch: launch,
                          result: result,
                          saved: SavedSortingRun(0, mode),
                          audio: SortingAudio()..reducedMotion = true,
                        ),
                      ),
                    );
                  },
                  child: const Text('Open Review'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open Review'));
      await tester.pumpAndSettle();

      expect(find.text('Answer Review · Level 3'), findsOneWidget);
      final logScroller = find.descendant(
        of: find.byKey(const ValueKey('review-scroll')),
        matching: find.byType(Scrollable),
      );
      Future<void> reveal(Finder finder) async {
        await tester.scrollUntilVisible(finder, 100, scrollable: logScroller);
        await tester.pumpAndSettle();
      }

      Future<void> rewindLog() async {
        tester.state<ScrollableState>(logScroller).position.jumpTo(0);
        await tester.pumpAndSettle();
      }

      final coaching = find.byKey(const ValueKey('review-coaching'));
      await reveal(coaching);
      await tester.tap(coaching);
      await tester.pumpAndSettle();
      final tip = find.textContaining(
        '2 recyclable items went into the Residual bin',
      );
      await reveal(tip);
      expect(tip, findsOneWidget);
      await reveal(find.text('Not encountered'));
      await rewindLog();
      final sortingLog = find.byKey(const ValueKey('review-sorting-log'));
      await reveal(sortingLog);
      await tester.tap(sortingLog);
      await tester.pumpAndSettle();

      final missedFilter = find.byKey(const ValueKey('review-filter-missed'));
      await reveal(missedFilter);
      expect(find.text('All (5)'), findsOneWidget);
      expect(find.text('Correct (2)'), findsOneWidget);
      expect(find.text('Incorrect (2)'), findsOneWidget);
      expect(find.text('Missed (1)'), findsOneWidget);
      for (final key in ['review-item-3-0', 'review-item-4-1']) {
        final occurrence = find.byKey(ValueKey(key));
        await reveal(occurrence);
        expect(
          find.descendant(
            of: occurrence,
            matching: find.text('Clean plastic beverage bottle'),
          ),
          findsOneWidget,
        );
      }
      expect(find.byKey(const ValueKey('review-next-level')), findsNothing);
      expect(tester.takeException(), isNull);

      await rewindLog();
      final allFilter = find.byKey(const ValueKey('review-filter-all'));
      await reveal(allFilter);
      await tester.tap(allFilter);
      await tester.pumpAndSettle();
      await reveal(find.byKey(const ValueKey('review-item-5-4')));
      await rewindLog();
      final correctFilter = find.byKey(const ValueKey('review-filter-correct'));
      await reveal(correctFilter);
      await tester.tap(correctFilter);
      await tester.pumpAndSettle();
      await reveal(find.byKey(const ValueKey('review-item-2-1')));
      expect(find.text('Apple core'), findsOneWidget);
      expect(find.text('Clean plastic beverage bottle'), findsNothing);
      await rewindLog();
      await reveal(missedFilter);
      await tester.tap(missedFilter);
      await tester.pumpAndSettle();
      await reveal(find.text('Used battery'));
      expect(find.text('Used battery'), findsOneWidget);
      expect(find.textContaining('Your bin:'), findsNothing);

      // Inspect Used battery -> shows precautions & disposal guidance
      final scrollOffset = tester
          .state<ScrollableState>(logScroller)
          .position
          .pixels;
      await tester.tap(find.text('Used battery'));
      await tester.pumpAndSettle();
      expect(find.text('Item Inspection (1 of 1)'), findsOneWidget);
      await tester.ensureVisible(find.text('HANDLING PRECAUTION'));
      await tester.pumpAndSettle();
      expect(find.text('HANDLING PRECAUTION'), findsOneWidget);
      expect(find.text('RECOMMENDED DISPOSAL'), findsOneWidget);
      expect(find.text('Your Classification'), findsNothing);

      // Android Back from inspection returns to Missed filter (still showing Used battery)
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Used battery'), findsOneWidget);
      expect(
        tester.state<ScrollableState>(logScroller).position.pixels,
        scrollOffset,
      );

      // Back to Results returns ReviewAction.back
      await tester.ensureVisible(
        find.byKey(const ValueKey('review-back-to-results')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('review-back-to-results')));
      await tester.pumpAndSettle();
      expect(popped, ReviewAction.back);
    },
  );

  testWidgets(
    'AnswerReviewScreen handles zero-outcome attempts and exposes Next Level only on eligible completed runs',
    (tester) async {
      final repo = MockLobbyRepository(
        sortingProgress: LocalSortingProgress(_MemoryStorage()),
      );
      final lobby = await repo.loadLobby();
      final mode = lobby.mode(GameMode.catcher);
      final level3 = mode.levels[2];
      final launch = mode.launchLevel(level3)!;

      final emptyResult = SortingResult(
        sessionId: 'empty-1',
        stageId: 'depot',
        levelId: level3.selectionId,
        startedAt: DateTime(2026, 11, 28, 3, 0),
        endedAt: DateTime(2026, 11, 28, 3, 1),
        duration: const Duration(seconds: 60),
        score: 0,
        correct: 0,
        incorrect: 0,
        missed: 0,
        lives: 5,
        bestCombo: 0,
        state: SessionState.failed,
        stars: 0,
        xp: 0,
        events: const [],
      );

      final audio = SortingAudio()..reducedMotion = true;
      final saved = SavedSortingRun(0, mode);
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ShiftResultPanel(
                launch: launch,
                result: emptyResult,
                saved: saved,
                saveFailed: false,
                retrySave: () {},
                audio: audio,
                onRestart: () {},
                onExit: () {},
                onNext: (_) {},
                onReview: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => AnswerReviewScreen(
                      launch: launch,
                      result: emptyResult,
                      saved: saved,
                      audio: audio,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final emptyReview = find.text('Review (0)');
      await tester.ensureVisible(emptyReview);
      await tester.tap(emptyReview);
      await tester.pumpAndSettle();
      final emptyMessage = find.text(
        'No sorting outcomes were recorded in this attempt.',
      );
      await tester.scrollUntilVisible(emptyMessage, 100);
      expect(emptyMessage, findsOneWidget);
      expect(find.byKey(const ValueKey('review-next-level')), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Completed run with nextLevel shows Next Level button
      await tester.pumpWidget(
        MaterialApp(
          home: AnswerReviewScreen(
            key: const ValueKey('completed-attempt'),
            launch: launch,
            result: _sampleReviewResult(completed: true),
            saved: SavedSortingRun(
              100,
              mode,
              nextLevel: PlayRecommendation(mode, mode.levels[3]),
            ),
            audio: SortingAudio()..reducedMotion = true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('review-next-level')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

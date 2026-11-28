import 'package:ecosort/data/local_sorting_progress.dart';
import 'package:ecosort/data/mock_lobby_repository.dart';
import 'package:ecosort/models/level_definition.dart';
import 'package:ecosort/models/lobby_data.dart';
import 'package:ecosort/models/sorting_result.dart';
import 'package:ecosort/waste_catcher/campaign_screen.dart';
import 'package:ecosort/waste_catcher/gameplay/level_completed_screen.dart';
import 'package:ecosort/waste_catcher/gameplay/sorting_audio.dart';
import 'package:ecosort/waste_catcher/gameplay/sorting_game_screen.dart';
import 'package:ecosort/waste_catcher/gameplay/sorting_overlays.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_support.dart';

class _MemoryStorage implements SortingProgressStorage {
  String? _data;

  @override
  Future<String?> read() async => _data;

  @override
  Future<void> write(String value) async {
    _data = value;
  }
}

SortingResult _makeResult({
  required String sessionId,
  required String levelId,
  String stageId = 'depot',
  int score = 1100,
  int correct = 12,
  int incorrect = 1,
  int missed = 0,
  int lives = 4,
  int bestCombo = 6,
  int stars = 3,
  int xp = 100,
  SessionState state = SessionState.completed,
}) => SortingResult(
  sessionId: sessionId,
  stageId: stageId,
  levelId: levelId,
  startedAt: DateTime(2026, 11, 28, 3, 0),
  endedAt: DateTime(2026, 11, 28, 3, 1),
  duration: const Duration(seconds: 42),
  score: score,
  correct: correct,
  incorrect: incorrect,
  missed: missed,
  lives: lives,
  bestCombo: bestCombo,
  state: state,
  stars: stars,
  xp: xp,
  events: const [
    SortingEvent(
      runtimeId: 1,
      itemId: 'banana',
      itemName: 'Banana Peel',
      correctBin: WasteClassification.biodegradable,
      selectedBin: WasteClassification.biodegradable,
      outcome: SortOutcome.correct,
      scoreChange: 100,
      explanation: 'Food scraps compost cleanly.',
      elapsed: Duration(seconds: 4),
    ),
    SortingEvent(
      runtimeId: 2,
      itemId: 'bottle',
      itemName: 'Plastic Bottle',
      correctBin: WasteClassification.recyclable,
      selectedBin: WasteClassification.residual,
      outcome: SortOutcome.incorrect,
      scoreChange: -25,
      explanation: 'Clean plastic bottles belong in Recyclable.',
      elapsed: Duration(seconds: 9),
    ),
  ],
);

void main() {
  testWidgets(
    'Failed attempts do not render LevelCompletedOverlay; completed runs show stars, score, XP, level-up, unlocks, and review',
    (tester) async {
      final repo = MockLobbyRepository(
        sortingProgress: LocalSortingProgress(_MemoryStorage()),
      );
      final initial = await repo.loadLobby();
      final mode = initial.mode(GameMode.catcher);
      final level3 = mode.levels[2];
      final launch = mode.launchLevel(level3)!;

      // Failed result uses ShiftResultPanel's non-victory branch, never LevelCompletedOverlay
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ShiftResultPanel(
              launch: launch,
              result: _makeResult(
                sessionId: 'fail-1',
                levelId: level3.selectionId,
                state: SessionState.failed,
                stars: 0,
                lives: 0,
              ),
              saved: SavedSortingRun(0, mode),
              saveFailed: false,
              retrySave: () {},
              audio: SortingAudio()..reducedMotion = true,
              onRestart: () {},
              onExit: () {},
              onNext: (_) {},
            ),
          ),
        ),
      );
      expect(find.byType(LevelCompletedOverlay), findsNothing);
      expect(find.text('Shift Ended'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Completed result with 3 stars, NEW BEST!, LEVEL UP!, and unlocked Level 4
      final result = _makeResult(
        sessionId: 'win-l3',
        levelId: level3.selectionId,
        score: 1250,
        stars: 3,
        xp: 250,
      );
      final xpAwarded = await repo.recordSortingResult(result);
      expect(xpAwarded, 250);
      final updated = await repo.loadLobby();
      final afterMode = updated.mode(GameMode.catcher);
      final prevPlayer = PlayerSummary(
        displayName: 'Mika Reyes',
        level: 3,
        totalXp: 1450,
        levelStartXp: 1000,
        nextLevelXp: 1500,
        gamesPlayed: 9,
        bestScore: 1840,
      );
      final nextPlayer = PlayerSummary(
        displayName: 'Mika Reyes',
        level: 4,
        totalXp: 1550,
        levelStartXp: 1500,
        nextLevelXp: 2000,
        gamesPlayed: 10,
        bestScore: 1840,
      );

      var nextTapped = 0;
      var replayTapped = 0;
      var exitTapped = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(size: Size(320, 568)),
            child: Scaffold(
              body: ShiftResultPanel(
                launch: launch,
                result: result,
                saved: SavedSortingRun(
                  xpAwarded,
                  afterMode,
                  previousPlayer: prevPlayer,
                  updatedPlayer: nextPlayer,
                  previousBestScore: 1000,
                  previousStars: 0,
                  unlockedLevels: [afterMode.levels[3]],
                  nextLevel: afterMode.launchLevel(afterMode.levels[3]),
                ),
                saveFailed: false,
                retrySave: () {},
                audio: SortingAudio()..reducedMotion = true,
                onRestart: () => replayTapped++,
                onExit: () => exitTapped++,
                onNext: (_) => nextTapped++,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LevelCompletedOverlay), findsOneWidget);
      expect(find.text('Mission Complete'), findsOneWidget);
      expect(find.text('Level 3 · Waste Challenge'), findsOneWidget);
      expect(find.text('1,250'), findsOneWidget);
      expect(find.text('NEW BEST!'), findsOneWidget);
      expect(find.text('LEVEL UP! LV 3 → LV 4'), findsOneWidget);
      expect(find.text('+250 XP'), findsOneWidget);
      expect(find.text('NEW LEVEL UNLOCKED · LEVEL 4'), findsOneWidget);
      expect(find.byKey(const ValueKey('victory-next-level')), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Review Answers opens item-level outcomes & explanations and returns
      await tester.ensureVisible(find.byKey(const ValueKey('victory-review-answers')));
      await tester.tap(find.byKey(const ValueKey('victory-review-answers')));
      await tester.pumpAndSettle();
      expect(find.text('SESSION ANSWER REVIEW'), findsOneWidget);
      expect(find.text('Banana Peel'), findsOneWidget);
      expect(find.text('Food scraps compost cleanly.'), findsOneWidget);
      await tester.ensureVisible(find.text('Back to Results'));
      await tester.tap(find.text('Back to Results'));
      await tester.pumpAndSettle();

      // Double-tap guard on Next Level
      await tester.ensureVisible(find.byKey(const ValueKey('victory-next-level')));
      await tester.tap(find.byKey(const ValueKey('victory-next-level')));
      await tester.tap(find.byKey(const ValueKey('victory-next-level')));
      expect(nextTapped, 1);
      expect(replayTapped, 0);
      expect(exitTapped, 0);
    },
  );

  testWidgets(
    'Stage completion, final campaign completion (no Next Level), and replay protection render accurately',
    (tester) async {
      final repo = MockLobbyRepository(
        sortingProgress: LocalSortingProgress(_MemoryStorage()),
      );
      final initial = await repo.loadLobby();
      final mode = initial.mode(GameMode.catcher);
      final level5 = mode.levels[4];
      final level20 = mode.levels[19];

      // 1) Stage completion banner
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LevelCompletedOverlay(
              launch: PlayRecommendation(mode, level5),
              result: _makeResult(
                sessionId: 'stage-1-end',
                levelId: level5.selectionId,
                stars: 2,
                score: 1120,
              ),
              saved: SavedSortingRun(
                120,
                mode,
                stageCompleted: level5.definition!.stage,
                unlockedLevels: [mode.levels[5]],
                nextLevel: PlayRecommendation(mode, mode.levels[5]),
              ),
              saveFailed: false,
              retrySave: () {},
              audio: SortingAudio()..reducedMotion = true,
              onRestart: () {},
              onExit: () {},
              onNext: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Stage Complete'), findsOneWidget);
      expect(find.text('DEPOT TRAINING COMPLETE'), findsOneWidget);
      expect(find.byKey(const ValueKey('victory-next-level')), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 2) Final campaign completion: Tideglass Guardian, no Next Level button, Replay (+0 XP)
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LevelCompletedOverlay(
              launch: PlayRecommendation(mode, level20, replay: true),
              result: _makeResult(
                sessionId: 'final-win',
                levelId: level20.selectionId,
                stars: 1,
                score: 950,
              ),
              saved: SavedSortingRun(
                0,
                mode,
                previousBestScore: 1500,
                previousStars: 3,
                campaignCompleted: true,
                nextLevel: null,
              ),
              saveFailed: false,
              retrySave: () {},
              audio: SortingAudio()..reducedMotion = true,
              onRestart: () {},
              onExit: () {},
              onNext: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Tideglass Guardian'), findsOneWidget);
      expect(find.text('ALL CAMPAIGN LEVELS CLEARED'), findsOneWidget);
      expect(find.text('NEW BEST!'), findsNothing);
      expect(find.byKey(const ValueKey('victory-next-level')), findsNothing);
      expect(find.byKey(const ValueKey('victory-replay-level')), findsOneWidget);
      expect(find.byKey(const ValueKey('victory-return-campaign')), findsOneWidget);
    },
  );

  testWidgets(
    'Completing Level 3 via repository updates Campaign, Games, and Home Lobby',
    (tester) async {
      final storage = _MemoryStorage();
      final repo = MockLobbyRepository(sortingProgress: LocalSortingProgress(storage));
      await repo.recordSortingResult(
        _makeResult(sessionId: 'l3-clear', levelId: 'wc-waste-challenge', stars: 3, score: 1400),
      );
      // Duplicate sessionId does not award XP again
      expect(
        await repo.recordSortingResult(
          _makeResult(sessionId: 'l3-clear', levelId: 'wc-waste-challenge', stars: 3, score: 1400),
        ),
        0,
      );

      await openLobby(tester, repository: repo);
      expect(find.text('1,360 XP total'), findsOneWidget);
      expect(find.text('17'), findsOneWidget); // 14 + 3 stars
      await tapKey(tester, 'station-catcher');
      expect(find.byType(WasteCatcherLevelScreen), findsOneWidget);
      expect(find.text('3 / 20'), findsOneWidget);
      expect(find.text('9 / 60'), findsOneWidget);
      expect(find.byType(SortingGameScreen), findsNothing);
    },
  );
}

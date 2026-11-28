import 'dart:convert';
import 'dart:math';

import 'package:ecosort/data/local_sorting_progress.dart';
import 'package:ecosort/data/mock_lobby_repository.dart';
import 'package:ecosort/models/lobby_data.dart';
import 'package:ecosort/quiz/quiz_campaign.dart';
import 'package:ecosort/quiz/quiz_game.dart';
import 'package:ecosort/quiz/quiz_levels.dart';
import 'package:ecosort/quiz/quiz_question.dart';
import 'package:ecosort/quiz/quiz_report.dart';
import 'package:ecosort/quiz/quiz_repository.dart';
import 'package:ecosort/quiz/quiz_session.dart';
import 'package:ecosort/quiz/quiz_tutorial.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_support.dart';

Future<void> _tapVisible(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(ValueKey(key)));
  await tester.pump();
  await tapKey(tester, key);
}

class _MemoryStorage implements SortingProgressStorage {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String data) async {
    value = data;
  }
}

class _FixedQuizRepository implements QuizQuestionRepository {
  _FixedQuizRepository(this.rounds);
  final List<QuizRound> rounds;

  @override
  List<QuizRound> select(QuizLevel level, Random random) => rounds;

  @override
  QuizRound practice(String id, Random random) =>
      defaultQuizRepository.practice(id, random);
}

List<QuizRound> _allSixTypeRounds() {
  final ids = [
    'visual-banana',
    'material-aluminum',
    'claim-symbols',
    'case-used-battery',
    'match-starter',
    'order-batch-card',
  ];
  return [
    for (final id in ids) defaultQuizRepository.practice(id, Random(7)),
  ];
}

QuizResult _quizResult(
  int index, {
  String id = 'attempt',
  int score = 400,
  int stars = 3,
  QuizFailure? failure,
}) {
  final level = quizLevels[index];
  final now = DateTime.utc(2026, 11, 28, 12, index);
  return QuizResult(
    levelId: level.definition.id,
    stageId: level.definition.stage!.id,
    sessionId: '$id-$index',
    startedAt: now,
    endedAt: now.add(const Duration(seconds: 25)),
    elapsed: const Duration(seconds: 25),
    score: score,
    energy: failure == QuizFailure.energy ? 0 : level.energy,
    bestStreak: failure == null ? level.slots.length : 1,
    stars: failure == null ? stars : 0,
    xp: failure == null ? level.xp : 0,
    failure: failure,
    outcomes: const [],
  );
}

void main() {
  setUpAll(loadGameFonts);

  test('Eco Quiz sequential unlocks, replay XP guard, and tutorial flag persist cleanly', () async {
    final storage = _MemoryStorage();
    final repo = MockLobbyRepository(
      newPlayer: true,
      sortingProgress: LocalSortingProgress(storage),
    );
    var state = (await repo.loadLobby()).mode(GameMode.quiz);
    expect(state.levels.length, 20);
    expect(state.nextLevel?.number, 1);
    expect(state.launchLevel(state.levels[1]), isNull);
    expect(await repo.recordQuizResult(_quizResult(1, id: 'locked')), 0);

    for (var i = 0; i < quizLevels.length; i++) {
      final xp = await repo.recordQuizResult(_quizResult(i, id: 'clear', stars: 2, score: 300 + i));
      expect(xp, quizLevels[i].xp);
      final after = (await repo.loadLobby()).mode(GameMode.quiz);
      expect(after.cleared, i + 1);
      if (i + 1 < quizLevels.length) {
        expect(after.nextLevel?.number, i + 2);
      } else {
        expect(after.isComplete, isTrue);
        expect(after.nextLevel, isNull);
      }
    }

    // Replay grants 0 XP, preserves higher stars, updates personal best score
    expect(
      await repo.recordQuizResult(_quizResult(0, id: 'replay', stars: 1, score: 999)),
      0,
    );
    await repo.completeQuizTutorial();
    final reloaded = (await MockLobbyRepository(
      newPlayer: true,
      sortingProgress: LocalSortingProgress(storage),
    ).loadLobby()).mode(GameMode.quiz);
    expect(reloaded.levels.first.stars, 2);
    expect(reloaded.levels.first.personalBestScore, 999);
    expect(jsonDecode(storage.value!)['quizTutorialCompleted'], isTrue);
  });

  testWidgets('QuizCampaignScreen shows 4 stages and launches QuizTutorialScreen', (tester) async {
    final repo = MockLobbyRepository(
      sortingProgress: LocalSortingProgress(_MemoryStorage()),
    );
    final mode = (await repo.loadLobby()).mode(GameMode.quiz);
    var tutorialOpened = false;

    await tester.pumpWidget(
      MaterialApp(
        home: QuizCampaignScreen(
          mode: mode,
          onRefresh: () async => (await repo.loadLobby()).mode(GameMode.quiz),
          onPlay: (_) async => null,
          onTutorial: (canPlay) async {
            tutorialOpened = canPlay;
            await Navigator.of(tester.element(find.byType(QuizCampaignScreen))).push(
              MaterialPageRoute<bool>(
                builder: (_) => QuizTutorialScreen(
                  canPlay: canPlay,
                  onComplete: repo.completeQuizTutorial,
                ),
              ),
            );
            return false;
          },
        ),
      ),
    );
    await advance(tester);

    expect(find.text('Field Laboratory'), findsOneWidget);
    expect(find.text('2 of 20 missions cleared'), findsOneWidget);
    for (var s = 1; s <= 4; s++) {
      expect(find.byKey(ValueKey('quiz-stage-$s')), findsOneWidget);
    }

    await tapKey(tester, 'quiz-stage-4');
    expect(find.text('Clear prerequisite to unlock'), findsOneWidget);

    await tapKey(tester, 'quiz-stage-1');
    await tapKey(tester, 'quiz-tutorial');
    expect(tutorialOpened, isTrue);
    expect(find.byType(QuizTutorialScreen), findsOneWidget);

    // Advance from Welcome to Specimen Inspection practice
    await tapKey(tester, 'quiz-training-continue');
    expect(find.byKey(const ValueKey('quiz-inspect')), findsOneWidget);
    await tapKey(tester, 'quiz-skip');
    expect(find.byType(QuizCampaignScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('QuizGameScreen supports all 6 challenge types, pause/lifecycle, victory, and review', (tester) async {
    final repo = MockLobbyRepository(
      sortingProgress: LocalSortingProgress(_MemoryStorage()),
    );
    final lobby = await repo.loadLobby();
    final baseMode = lobby.mode(GameMode.quiz);
    final unlockedLevels = [
      for (final level in baseMode.levels)
        LevelProgress(level.number, level.number <= 5 ? LevelState.available : level.state,
            stars: level.stars, personalBestScore: level.personalBestScore, definition: level.definition),
    ];
    final mode = ModeProgress(
      game: baseMode.game,
      levels: unlockedLevels,
      available: true,
      personalBestScore: baseMode.personalBestScore,
    );
    final level5 = mode.levels[4];
    final launch = PlayRecommendation(mode, level5);
    final rounds = _allSixTypeRounds();
    // Level 5 has 6 slots; replace with our 6-type round fixture
    expect(quizLevels[4].slots.length, 6);

    QuizReward? lastReward;
    await tester.pumpWidget(
      MaterialApp(
        home: QuizGameScreen(
          launch: launch,
          repository: _FixedQuizRepository(rounds),
          saveResult: (result) async {
            lastReward = QuizReward(
              xp: result.xp,
              previousBest: 100,
              next: PlayRecommendation(mode, mode.levels[5]),
              unlocked: mode.levels[5],
            );
            return lastReward!;
          },
        ),
      ),
    );
    await advance(tester);

    // Test lifecycle auto-pause (backgrounding pauses; returning does not auto-resume)
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.text('RESEARCH PAUSED'), findsOneWidget);
    await tapKey(tester, 'quiz-resume');

    // 1. Visual identification + specimen zoom inspection
    expect(find.byKey(const ValueKey('quiz-inspect')), findsOneWidget);
    await tapKey(tester, 'quiz-inspect');
    expect(find.text('Specimen inspection'), findsOneWidget);
    await tester.tap(find.byTooltip('Close inspection'));
    await advance(tester);

    // Test pause, settings, and resume
    await tapKey(tester, 'quiz-pause');
    expect(find.text('RESEARCH PAUSED'), findsOneWidget);
    await tester.tap(find.text('Sound & Motion Settings'));
    await advance(tester);
    expect(find.text('Reduced Motion'), findsOneWidget);
    await tapKey(tester, 'back-from-settings');
    await tapKey(tester, 'quiz-resume');

    await _tapVisible(tester, 'quiz-option-biodegradable');
    await tapKey(tester, 'quiz-submit');
    expect(find.text('Correct'), findsOneWidget);
    await tapKey(tester, 'quiz-next');

    // 2. Material recognition
    await _tapVisible(tester, 'quiz-option-metal');
    await tapKey(tester, 'quiz-submit');
    await tapKey(tester, 'quiz-next');

    // 3. True or false
    final truthAnswer = (rounds[2].question.task as ChoiceTask).answer;
    await _tapVisible(tester, 'quiz-option-$truthAnswer');
    await tapKey(tester, 'quiz-submit');
    await tapKey(tester, 'quiz-next');

    // 4. Field scenario
    final scenarioAnswer = (rounds[3].question.task as ChoiceTask).answer;
    await _tapVisible(tester, 'quiz-option-$scenarioAnswer');
    await tapKey(tester, 'quiz-submit');
    await tapKey(tester, 'quiz-next');

    // 5. Matching
    final matchTask = rounds[4].question.task as MatchTask;
    for (final id in rounds[4].itemOrder) {
      await tester.ensureVisible(find.byKey(ValueKey('quiz-specimen-$id')));
      await tapKey(tester, 'quiz-specimen-$id');
      final dest = matchTask.answers[id]!;
      await tester.ensureVisible(find.byKey(ValueKey('quiz-match-$dest')));
      await tapKey(tester, 'quiz-match-$dest');
    }
    await tester.ensureVisible(find.byKey(const ValueKey('quiz-submit')));
    await tapKey(tester, 'quiz-submit');
    await tapKey(tester, 'quiz-next');

    // 6. Sequence: move steps into acceptedOrders.first
    final seqTask = rounds[5].question.task as SequenceTask;
    final targetOrder = seqTask.acceptedOrders.first;
    final current = rounds[5].initialOrder.toList();
    for (var i = 0; i < targetOrder.length; i++) {
      final idx = current.indexOf(targetOrder[i]);
      for (var pos = idx; pos > i; pos--) {
        await tester.ensureVisible(find.byKey(ValueKey('quiz-step-up-$pos')));
        await tapKey(tester, 'quiz-step-up-$pos');
        final moved = current.removeAt(pos);
        current.insert(pos - 1, moved);
      }
    }
    await tester.ensureVisible(find.byKey(const ValueKey('quiz-submit')));
    await tapKey(tester, 'quiz-submit');
    await tapKey(tester, 'quiz-next');

    // Victory report
    expect(find.text('Mission Cleared'), findsOneWidget);
    expect(find.text('+${quizLevels[4].xp} XP'), findsOneWidget);
    expect(find.text('New personal best'), findsOneWidget);
    expect(find.textContaining('Mission 6 unlocked'), findsOneWidget);
    expect(lastReward, isNotNull);

    // Open Answer Review & verify filters
    await tester.ensureVisible(find.byKey(const ValueKey('quiz-review')));
    await tapKey(tester, 'quiz-review');
    expect(find.byType(QuizReviewScreen), findsOneWidget);
    expect(find.text('All (6)'), findsOneWidget);
    expect(find.text('Correct (6)'), findsOneWidget);
    await tapKey(tester, 'quiz-filter-incorrect');
    expect(find.text('No questions in this filter.'), findsOneWidget);
    await tapKey(tester, 'quiz-filter-all');
    await tester.ensureVisible(find.byKey(const ValueKey('quiz-review-question-0')));
    await tapKey(tester, 'quiz-review-question-0');
    expect(find.text('Correct answer'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Compact 320x568 viewport and failure report render cleanly without overflow', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final repo = MockLobbyRepository(
      sortingProgress: LocalSortingProgress(_MemoryStorage()),
    );
    final mode = (await repo.loadLobby()).mode(GameMode.quiz);
    final launch = PlayRecommendation(mode, mode.levels[2]);
    final rounds = _allSixTypeRounds();
    final failedResult = _quizResult(2, failure: QuizFailure.energy, score: 100);

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.25)),
          child: Scaffold(
            body: QuizReport(
              result: failedResult,
              launch: launch,
              level: quizLevels[2],
              reward: const QuizReward(xp: 0),
              saving: false,
              saveFailed: false,
              reducedMotion: true,
              onRetry: () {},
              onExit: () {},
              onNext: (_) {},
              onReview: () {},
              onSaveAgain: () {},
            ),
          ),
        ),
      ),
    );
    await advance(tester);

    expect(find.text('Mission Incomplete'), findsOneWidget);
    expect(find.text('Research energy depleted'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Retry Mission'), 120);
    await advance(tester);
    expect(find.text('Retry Mission'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Also verify QuizGameScreen on compact 320x568
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.25)),
          child: QuizGameScreen(
            launch: launch,
            repository: _FixedQuizRepository(rounds),
            saveResult: (_) async => const QuizReward(xp: 0),
          ),
        ),
      ),
    );
    await advance(tester);
    expect(find.byKey(const ValueKey('quiz-pause')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

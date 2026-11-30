import 'dart:convert';
import 'dart:math';

import 'package:ecosort/data/local_sorting_progress.dart';
import 'package:ecosort/data/mock_lobby_repository.dart';
import 'package:ecosort/data/mock_waste_catalog.dart';
import 'package:ecosort/leaderboard/data/local_leaderboard_repository.dart';
import 'package:ecosort/leaderboard/data/shared_leaderboard_repository.dart';
import 'package:ecosort/leaderboard/models/leaderboard_models.dart';
import 'package:ecosort/leaderboard/screens/competitor_detail_screen.dart';
import 'package:ecosort/leaderboard/screens/leaderboard_screen.dart';
import 'package:ecosort/leaderboard/screens/personal_ranking_screen.dart';
import 'package:ecosort/leaderboard/screens/ranking_rules_screen.dart';
import 'package:ecosort/leaderboard/services/ranking_period.dart';
import 'package:ecosort/leaderboard/services/ranking_policy.dart';
import 'package:ecosort/maze/maze_result.dart';
import 'package:ecosort/models/lobby_data.dart';
import 'package:ecosort/models/maze_material.dart';
import 'package:ecosort/models/sorting_result.dart';
import 'package:ecosort/quiz/quiz_question.dart';
import 'package:ecosort/quiz/quiz_repository.dart';
import 'package:ecosort/quiz/quiz_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase/supabase.dart';

import 'test_support.dart';

class _MemoryStorage implements SortingProgressStorage {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String data) async {
    value = data;
  }
}

void main() {
  setUpAll(loadGameFonts);

  test(
    'official Android leaderboard keeps server ranks on later pages',
    () async {
      final client = SupabaseClient(
        'https://example.test',
        'publishable-test',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient((request) async {
          expect(request.url.path, '/rest/v1/rpc/ecosort_rankings');
          expect(jsonDecode(request.body), {
            'mode_key': 'maze',
            'period_key': 'weekly',
            'page_number': 2,
            'page_size': 20,
          });
          return http.Response(
            jsonEncode({
              'entries': [
                {
                  'rank': 21,
                  'name': 'reef_one',
                  'avatar': 'kai',
                  'score': 900,
                  'games': 3,
                  'accuracy': 98.5,
                },
              ],
              'hasMore': true,
              'currentPlayer': null,
            }),
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }),
      );
      addTearDown(client.dispose);
      final repo = SharedLeaderboardRepository(
        client,
        () async => const PlayerSummary(
          displayName: 'Explorer',
          level: 1,
          totalXp: 0,
          levelStartXp: 0,
          nextLevelXp: 500,
          gamesPlayed: 0,
          bestScore: 0,
        ),
      );
      final result = await repo.loadLeaderboard(
        const LeaderboardQuery(
          mode: RankingMode.maze,
          period: RankingPeriod.weekly,
          page: 2,
        ),
      );
      expect(result.availability, RankingAvailability.online);
      expect(result.entries.single.rank, 21);
      expect(result.entries.single.accuracy, 98.5);
      expect(result.entries.single.avatarAsset, contains('kai'));
      expect(result.personal.officialRank, isNull);
      expect(result.hasMore, isTrue);
    },
  );

  test('RankingPolicy enforces eligibility, deduplication, accuracy, and tie-breaking', () {
    const policy = RankingPolicy();
    final t1 = DateTime.utc(2026, 11, 28, 2, 0);
    final t2 = DateTime.utc(2026, 11, 28, 3, 0);

    final sessions = [
      // Eligible completed Catcher run
      RankingSession(
        sessionId: 's1',
        playerId: 'p1',
        mode: GameMode.catcher,
        levelId: 'wc-sorting-basics',
        score: 500,
        completed: true,
        achievedAt: t1,
        correctCount: 8,
        attemptCount: 10,
      ),
      // Duplicate sessionId must be ignored
      RankingSession(
        sessionId: 's1',
        playerId: 'p1',
        mode: GameMode.catcher,
        levelId: 'wc-sorting-basics',
        score: 500,
        completed: true,
        achievedAt: t1,
        correctCount: 8,
        attemptCount: 10,
      ),
      // Distinct legitimate replay counts
      RankingSession(
        sessionId: 's2',
        playerId: 'p1',
        mode: GameMode.catcher,
        levelId: 'wc-sorting-basics',
        score: 700,
        completed: true,
        achievedAt: t2,
        correctCount: 10,
        attemptCount: 10,
      ),
      // Failed, tutorial, practice, abandoned must be excluded
      RankingSession(
        sessionId: 's3',
        playerId: 'p1',
        mode: GameMode.catcher,
        levelId: 'wc-sorting-basics',
        score: 999,
        completed: false,
        achievedAt: t2,
      ),
      RankingSession(
        sessionId: 's4',
        playerId: 'p1',
        mode: GameMode.quiz,
        levelId: 'quiz-l1',
        score: 999,
        completed: true,
        achievedAt: t2,
        isPractice: true,
      ),
      RankingSession(
        sessionId: 's5',
        playerId: 'p1',
        mode: GameMode.maze,
        levelId: 'maze-l1',
        score: 999,
        completed: true,
        achievedAt: t2,
        isTutorial: true,
      ),
    ];

    final stats = policy.computeStats(
      sessions,
      RankingMode.overall,
      RankingPeriod.allTime,
      t2,
    );
    expect(stats.totalScore, 1200);
    expect(stats.gamesCompleted, 2);
    expect(stats.personalBestScore, 700);
    expect(stats.accuracy, 90.0); // 18 / 20 = 90%

    // Zero denominator returns null accuracy (never fake 100%)
    expect(
      policy.aggregateAccuracy([
        RankingSession(
          sessionId: 'zero',
          playerId: 'p2',
          mode: GameMode.catcher,
          levelId: 'wc-1',
          score: 100,
          completed: true,
          achievedAt: t1,
          correctCount: 0,
          attemptCount: 0,
        ),
      ]),
      isNull,
    );

    // Tie-breaking: score desc -> accuracy desc -> earlier achievement time -> playerId asc
    final ranked = policy.rankEntries([
      LeaderboardEntry(
        publicPlayerId: 'b',
        displayName: 'B',
        totalScore: 1000,
        gamesCompleted: 2,
        accuracy: 85.0,
        achievementTime: t1,
      ),
      LeaderboardEntry(
        publicPlayerId: 'a',
        displayName: 'A',
        totalScore: 1000,
        gamesCompleted: 2,
        accuracy: 90.0,
        achievementTime: t2,
      ),
      LeaderboardEntry(
        publicPlayerId: 'c',
        displayName: 'C',
        totalScore: 1000,
        gamesCompleted: 2,
        accuracy: 90.0,
        achievementTime: t1, // Earlier than A -> ranks above A
      ),
    ]);
    expect(ranked.map((e) => e.publicPlayerId), ['c', 'a', 'b']);
    expect(ranked.map((e) => e.rank), [1, 2, 3]);
  });

  test('RankingPeriodCalculator uses Asia/Manila boundaries including Monday weeks and year rollover', () {
    const calc = RankingPeriodCalculator();
    // 2026-12-31 16:30 UTC is 2027-01-01 00:30 Asia/Manila (Friday)
    final manilaNewYear = DateTime.utc(2026, 12, 31, 16, 30);

    final daily = calc.windowFor(RankingPeriod.daily, manilaNewYear);
    expect(daily.contains(DateTime.utc(2026, 12, 31, 16, 0)), isTrue);
    expect(daily.contains(DateTime.utc(2026, 12, 31, 15, 59)), isFalse);
    expect(daily.contains(null), isFalse);

    // Weekly starts Monday 2026-12-28 00:00 Manila = 2026-12-27 16:00 UTC
    final weekly = calc.windowFor(RankingPeriod.weekly, manilaNewYear);
    expect(weekly.contains(DateTime.utc(2026, 12, 27, 16, 0)), isTrue);
    expect(weekly.contains(DateTime.utc(2026, 12, 27, 15, 59)), isFalse);

    // Monthly starts 2027-01-01 00:00 Manila = 2026-12-31 16:00 UTC
    final monthly = calc.windowFor(RankingPeriod.monthly, manilaNewYear);
    expect(monthly.contains(DateTime.utc(2026, 12, 31, 16, 0)), isTrue);
    expect(monthly.contains(DateTime.utc(2026, 12, 31, 15, 59)), isFalse);
  });

  test('LocalLeaderboardRepository adapts real Catcher, Maze, and Quiz receipts without fake ranks', () async {
    final storage = _MemoryStorage();
    final progress = LocalSortingProgress(storage);
    final now = DateTime.utc(2026, 11, 28, 5, 0);

    await progress.record(
      SortingResult(
        sessionId: 'wc-1',
        stageId: 'depot',
        levelId: 'wc-sorting-basics',
        startedAt: now,
        endedAt: now.add(const Duration(seconds: 30)),
        duration: const Duration(seconds: 30),
        score: 800,
        correct: 8,
        incorrect: 2,
        missed: 0,
        lives: 3,
        bestCombo: 4,
        state: SessionState.completed,
        stars: 2,
        xp: 80,
        events: const [],
      ),
      alreadyCleared: false,
    );

    final banana = wasteCatalog.firstWhere((e) => e.id == 'banana');
    await progress.recordMaze(
      MazeResult(
        sessionId: 'mz-1',
        levelId: 'maze-l1',
        stageId: 'maze-foundations',
        startedAt: now,
        endedAt: now.add(const Duration(seconds: 20)),
        duration: const Duration(seconds: 20),
        score: 200,
        lives: 5,
        bestCombo: 2,
        stars: 3,
        xp: 90,
        state: SessionState.completed,
        deliveries: [
          MazeDelivery(
            item: banana,
            selected: MazeMaterial.organic,
            outcome: MazeOutcome.correct,
            scoreChange: 100,
            elapsed: const Duration(seconds: 4),
          ),
        ],
      ),
      alreadyCleared: false,
    );

    final round = defaultQuizRepository.practice('visual-banana', Random(1));
    await progress.recordQuiz(
      QuizResult(
        levelId: 'quiz-l1',
        stageId: 'quiz-foundations',
        sessionId: 'qz-1',
        startedAt: now,
        endedAt: now.add(const Duration(seconds: 15)),
        elapsed: const Duration(seconds: 15),
        score: 100,
        energy: 5,
        bestStreak: 1,
        stars: 3,
        xp: 90,
        failure: null,
        outcomes: [
          QuizOutcome(
            round: round,
            response: const QuizChoice('biodegradable'),
            grade: QuizGrade({'choice': true}),
            points: 100,
            energyChange: 0,
            timeSpent: const Duration(seconds: 3),
          ),
        ],
      ),
      alreadyCleared: false,
    );

    final repo = LocalLeaderboardRepository(
      playerProvider: () async => (await MockLobbyRepository(
        newPlayer: true,
        sortingProgress: progress,
      ).loadLobby()).player,
      progress: progress,
      nowUtc: () => now.add(const Duration(minutes: 5)),
    );

    final overall = await repo.loadLeaderboard(const LeaderboardQuery());
    expect(overall.availability, RankingAvailability.localOnly);
    expect(overall.entries, isEmpty); // Never fabricates competitors
    expect(overall.personal.officialRank, isNull); // Never assigns fake Rank 1
    expect(overall.personal.totalScore, 1100);
    expect(overall.personal.gamesCompleted, 3);
    expect(overall.personal.accuracy!.round(), 83); // 10 / 12 = 83.3%

    final mazeOnly = await repo.loadLeaderboard(
      const LeaderboardQuery(mode: RankingMode.maze),
    );
    expect(mazeOnly.personal.totalScore, 200);
    expect(mazeOnly.personal.gamesCompleted, 1);
  });

  testWidgets(
    'Outpost Records opens from Leaderboard tab, filters modes/periods, and opens details',
    (tester) async {
      await openLobby(tester);
      await tapKey(tester, 'nav-leaderboard');
      expect(find.byType(LeaderboardScreen), findsOneWidget);
      expect(find.text('OUTPOST RECORDS'), findsOneWidget);
      expect(find.text('Local Performance Only'), findsOneWidget);
      expect(
        find.text('Local records — online rank unavailable.'),
        findsOneWidget,
      );

      // Switch mode & period filters
      await tapKey(tester, 'ranking-mode-catcher');
      expect(find.text('SORTING DEPOT'), findsOneWidget);
      await tapKey(tester, 'ranking-period-weekly');

      // Open Ranking Rules -> Back
      await tapKey(tester, 'leaderboard-rules-btn');
      expect(find.byType(RankingRulesScreen), findsOneWidget);
      await closePanel(tester);

      // Open Personal Performance -> Back
      await tester.ensureVisible(
        find.byKey(const ValueKey('leaderboard-personal-details')),
      );
      await tapKey(tester, 'leaderboard-personal-details');
      expect(find.byType(PersonalRankingScreen), findsOneWidget);
      await closePanel(tester);

      // Back to Home
      await closePanel(tester);
      expect(find.text('Mika Reyes'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Test-only preview podium & competitor detail render cleanly on compact 320x568',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final previewEntries = [
        const LeaderboardEntry(
          rank: 1,
          publicPlayerId: 'p1',
          displayName: 'Mika Reyes (Coastal Champion)',
          totalScore: 4200,
          gamesCompleted: 6,
          accuracy: 92,
          isCurrentPlayer: true,
        ),
        const LeaderboardEntry(
          rank: 2,
          publicPlayerId: 'p2',
          displayName: 'Alex Santos',
          totalScore: 3800,
          gamesCompleted: 5,
          accuracy: 88,
        ),
        const LeaderboardEntry(
          rank: 3,
          publicPlayerId: 'p3',
          displayName: 'Kai Cruz',
          totalScore: 3100,
          gamesCompleted: 4,
          accuracy: 80,
        ),
        const LeaderboardEntry(
          rank: 4,
          publicPlayerId: 'p4',
          displayName: 'Sam Rivera',
          totalScore: 2500,
          gamesCompleted: 3,
          accuracy: 75,
        ),
      ];

      final snapshot = LeaderboardSnapshot(
        query: const LeaderboardQuery(),
        availability: RankingAvailability.online,
        entries: previewEntries,
        personal: const PersonalRankingSummary(
          displayName: 'Mika Reyes',
          avatarAsset: 'assets/art/mika.webp',
          mode: RankingMode.overall,
          period: RankingPeriod.allTime,
          officialRank: 1,
          totalScore: 4200,
          gamesCompleted: 6,
          accuracy: 92,
          personalBestScore: 1840,
          modeBreakdown: {},
        ),
        generatedAt: DateTime.utc(2026, 11, 28),
      );

      LeaderboardEntry? tapped;
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.25)),
            child: Scaffold(
              body: LeaderboardScreen(
                snapshot: snapshot,
                loading: false,
                query: const LeaderboardQuery(),
                onQueryChanged: (_) {},
                onRefresh: () async {},
                onOpenRules: () {},
                onOpenPersonalDetails: () {},
                onSelectCompetitor: (e) => tapped = e,
              ),
            ),
          ),
        ),
      );
      await advance(tester);

      expect(find.text('Online Rankings'), findsOneWidget);
      final verticalScroll = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('podium-rank-1')),
        150,
        scrollable: verticalScroll,
      );
      expect(find.byKey(const ValueKey('podium-rank-1')), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('leaderboard-row-p4')),
        150,
        scrollable: verticalScroll,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('leaderboard-row-p4')),
      );
      await tester.pump();
      await tapKey(tester, 'leaderboard-row-p4');
      expect(tapped?.publicPlayerId, 'p4');

      // CompetitorDetailScreen renders public fields only
      await tester.pumpWidget(
        MaterialApp(
          home: CompetitorDetailScreen(
            entry: previewEntries.first,
            mode: RankingMode.overall,
            period: RankingPeriod.allTime,
          ),
        ),
      );
      await advance(tester);
      expect(find.text('Competitor Record'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

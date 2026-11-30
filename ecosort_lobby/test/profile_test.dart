import 'dart:convert';

import 'package:ecosort/data/local_sorting_progress.dart';
import 'package:ecosort/data/mock_lobby_repository.dart';
import 'package:ecosort/data/player_identity_gateway.dart';
import 'package:ecosort/data/mock_waste_catcher_levels.dart';
import 'package:ecosort/profile/models/profile_models.dart';
import 'package:ecosort/profile/screens/game_history_screen.dart';
import 'package:ecosort/profile/screens/history_detail_screen.dart';
import 'package:ecosort/profile/screens/learning_insights_screen.dart';
import 'package:ecosort/profile/screens/performance_analytics_screen.dart';
import 'package:ecosort/profile/screens/personal_records_screen.dart';
import 'package:ecosort/profile/screens/station_mastery_screen.dart';
import 'package:ecosort/profile/services/profile_analytics.dart';
import 'package:ecosort/quiz/quiz_levels.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase/supabase.dart';

import 'test_support.dart';

final class _MemoryProgressStorage implements SortingProgressStorage {
  _MemoryProgressStorage([this._raw]);
  String? _raw;

  @override
  Future<String?> read() async => _raw;

  @override
  Future<void> write(String value) async {
    _raw = value;
  }
}

void main() {
  setUpAll(loadGameFonts);

  test(
    'signed-in identity saves to Supabase and hydrates on another device',
    () async {
      Map<String, Object?> remote = {
        'displayName': null,
        'avatarId': null,
        'username': 'reef_one',
        'revision': 0,
      };
      var offline = false;
      final client = SupabaseClient(
        'https://profiles.test',
        'sb_publishable_test',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient((request) async {
          final params = jsonDecode(request.body) as Map;
          expect(params['expected_player'], 'account-a');
          if (offline) {
            return http.Response(
              '{"message":"offline"}',
              503,
              request: request,
            );
          }
          if (request.url.path.endsWith('/ecosort_player_identity_save')) {
            expect(params['expected_revision'], remote['revision']);
            remote = {
              ...remote,
              'displayName': params['display_name'],
              'avatarId': params['avatar_id'],
              'revision': (remote['revision'] as int) + 1,
            };
          }
          return http.Response(
            jsonEncode(remote),
            200,
            request: request,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      addTearDown(client.dispose);
      final old = _MemoryProgressStorage();
      final gateway = PlayerIdentityGateway(client);
      final first = LocalSortingProgress(
        old,
        ecoPlayer: 'account-a',
        identityGateway: gateway,
      );
      await first.savePlayerProfile(
        displayName: 'Reef Explorer',
        avatarId: 'lin',
      );
      final second = LocalSortingProgress(
        _MemoryProgressStorage(),
        ecoPlayer: 'account-a',
        identityGateway: gateway,
      );
      await second.refreshPlayerIdentity();
      expect(await second.readPlayerProfile(), (
        displayName: 'Reef Explorer',
        avatarId: 'lin',
      ));
      expect(await second.readPlayerUsername(), 'reef_one');
      offline = true;
      await expectLater(
        second.savePlayerProfile(displayName: 'Offline Edit', avatarId: 'kai'),
        throwsA(isA<PostgrestException>()),
      );
      expect((await second.readPlayerProfile())?.displayName, 'Reef Explorer');
      expect(
        await LocalSortingProgress(
          _MemoryProgressStorage(),
          ecoPlayer: 'account-b',
        ).readPlayerProfile(),
        isNull,
      );
    },
  );

  test('LocalSortingProgress persists player profile and MockLobbyRepository loads it', () async {
    final storage = _MemoryProgressStorage();
    final progress = LocalSortingProgress(storage);

    expect(await progress.readPlayerProfile(), isNull);
    await progress.savePlayerProfile(
      displayName: 'Kai Explorer',
      avatarId: 'kai',
    );

    final reloaded = LocalSortingProgress(storage);
    final saved = await reloaded.readPlayerProfile();
    expect(saved?.displayName, 'Kai Explorer');
    expect(saved?.avatarId, 'kai');

    final lobby = await MockLobbyRepository(sortingProgress: reloaded)
        .loadLobby();
    expect(lobby.player.displayName, 'Kai Explorer');
    expect(lobby.player.avatarId, 'kai');
    expect(lobby.player.avatarAsset, 'assets/art/profile/avatar_kai.jpg');
  });

  test('ProfileAnalyticsService handles weighted accuracy, zero denominators, period filters, deduplication, and records eligibility', () {
    const analytics = ProfileAnalyticsService();
    final catcherLevelId = mockWasteCatcherLevels.first.id;
    final quizLevelId = quizLevels.first.definition.id;

    final receipts = <SortingReceipt>[
      SortingReceipt(
        'r1',
        catcherLevelId,
        900,
        3,
        true,
        DateTime.utc(2026, 11, 28, 2, 0),
        120,
        const {
          'score': 900,
          'stars': 3,
          'completed': true,
          'correct': 9,
          'incorrect': 1,
          'missed': 0,
          'bestCombo': 6,
          'durationMs': 42000,
        },
      ),
      SortingReceipt(
        'r1',
        catcherLevelId,
        900,
        3,
        true,
        DateTime.utc(2026, 11, 28, 2, 0),
        120,
        const {
          'score': 900,
          'stars': 3,
          'completed': true,
          'correct': 9,
          'incorrect': 1,
          'missed': 0,
        },
      ),
      SortingReceipt(
        'r2',
        quizLevelId,
        1500,
        0,
        false,
        DateTime.utc(2026, 11, 10, 2, 0),
        0,
        const {
          'score': 1500,
          'stars': 0,
          'completed': false,
          'outcomes': [
            {'mark': 'correct'},
            {'mark': 'incorrect'},
          ],
        },
      ),
      SortingReceipt(
        'r3-practice',
        catcherLevelId,
        9999,
        3,
        true,
        DateTime.utc(2026, 11, 28, 1, 0),
        0,
        const {'practice': true, 'score': 9999},
      ),
    ];

    final history = analytics.buildHistory(receipts);
    // Duplicate receipt ID and practice session are excluded.
    expect(history, hasLength(2));
    expect(history.first.sessionId, 'r1');

    // Weighted accuracy across r1 (9/10) and r2 (1/2) = 10/12 = 83.33% (not 70% unweighted).
    final overall = analytics.computePerformance(history);
    expect(overall.totalSessions, 2);
    expect(overall.completedSessions, 1);
    expect(overall.failedSessions, 1);
    expect(overall.overallAccuracy, closeTo(83.33, 0.1));

    // Zero-denominator safety.
    final emptyPerf = analytics.computePerformance(const []);
    expect(emptyPerf.overallAccuracy, isNull);
    expect(emptyPerf.bestScore, isNull);
    expect(emptyPerf.averageScore, isNull);

    // Time-period filter: 7 days from Nov 28 UTC excludes Nov 10.
    final last7 = analytics.filterPerformance(
      history,
      period: PerformancePeriod.last7Days,
      nowUtc: DateTime.utc(2026, 11, 28, 4, 0),
    );
    expect(last7.map((e) => e.sessionId), ['r1']);

    // Personal records exclude failed attempt r2 even though its score (1500) > r1 (900).
    final records = analytics.computeRecords(history);
    expect(records, isNotEmpty);
    expect(records.first.entry.sessionId, 'r1');
    expect(records.first.value, '900 pts');
  });

  testWidgets(
    'Player Record flow edits profile, propagates to Home HUD, and navigates all HQ screens',
    (tester) async {
      final receipt = SortingReceipt(
        'hq-run-1',
        mockWasteCatcherLevels.first.id,
        1840,
        3,
        true,
        DateTime.utc(2026, 11, 28, 2, 0),
        120,
        const {
          'score': 1840,
          'stars': 3,
          'completed': true,
          'correct': 12,
          'incorrect': 1,
          'missed': 0,
          'bestCombo': 7,
          'durationMs': 45000,
        },
      );
      final progress = LocalSortingProgress(
        _MemoryProgressStorage(
          jsonEncode({
            'version': 1,
            'sessions': [receipt.toJson()],
          }),
        ),
      );

      await openLobby(
        tester,
        repository: MockLobbyRepository(sortingProgress: progress),
      );

      // Open Profile tab -> ProfileHqScreen
      await tapKey(tester, 'nav-profile');
      expect(find.text('Player Record'), findsOneWidget);
      expect(find.text('Mika Reyes'), findsOneWidget);

      // Edit Profile -> validate blank name, then save valid name & avatar
      await tapKey(tester, 'profile-edit-btn');
      await tester.enterText(
        find.byKey(const ValueKey('edit-profile-name')),
        ' ',
      );
      await tapKey(tester, 'edit-profile-save');
      expect(find.textContaining('2'), findsWidgets);

      await tester.enterText(
        find.byKey(const ValueKey('edit-profile-name')),
        'Kai Tide',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('avatar-option-kai')),
      );
      await tapKey(tester, 'avatar-option-kai');
      await tester.ensureVisible(
        find.byKey(const ValueKey('edit-profile-save')),
      );
      await tapKey(tester, 'edit-profile-save');
      expect(find.text('Kai Tide'), findsOneWidget);

      // Verify propagation to Home HUD
      await tapKey(tester, 'nav-home');
      expect(find.text('Kai Tide'), findsOneWidget);

      // Return to Profile HQ and check Career, Analytics, Mastery, Records, Insights
      await tapKey(tester, 'nav-profile');
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('hq-nav-career')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tapKey(tester, 'hq-nav-career');
      expect(find.text('Career Progression'), findsOneWidget);
      await closePanel(tester);

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('hq-nav-analytics')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tapKey(tester, 'hq-nav-analytics');
      expect(find.byType(PerformanceAnalyticsScreen), findsOneWidget);
      await tapKey(tester, 'analytics-period-last7Days');
      await closePanel(tester);

      await tester.ensureVisible(find.byKey(const ValueKey('hq-nav-mastery')));
      await tapKey(tester, 'hq-nav-mastery');
      expect(find.byType(StationMasteryScreen), findsOneWidget);
      await closePanel(tester);

      await tester.ensureVisible(find.byKey(const ValueKey('hq-nav-records')));
      await tapKey(tester, 'hq-nav-records');
      expect(find.byType(PersonalRecordsScreen), findsOneWidget);
      await closePanel(tester);

      await tester.ensureVisible(find.byKey(const ValueKey('hq-nav-insights')));
      await tapKey(tester, 'hq-nav-insights');
      expect(find.byType(LearningInsightsScreen), findsOneWidget);
      await closePanel(tester);

      // Game History: search, filter, empty state, and read-only detail
      await tester.ensureVisible(find.byKey(const ValueKey('hq-nav-history')));
      await tapKey(tester, 'hq-nav-history');
      expect(find.byType(GameHistoryScreen), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('history-entry-hq-run-1')));
      await advance(tester);
      expect(find.byType(HistoryDetailScreen), findsOneWidget);
      expect(find.text('Replay Mission'), findsOneWidget);
      expect(
        find.textContaining('Detailed item-by-item review evidence'),
        findsOneWidget,
      );
      await closePanel(tester);

      // Search empty state
      await tester.enterText(
        find.byKey(const ValueKey('history-search-input')),
        'zzzz-nonexistent',
      );
      await advance(tester);
      expect(find.text('No matching missions'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Player Record HQ renders without overflow on compact 320x568 phone at 1.25x text scale',
    (tester) async {
      await openLobby(tester, size: const Size(320, 568), scale: 1.25);
      await tapKey(tester, 'nav-profile');
      expect(find.text('Player Record'), findsOneWidget);
      await tester.drag(find.byType(ListView).first, const Offset(0, -300));
      await advance(tester);
      expect(tester.takeException(), isNull);
    },
  );

  test('ProfileAnalyticsService computes mode comparisons, insights, and chronological recent-10 trends', () {
    const analytics = ProfileAnalyticsService();
    final catcherId = mockWasteCatcherLevels.first.id;
    final quizId = quizLevels.first.definition.id;

    final receipts = <SortingReceipt>[
      for (var i = 0; i < 12; i++)
        SortingReceipt(
          'c-$i',
          catcherId,
          100 + i * 10,
          2,
          true,
          DateTime.utc(2026, 11, 1 + i, 2, 0),
          50,
          const {
            'correct': 9,
            'incorrect': 1,
            'missed': 0,
            'durationMs': 20000,
          },
        ),
      SortingReceipt(
        'q-fail',
        quizId,
        100,
        0,
        false,
        DateTime.utc(2026, 11, 20, 2, 0),
        0,
        const {
          'outcomes': [
            {'mark': 'correct'},
            {'mark': 'incorrect'},
            {'mark': 'incorrect'},
          ],
          'durationMs': 30000,
        },
      ),
    ];

    final history = analytics.buildHistory(receipts);
    final perf = analytics.computePerformance(history);
    // Should keep the 10 most recent sessions in chronological order, ending at q-fail.
    expect(perf.trends, hasLength(10));
    expect(perf.trends.last.sessionId, 'q-fail');
    expect(perf.trends.first.sessionId, 'c-3');

    final byMode = analytics.computeModeComparisons(
      history,
      period: PerformancePeriod.allTime,
      nowUtc: DateTime.utc(2026, 11, 28, 4, 0),
    );
    expect(byMode.values.first.totalSessions, 12);
    expect(byMode.values.last.totalSessions, 1);

    final insights = analytics.computePerformanceInsights(perf, byMode);
    expect(insights.hasSufficientData, isTrue);
    expect(insights.strongestMode?.name, 'catcher');
    expect(insights.practiceMode?.name, 'quiz');

    final emptyInsights = analytics.computePerformanceInsights(
      analytics.computePerformance(const []),
      analytics.computeModeComparisons(
        const [],
        period: PerformancePeriod.allTime,
        nowUtc: DateTime.utc(2026, 11, 28),
      ),
    );
    expect(emptyInsights.hasSufficientData, isFalse);
    expect(emptyInsights.strongestMode, isNull);
  });

  testWidgets(
    'PerformanceAnalyticsScreen renders filters, interactive trends, mode comparison, empty state, and compact layout',
    (tester) async {
      // 1. Empty state on compact 320x568 at 1.25x
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      tester.platformDispatcher.textScaleFactorTestValue = 1.25;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(
        const MaterialApp(home: PerformanceAnalyticsScreen(history: [])),
      );
      await advance(tester);
      expect(find.text('Overall'), findsOneWidget);
      expect(find.text('Eco Quiz'), findsWidgets);
      expect(find.text('Last 30 Days'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('No recorded sessions in this filter yet.'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.text('No recorded sessions in this filter yet.'),
        findsWidgets,
      );
      expect(tester.takeException(), isNull);

      // 2. Multi-session interactive trends + mode comparison + insights
      const analytics = ProfileAnalyticsService();
      final history = analytics.buildHistory([
        SortingReceipt(
          'run-a',
          mockWasteCatcherLevels.first.id,
          450,
          2,
          true,
          DateTime.utc(2026, 11, 27, 2, 0),
          100,
          const {
            'correct': 8,
            'incorrect': 2,
            'missed': 0,
            'durationMs': 25000,
          },
        ),
        SortingReceipt(
          'run-b',
          quizLevels.first.definition.id,
          200,
          0,
          false,
          DateTime.utc(2026, 11, 28, 2, 0),
          0,
          const {
            'outcomes': [
              {'mark': 'correct'},
              {'mark': 'incorrect'},
            ],
            'durationMs': 40000,
          },
        ),
      ]);

      await tester.pumpWidget(
        MaterialApp(
          home: PerformanceAnalyticsScreen(
            history: history,
            nowUtc: () => DateTime.utc(2026, 11, 28, 4, 0),
          ),
        ),
      );
      await advance(tester);
      await tester.ensureVisible(find.byKey(const ValueKey('score-node-0')));
      await tapKey(tester, 'score-node-0');
      expect(find.text('450 pts'), findsOneWidget);

      for (final heading in [
        'ACCURACY TREND',
        'SESSION COMPLETION BREAKDOWN',
        'GAME MODE COMPARISON · ALL TIME',
        'PERFORMANCE INSIGHTS',
      ]) {
        await tester.scrollUntilVisible(
          find.text(heading),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text(heading), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    },
  );
}

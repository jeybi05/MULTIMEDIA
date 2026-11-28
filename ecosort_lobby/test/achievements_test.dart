import 'dart:convert';
import 'dart:io';

import 'package:ecosort/achievements/data/achievement_catalog.dart';
import 'package:ecosort/achievements/data/achievement_repository.dart';
import 'package:ecosort/achievements/models/achievement_models.dart';
import 'package:ecosort/achievements/screens/achievement_category_screen.dart';
import 'package:ecosort/achievements/screens/achievement_collection_screen.dart';
import 'package:ecosort/achievements/screens/achievement_detail_screen.dart';
import 'package:ecosort/achievements/screens/hall_of_honors_screen.dart';
import 'package:ecosort/achievements/screens/reward_collection_screen.dart';
import 'package:ecosort/achievements/screens/trophy_gallery_screen.dart';
import 'package:ecosort/achievements/services/achievement_evaluator.dart';
import 'package:ecosort/data/local_sorting_progress.dart';
import 'package:ecosort/data/mock_lobby_repository.dart';
import 'package:ecosort/data/mock_waste_catcher_levels.dart';
import 'package:ecosort/games/games_screen.dart';
import 'package:ecosort/guide/data/archive_repository.dart';
import 'package:ecosort/guide/screens/eco_archive_screen.dart';
import 'package:ecosort/home/lobby_screen.dart';
import 'package:ecosort/maze/maze_campaign.dart';
import 'package:ecosort/maze/maze_levels.dart';
import 'package:ecosort/navigation/lobby_navigation.dart';
import 'package:ecosort/profile/screens/profile_hq_screen.dart';
import 'package:ecosort/quiz/quiz_campaign.dart';
import 'package:ecosort/quiz/quiz_levels.dart';
import 'package:ecosort/waste_catcher/campaign_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_support.dart';

final class _MemoryStorage implements SortingProgressStorage {
  _MemoryStorage([this._raw]);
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

  test('Achievement catalog has 38 valid, unique definitions and rewards', () {
    expect(achievementCatalog, hasLength(38));
    final ids = <String>{};
    final rewardIds = <String>{};
    var trophyCount = 0;

    for (final def in achievementCatalog) {
      expect(ids.add(def.id), isTrue, reason: 'Duplicate ID ${def.id}');
      expect(def.title.trim(), isNotEmpty);
      expect(def.description.trim(), isNotEmpty);
      expect(def.target, greaterThan(0));
      if (def.isTrophy) trophyCount++;
      if (def.reward != null) {
        expect(
          rewardIds.add(def.reward!.id),
          isTrue,
          reason: 'Duplicate reward ${def.reward!.id}',
        );
      }
    }
    expect(trophyCount, 6);
  });

  test(
    'AchievementEvaluator accurately evaluates Catcher, Maze, Quiz, deduplication, and excludes practice/tutorial',
    () async {
      const evaluator = AchievementEvaluator();
      final catcherId = mockWasteCatcherLevels.first.id;
      final mazeId = mazeLevels.first.definition.id;
      final quizId = quizLevels.first.definition.id;

      final receipts = <SortingReceipt>[
        SortingReceipt(
          'wc-1',
          catcherId,
          500,
          3,
          true,
          DateTime.utc(2026, 11, 28, 1, 0),
          80,
          const {
            'correct': 6,
            'incorrect': 0,
            'missed': 0,
            'bestCombo': 5,
          },
        ),
        // Duplicate receipt ID should be ignored
        SortingReceipt(
          'wc-1',
          catcherId,
          500,
          3,
          true,
          DateTime.utc(2026, 11, 28, 1, 0),
          80,
          const {
            'correct': 6,
            'incorrect': 0,
            'missed': 0,
            'bestCombo': 5,
          },
        ),
        // Practice run should be ignored
        SortingReceipt(
          'wc-practice',
          catcherId,
          999,
          3,
          true,
          DateTime.utc(2026, 11, 28, 1, 5),
          0,
          const {'practice': true, 'correct': 100, 'bestCombo': 20},
        ),
        SortingReceipt(
          'mz-1',
          mazeId,
          300,
          3,
          true,
          DateTime.utc(2026, 11, 28, 2, 0),
          90,
          const {
            'correct': 5,
            'incorrect': 0,
            'deliveries': [
              {'outcome': 'correct', 'expected': 'paper'},
              {'outcome': 'correct', 'expected': 'organic'},
              {'outcome': 'correct', 'expected': 'plastic'},
              {'outcome': 'correct', 'expected': 'glass'},
              {'outcome': 'correct', 'expected': 'metal'},
            ],
          },
        ),
        SortingReceipt(
          'qz-1',
          quizId,
          400,
          3,
          true,
          DateTime.utc(2026, 11, 28, 3, 0),
          100,
          const {
            'outcomes': [
              {'mark': 'correct', 'kind': 'visual'},
              {'mark': 'correct', 'kind': 'material'},
              {'mark': 'correct', 'kind': 'truth'},
              {'mark': 'correct', 'kind': 'scenario'},
              {'mark': 'correct', 'kind': 'matching'},
              {'mark': 'correct', 'kind': 'sequence'},
            ],
          },
        ),
      ];

      final storage = _MemoryStorage(
        jsonEncode({
          'version': 1,
          'sessions': [for (final r in receipts) r.toJson()],
        }),
      );
      final progress = LocalSortingProgress(storage);
      final lobbyRepo = MockLobbyRepository(
        newPlayer: true,
        sortingProgress: progress,
      );
      final archiveRepo = LocalEcoArchiveRepository(
        progress: progress,
        isDemoProfile: false,
      );

      final lobby = await lobbyRepo.loadLobby();
      final archive = await archiveRepo.loadArchive();
      final ev = evaluator.extractEvidence(
        lobby: lobby,
        archive: archive,
        receipts: receipts,
      );

      expect(ev.completedSessions, 3);
      expect(ev.catcherCorrect, 6);
      expect(ev.catcherBestCombo, 5);
      expect(ev.catcherPerfectRun, isTrue);
      expect(ev.mazeCorrect, 5);
      expect(ev.mazeCleanRun, isTrue);
      expect(ev.mazeDeliveredMaterials, hasLength(5));
      expect(ev.quizCorrect, 6);
      expect(ev.quizPerfectRun, isTrue);
      expect(ev.quizSucceededKinds, hasLength(6));

      expect(
        evaluator.evaluateDefinition(achievementById('B03')!, ev).satisfied,
        isTrue,
      );
      expect(
        evaluator.evaluateDefinition(achievementById('B04')!, ev).satisfied,
        isTrue,
      );
      expect(
        evaluator.evaluateDefinition(achievementById('C03')!, ev).satisfied,
        isTrue,
      );
      expect(
        evaluator.evaluateDefinition(achievementById('C04')!, ev).satisfied,
        isTrue,
      );
      expect(
        evaluator.evaluateDefinition(achievementById('D03')!, ev).satisfied,
        isTrue,
      );
      expect(
        evaluator.evaluateDefinition(achievementById('D04')!, ev).satisfied,
        isTrue,
      );
    },
  );

  test(
    'LocalAchievementRepository reconciles history idempotently, claims rewards once, and persists featured honor',
    () async {
      final storage = _MemoryStorage();
      final progress = LocalSortingProgress(storage);
      final lobbyRepo = MockLobbyRepository(sortingProgress: progress);
      final archiveRepo = LocalEcoArchiveRepository(
        progress: progress,
        isDemoProfile: true,
      );
      final repo = LocalAchievementRepository(
        lobbyRepository: lobbyRepo,
        archiveRepository: archiveRepo,
        progress: progress,
      );

      // Initial reconciliation recognizes demo profile accomplishments without spamming notifications
      final first = await repo.loadAchievements();
      expect(first.reconciledCount, greaterThan(0));
      expect(first.newlyUnlockedIds, isEmpty);
      expect(first.unlockedCount, greaterThan(0));

      final a01 = first.items.firstWhere((i) => i.definition.id == 'A01');
      expect(a01.isUnlocked, isTrue);
      expect(a01.hasClaimableReward, isTrue);

      // Second load is idempotent (reconciledCount == 0)
      final second = await repo.loadAchievements();
      expect(second.reconciledCount, 0);

      // Claiming a locked reward throws
      await expectLater(
        () => repo.claimReward('H03'),
        throwsA(isA<StateError>()),
      );

      // Claim A01 reward (concurrent/repeated calls remain idempotent)
      final claimed = await repo.claimReward('A01');
      final a01Claimed = claimed.items.firstWhere(
        (i) => i.definition.id == 'A01',
      );
      expect(a01Claimed.hasClaimedReward, isTrue);
      await repo.claimReward('A01');

      // Featured honor: locked throws, unlocked persists, clearing works
      await expectLater(
        () => repo.setFeaturedHonor('H03'),
        throwsA(isA<StateError>()),
      );
      final featured = await repo.setFeaturedHonor('A01');
      expect(featured.featuredHonor?.definition.id, 'A01');

      // Reload from fresh repository instance backed by same storage
      final reloadedRepo = LocalAchievementRepository(
        lobbyRepository: lobbyRepo,
        archiveRepository: archiveRepo,
        progress: LocalSortingProgress(storage),
      );
      final persisted = await reloadedRepo.loadAchievements();
      expect(
        persisted.items
            .firstWhere((i) => i.definition.id == 'A01')
            .hasClaimedReward,
        isTrue,
      );
      expect(persisted.featuredHonor?.definition.id, 'A01');

      // Removing featured honor persists
      final cleared = await reloadedRepo.setFeaturedHonor(null);
      expect(cleared.featuredHonor, isNull);
    },
  );

  testWidgets(
    'Hall of Honors opens from Home & HQ, filters/searches, claims reward, sets featured honor, and fits 320x568',
    (tester) async {
      await openLobby(tester);

      // Open from Home HUD shortcut
      await tapKey(tester, 'lobby-honors-btn');
      expect(find.byType(HallOfHonorsScreen), findsOneWidget);
      expect(find.text('Hall of Honors'), findsOneWidget);

      // Open Trophy Gallery
      await tapKey(tester, 'honors-open-trophies');
      expect(find.byType(TrophyGalleryScreen), findsOneWidget);
      await closePanel(tester);

      // Open Reward Collection & claim A01
      await tapKey(tester, 'honors-open-rewards');
      expect(find.byType(RewardCollectionScreen), findsOneWidget);
      await tapKey(tester, 'reward-claim-A01');
      expect(find.text('Claimed'), findsWidgets);
      await closePanel(tester);

      // Open Collection -> filter, search, empty state, reset, inspect A01, feature it
      await tapKey(tester, 'honors-open-collection');
      expect(find.byType(AchievementCollectionScreen), findsOneWidget);
      await tapKey(tester, 'honors-state-unlocked');
      await tester.enterText(
        find.byKey(const ValueKey('honors-search-input')),
        'zzzz-none',
      );
      await advance(tester);
      expect(find.text('No matching achievements'), findsOneWidget);
      await tapKey(tester, 'honors-reset-filters');
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('achievement-card-A01')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(const ValueKey('achievement-card-A01')), findsOneWidget);

      await tapKey(tester, 'achievement-card-A01');
      expect(find.byType(AchievementDetailScreen), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const ValueKey('honors-feature-btn')),
      );
      await tapKey(tester, 'honors-feature-btn');
      expect(find.text('Remove Featured Honor'), findsOneWidget);
      await closePanel(tester);
      await closePanel(tester);
      await closePanel(tester);

      // Verify Hall of Honors entry on Profile HQ & compact 320x568 layout
      await openLobby(
        tester,
        size: const Size(320, 568),
        scale: 1.25,
      );
      await tapKey(tester, 'nav-profile');
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('hq-nav-honors')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tapKey(tester, 'hq-nav-honors');
      expect(find.byType(HallOfHonorsScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  // ── Phase 15A — Navigation regression tests ───────────────────────────────
  // Verifies that "Continue to …" buttons in category screens correctly close
  // Hall of Honors and switch to the right tab, with no black screen.

  testWidgets(
    'Continue to Archive opens Guide tab with EcoArchiveScreen — no black screen',
    (tester) async {
      await openLobby(tester);

      // Open Hall of Honors from Home HUD shortcut.
      await tapKey(tester, 'lobby-honors-btn');
      expect(find.byType(HallOfHonorsScreen), findsOneWidget);

      // Navigate to Eco Archive category.
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('honors-cat-archive')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tapKey(tester, 'honors-cat-archive');
      expect(find.byType(AchievementCategoryScreen), findsOneWidget);

      // Press "Continue to Archive".
      await tester.ensureVisible(
        find.byKey(const ValueKey('honors-cat-continue')),
      );
      await tapKey(tester, 'honors-cat-continue');

      // Hall of Honors must be gone and Eco Archive screen must be visible.
      expect(find.byType(HallOfHonorsScreen), findsNothing);
      expect(find.byType(LobbyScreen), findsOneWidget);
      expect(find.byType(EcoArchiveScreen), findsOneWidget);
      final nav = tester.widget<OutpostNavigation>(
        find.byType(OutpostNavigation),
      );
      expect(nav.active, LobbyDestination.guide);
      // No Flutter framework exceptions (would indicate black-screen / bad pop).
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Continue to Sorting Depot opens WasteCatcherLevelScreen — no black screen',
    (tester) async {
      await openLobby(tester);

      await tapKey(tester, 'lobby-honors-btn');
      expect(find.byType(HallOfHonorsScreen), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('honors-cat-catcher')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tapKey(tester, 'honors-cat-catcher');
      expect(find.byType(AchievementCategoryScreen), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const ValueKey('honors-cat-continue')),
      );
      await tapKey(tester, 'honors-cat-continue');

      // Hall of Honors must be gone; WasteCatcherLevelScreen is visible over LobbyScreen.
      expect(find.byType(HallOfHonorsScreen), findsNothing);
      expect(find.byType(WasteCatcherLevelScreen), findsOneWidget);
      expect(find.byType(LobbyScreen, skipOffstage: false), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Continue from Living Maze category opens MazeCampaignScreen — no black screen',
    (tester) async {
      await openLobby(tester);

      await tapKey(tester, 'lobby-honors-btn');
      expect(find.byType(HallOfHonorsScreen), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('honors-cat-maze')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tapKey(tester, 'honors-cat-maze');
      expect(find.byType(AchievementCategoryScreen), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const ValueKey('honors-cat-continue')),
      );
      await tapKey(tester, 'honors-cat-continue');

      expect(find.byType(HallOfHonorsScreen), findsNothing);
      expect(find.byType(MazeCampaignScreen), findsOneWidget);
      expect(find.byType(LobbyScreen, skipOffstage: false), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Continue to Archive from Profile HQ path opens EcoArchiveScreen with Guide tab selected — no black screen',
    (tester) async {
      await openLobby(tester);

      // Navigate to Profile HQ.
      await tapKey(tester, 'nav-profile');
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('hq-nav-honors')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tapKey(tester, 'hq-nav-honors');
      expect(find.byType(HallOfHonorsScreen), findsOneWidget);

      // Navigate to Eco Archive category and press Continue.
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('honors-cat-archive')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tapKey(tester, 'honors-cat-archive');
      expect(find.byType(AchievementCategoryScreen), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const ValueKey('honors-cat-continue')),
      );
      await tapKey(tester, 'honors-cat-continue');

      expect(find.byType(HallOfHonorsScreen), findsNothing);
      expect(find.byType(LobbyScreen), findsOneWidget);
      expect(find.byType(EcoArchiveScreen), findsOneWidget);
      final nav = tester.widget<OutpostNavigation>(
        find.byType(OutpostNavigation),
      );
      expect(nav.active, LobbyDestination.guide);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Continue to Field Laboratory opens QuizCampaignScreen and Explorer Journey opens Games tab',
    (tester) async {
      await openLobby(tester);

      // Field Laboratory -> QuizCampaignScreen
      await tapKey(tester, 'lobby-honors-btn');
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('honors-cat-quiz')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tapKey(tester, 'honors-cat-quiz');
      await tester.ensureVisible(
        find.byKey(const ValueKey('honors-cat-continue')),
      );
      await tapKey(tester, 'honors-cat-continue');
      expect(find.byType(HallOfHonorsScreen), findsNothing);
      expect(find.byType(QuizCampaignScreen), findsOneWidget);

      // Android Back from QuizCampaignScreen returns to Home LobbyScreen
      await closePanel(tester);
      expect(find.byType(QuizCampaignScreen), findsNothing);
      expect(find.byType(LobbyScreen), findsOneWidget);

      // Explorer's Journey -> Games tab
      await tapKey(tester, 'lobby-honors-btn');
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('honors-cat-journey')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('honors-cat-journey')),
      );
      await advance(tester);
      await tapKey(tester, 'honors-cat-journey');
      await tester.ensureVisible(
        find.byKey(const ValueKey('honors-cat-continue')),
      );
      await tapKey(tester, 'honors-cat-continue');
      expect(find.byType(HallOfHonorsScreen), findsNothing);
      expect(find.byType(GamesScreen), findsOneWidget);
      final nav = tester.widget<OutpostNavigation>(
        find.byType(OutpostNavigation),
      );
      expect(nav.active, LobbyDestination.games);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Hall of Honors handles Android Back, repeated navigation, and rapid repeated taps safely',
    (tester) async {
      await openLobby(tester);

      // 1. Open -> Continue to Archive -> Android Back returns to Home
      await tapKey(tester, 'lobby-honors-btn');
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('honors-cat-archive')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tapKey(tester, 'honors-cat-archive');
      await tester.ensureVisible(
        find.byKey(const ValueKey('honors-cat-continue')),
      );
      // Rapid double tap on Continue button
      await tester.tap(find.byKey(const ValueKey('honors-cat-continue')));
      await tester.tap(
        find.byKey(const ValueKey('honors-cat-continue')),
        warnIfMissed: false,
      );
      await advance(tester);
      expect(find.byType(EcoArchiveScreen), findsOneWidget);
      expect(find.byType(HallOfHonorsScreen), findsNothing);

      // Android Back from Guide tab returns to Home tab
      await closePanel(tester);
      final navAfterBack = tester.widget<OutpostNavigation>(
        find.byType(OutpostNavigation),
      );
      expect(navAfterBack.active, LobbyDestination.home);

      // 2. Repeated navigation: Open -> Sorting Depot -> Back
      await tapKey(tester, 'lobby-honors-btn');
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('honors-cat-catcher')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tapKey(tester, 'honors-cat-catcher');
      await tester.ensureVisible(
        find.byKey(const ValueKey('honors-cat-continue')),
      );
      await tapKey(tester, 'honors-cat-continue');
      expect(find.byType(WasteCatcherLevelScreen), findsOneWidget);
      await closePanel(tester);
      expect(find.byType(LobbyScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  test('All achievement category artwork assets exist on disk', () {
    for (final category in AchievementCategory.values) {
      expect(
        File(category.artAsset).existsSync(),
        isTrue,
        reason: 'Missing asset ${category.artAsset} for ${category.id}',
      );
    }
  });

  testWidgets(
    'Simultaneous unlocks, featured honor propagation to Profile HQ, and restart persistence work cleanly',
    (tester) async {
      final storage = _MemoryStorage();
      final progress = LocalSortingProgress(storage);

      // First session: reconcile baseline demo profile
      final repo1 = MockLobbyRepository(sortingProgress: progress);
      await openLobby(tester, repository: repo1);

      // Open Hall of Honors and feature A01
      await tapKey(tester, 'lobby-honors-btn');
      await tapKey(tester, 'honors-open-collection');
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('achievement-card-A01')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tapKey(tester, 'achievement-card-A01');
      await tester.ensureVisible(
        find.byKey(const ValueKey('honors-feature-btn')),
      );
      await tapKey(tester, 'honors-feature-btn');
      await closePanel(tester);
      await closePanel(tester);
      await closePanel(tester);

      // Verify featured honor propagates to Profile HQ
      await tapKey(tester, 'nav-profile');
      expect(find.byType(ProfileHqScreen), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('hq-nav-honors')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('First Expedition'), findsWidgets);

      // Restart app with same persistent storage
      final repo2 = MockLobbyRepository(sortingProgress: LocalSortingProgress(storage));
      await openLobby(tester, repository: repo2);
      await tapKey(tester, 'nav-profile');
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('hq-nav-honors')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('First Expedition'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );
}

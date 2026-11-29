import 'dart:convert';
import 'dart:math';

import 'package:ecosort/data/local_sorting_progress.dart';
import 'package:ecosort/data/mock_lobby_repository.dart';
import 'package:ecosort/data/mock_waste_catalog.dart';
import 'package:ecosort/guide/data/archive_catalog_data.dart';
import 'package:ecosort/guide/data/archive_repository.dart';
import 'package:ecosort/guide/models/archive_models.dart';
import 'package:ecosort/guide/screens/classification_detail_screen.dart';
import 'package:ecosort/guide/screens/classification_library_screen.dart';
import 'package:ecosort/guide/screens/discovery_collection_screen.dart';
import 'package:ecosort/guide/screens/eco_archive_screen.dart';
import 'package:ecosort/guide/screens/learning_journal_screen.dart';
import 'package:ecosort/guide/screens/quick_reference_screen.dart';
import 'package:ecosort/guide/screens/specimen_detail_screen.dart';
import 'package:ecosort/guide/screens/specimen_library_screen.dart';
import 'package:ecosort/maze/maze_result.dart';
import 'package:ecosort/models/level_definition.dart';
import 'package:ecosort/models/maze_material.dart';
import 'package:ecosort/models/sorting_result.dart';
import 'package:ecosort/quiz/quiz_question.dart';
import 'package:ecosort/quiz/quiz_repository.dart';
import 'package:ecosort/quiz/quiz_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_support.dart';

Future<void> _scrollAndTap(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey(key));
  await tester.scrollUntilVisible(
    finder,
    150,
    scrollable: find.descendant(
      of: find.byKey(const ValueKey('eco-archive-list')),
      matching: find.byType(Scrollable),
    ),
  );
  await tester.ensureVisible(finder);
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadGameFonts);

  test(
    'published educational content preserves local specimen evidence',
    () async {
      final repository = LocalEcoArchiveRepository();
      final local = await repository.toggleBookmark('banana');
      const content = PublishedArchiveContent(
        specimens: {
          'banana': {
            'description': 'Published specimen description.',
            'guidance': 'Published compost note.',
            'safety': 'Published safety reminder.',
            'image': 'https://example.test/banana.webp',
            'sources': 'Published educational reference.',
          },
        },
        classifications: {
          'biodegradable': {'examples': 'Fruit peels\n\nYard scraps'},
        },
        articles: {
          'compost': {'title': 'Composting', 'body': 'A reference article.'},
        },
      );
      final updated = local.withPublishedContent(content);
      final banana = updated.byId('banana')!;
      expect(banana.disposalGuidance, 'Published compost note.');
      expect(banana.matchesQuery('compost note'), isTrue);
      expect(banana.description, 'Published specimen description.');
      expect(banana.safetyReminder, 'Published safety reminder.');
      expect(banana.matchesQuery('educational reference'), isTrue);
      expect(banana.education['image'], 'https://example.test/banana.webp');
      expect(
        updated.content.classificationExamples(
          WasteClassification.biodegradable,
          'examples',
        ),
        ['Fruit peels', 'Yard scraps'],
      );
      expect(updated.content.articles['compost']?['title'], 'Composting');
      expect(banana.isBookmarked, isTrue);
      expect(banana.stats, same(local.byId('banana')!.stats));
      expect(updated.byId('bottle'), same(local.byId('bottle')));
    },
  );

  test('Shared catalog integrity: all 40 specimens, assets, classifications, and Maze mappings resolve', () async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final assets = manifest.listAssets().toSet();

    for (final guide in classificationGuides.values) {
      expect(assets.contains(guide.artAsset), isTrue, reason: guide.artAsset);
    }
    expect(assets.contains(archiveHeroAsset), isTrue);
    expect(assets.contains(specimenPedestalAsset), isTrue);

    final repo = LocalEcoArchiveRepository();
    final snapshot = await repo.loadArchive();
    expect(snapshot.totalCount, wasteCatalog.where((i) => i.enabled).length);
    expect(snapshot.totalCount, 40);

    for (final specimen in snapshot.specimens) {
      expect(assets.contains(specimen.item.asset), isTrue, reason: specimen.id);
      final original = wasteCatalog.firstWhere((e) => e.id == specimen.id);
      expect(specimen.category, original.category);
      expect(specimen.mazeMaterial, original.mazeMaterial);
    }

    // Battery is Special Waste and ineligible for Maze
    final battery = snapshot.byId('battery')!;
    expect(battery.category, WasteClassification.special);
    expect(battery.mazeMaterial, isNull);
  });

  test('Gameplay evidence, mastery rules, duplicate prevention, and bookmark/recent persistence', () async {
    final storage = _MemoryStorage();
    final progress = LocalSortingProgress(storage);
    final now = DateTime.utc(2026, 11, 28, 10, 0);

    // 1. Waste Catcher: 3 correct + 1 incorrect for banana, 1 missed for tissue
    final catcher = SortingResult(
      sessionId: 'c-1',
      levelId: 'wc-sorting-basics',
      stageId: 'depot',
      startedAt: now,
      endedAt: now.add(const Duration(seconds: 30)),
      duration: const Duration(seconds: 30),
      score: 300,
      correct: 3,
      incorrect: 1,
      missed: 1,
      lives: 4,
      bestCombo: 2,
      state: SessionState.completed,
      stars: 2,
      xp: 80,
      events: [
        for (var i = 1; i <= 3; i++)
          SortingEvent(
            runtimeId: i,
            itemId: 'banana',
            itemName: 'Banana peel',
            correctBin: WasteClassification.biodegradable,
            selectedBin: WasteClassification.biodegradable,
            outcome: SortOutcome.correct,
            scoreChange: 100,
            explanation: 'Compost',
            elapsed: Duration(seconds: i * 2),
          ),
        const SortingEvent(
          runtimeId: 4,
          itemId: 'banana',
          itemName: 'Banana peel',
          correctBin: WasteClassification.biodegradable,
          selectedBin: WasteClassification.residual,
          outcome: SortOutcome.incorrect,
          scoreChange: -25,
          explanation: 'Compost',
          elapsed: Duration(seconds: 10),
        ),
        const SortingEvent(
          runtimeId: 5,
          itemId: 'tissue',
          itemName: 'Used tissue',
          correctBin: WasteClassification.residual,
          selectedBin: null,
          outcome: SortOutcome.missed,
          scoreChange: -15,
          explanation: 'Residual',
          elapsed: Duration(seconds: 15),
        ),
      ],
    );
    await progress.record(catcher, alreadyCleared: false);
    // Duplicate attempt ID must not double-count
    await progress.record(catcher, alreadyCleared: true);

    // 2. Maze: 1 correct for banana (4 correct, 1 incorrect = 80%, 5 attempts -> Mastered!)
    final bananaDef = wasteCatalog.firstWhere((e) => e.id == 'banana');
    final maze = MazeResult(
      sessionId: 'm-1',
      levelId: 'maze-l1',
      stageId: 'maze-foundations',
      startedAt: now,
      endedAt: now.add(const Duration(seconds: 20)),
      duration: const Duration(seconds: 20),
      score: 100,
      lives: 5,
      bestCombo: 1,
      stars: 3,
      xp: 90,
      state: SessionState.completed,
      deliveries: [
        MazeDelivery(
          item: bananaDef,
          selected: MazeMaterial.organic,
          outcome: MazeOutcome.correct,
          scoreChange: 100,
          elapsed: const Duration(seconds: 5),
        ),
      ],
    );
    await progress.recordMaze(maze, alreadyCleared: false);

    // 3. Quiz: visual-tissue (incorrect) + claim-symbols (truth - must NOT fabricate item stats)
    final visualTissue = defaultQuizRepository.practice(
      'visual-tissue',
      Random(1),
    );
    final claimRound = defaultQuizRepository.practice(
      'claim-symbols',
      Random(1),
    );
    final quiz = QuizResult(
      levelId: 'quiz-l1',
      stageId: 'quiz-foundations',
      sessionId: 'q-1',
      startedAt: now,
      endedAt: now.add(const Duration(seconds: 25)),
      elapsed: const Duration(seconds: 25),
      score: 100,
      energy: 4,
      bestStreak: 1,
      stars: 1,
      xp: 90,
      failure: null,
      outcomes: [
        QuizOutcome(
          round: visualTissue,
          response: const QuizChoice('recyclable'),
          grade: QuizGrade({'choice': false}),
          points: 0,
          energyChange: -1,
          timeSpent: const Duration(seconds: 6),
        ),
        QuizOutcome(
          round: claimRound,
          response: QuizChoice((claimRound.question.task as ChoiceTask).answer),
          grade: QuizGrade({'choice': true}),
          points: 100,
          energyChange: 0,
          timeSpent: const Duration(seconds: 5),
        ),
      ],
    );
    await progress.recordQuiz(quiz, alreadyCleared: false);

    final repo = LocalEcoArchiveRepository(progress: progress);
    var snap = await repo.loadArchive();

    final banana = snap.byId('banana')!;
    expect(banana.stats.encounters, 5);
    expect(banana.stats.correct, 4);
    expect(banana.stats.incorrect, 1);
    expect(banana.stats.accuracy, 80.0);
    expect(banana.discoveryState, DiscoveryState.mastered);

    final tissue = snap.byId('tissue')!;
    expect(
      tissue.stats.encounters,
      2,
    ); // 1 missed in Catcher + 1 incorrect in Quiz
    expect(tissue.stats.missed, 1);
    expect(tissue.stats.incorrect, 1);
    expect(tissue.discoveryState, DiscoveryState.learning);

    // Bookmarks & recent views persist across repository reloads without changing campaign XP/stars
    snap = await repo.toggleBookmark('battery');
    snap = await repo.recordViewed('battery');
    snap = await repo.recordViewed('banana');
    snap = await repo.recordViewed('battery'); // deduplicated, moved to front

    final reloaded = await LocalEcoArchiveRepository(
      progress: LocalSortingProgress(storage),
    ).loadArchive();
    expect(reloaded.byId('battery')!.isBookmarked, isTrue);
    expect(reloaded.recentViewIds, ['battery', 'banana']);

    // Campaign totals remain untouched (60 levels, 180 stars)
    final lobby = await MockLobbyRepository(
      newPlayer: true,
      sortingProgress: LocalSortingProgress(storage),
    ).loadLobby();
    expect(lobby.totalLevels, 60);
    expect(lobby.totalPossibleStars, 180);

    // Remove bookmark
    final removed = await repo.toggleBookmark('battery');
    expect(removed.byId('battery')!.isBookmarked, isFalse);
    expect((jsonDecode(storage.value!)['archiveBookmarks'] as List), isEmpty);
  });

  testWidgets(
    'Guide bottom nav opens Eco Archive, navigates all sections, filters/searches, zooms, and bookmarks',
    (tester) async {
      final storage = _MemoryStorage();
      final repo = MockLobbyRepository(
        sortingProgress: LocalSortingProgress(storage),
      );
      await openLobby(tester, repository: repo);

      await tapKey(tester, 'nav-guide');
      expect(find.byType(EcoArchiveScreen), findsOneWidget);
      expect(find.text('Eco Archive'), findsOneWidget);
      expect(find.text('40'), findsNWidgets(2));

      // Open Classifications -> Biodegradable
      await _scrollAndTap(tester, 'archive-dest-classifications');
      expect(find.byType(ClassificationLibraryScreen), findsOneWidget);
      await tapKey(tester, 'classification-card-biodegradable');
      expect(find.byType(ClassificationDetailScreen), findsOneWidget);
      expect(find.text('OFFICIAL CLASSIFICATION'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('Republic Act No. 9003'),
        200,
        scrollable: find.descendant(
          of: find.byType(ClassificationDetailScreen),
          matching: find.byType(Scrollable),
        ),
      );
      expect(find.textContaining('Republic Act No. 9003'), findsOneWidget);

      // Back to Archive -> Specimen Library -> Search & Filter
      await closePanel(tester);
      await closePanel(tester);
      await _scrollAndTap(tester, 'archive-dest-specimens');
      expect(find.byType(SpecimenLibraryScreen), findsOneWidget);
      expect(find.text('40 specimens'), findsOneWidget);

      // Search case-insensitively + filter
      await tester.enterText(
        find.byKey(const ValueKey('archive-search-input')),
        'BATTERY',
      );
      await advance(tester);
      expect(
        find.byKey(const ValueKey('specimen-card-battery')),
        findsOneWidget,
      );
      await tapKey(tester, 'specimen-card-battery');
      expect(find.byType(SpecimenDetailScreen), findsOneWidget);
      expect(find.text('Not eligible for Maze gameplay'), findsOneWidget);

      // Bookmark & Enlarge Zoom inspection
      await tapKey(tester, 'specimen-bookmark-btn');
      await tapKey(tester, 'specimen-inspect-stage');
      expect(find.byKey(const ValueKey('specimen-zoom-reset')), findsOneWidget);
      await tapKey(tester, 'specimen-zoom-reset');
      await tapKey(tester, 'specimen-zoom-close');

      // Back to Library -> Clear search -> Test empty state
      await closePanel(tester);
      await tapKey(tester, 'archive-search-clear');
      expect(find.text('40 specimens'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('archive-search-input')),
        'zzzz_no_match',
      );
      await advance(tester);
      expect(find.text('No matching specimens'), findsOneWidget);

      // Back to Archive -> Discovery Collection & Learning Journal & Quick Reference
      await closePanel(tester);
      await _scrollAndTap(tester, 'archive-dest-collection');
      expect(find.byType(DiscoveryCollectionScreen), findsOneWidget);
      await closePanel(tester);

      await _scrollAndTap(tester, 'archive-dest-journal');
      expect(find.byType(LearningJournalScreen), findsOneWidget);
      expect(find.text('BOOKMARKED SPECIMENS (1)'), findsOneWidget);
      await closePanel(tester);

      await _scrollAndTap(tester, 'archive-dest-reference');
      expect(find.byType(QuickReferenceScreen), findsOneWidget);
      expect(find.text('FOUR WASTE CATCHER CLASSIFICATIONS'), findsOneWidget);
      expect(find.text('FIVE LIVING MAZE MATERIAL BAYS'), findsOneWidget);

      await closePanel(tester);
      await _scrollAndTap(tester, 'archive-dest-articles');
      expect(find.text('Learning Articles'), findsOneWidget);
      expect(
        find.textContaining('No learning articles are available'),
        findsOneWidget,
      );

      // Pop back to Eco Archive root, then Home
      await closePanel(tester);
      expect(find.byType(EcoArchiveScreen), findsOneWidget);
      await closePanel(tester);
      expect(find.text('Mika Reyes'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Eco Archive renders cleanly on compact 320x568 viewport at 1.25x text scale',
    (tester) async {
      await openLobby(tester, size: const Size(320, 568), scale: 1.25);
      await tapKey(tester, 'nav-guide');
      expect(find.byType(EcoArchiveScreen), findsOneWidget);
      await _scrollAndTap(tester, 'archive-inspect-featured');
      expect(find.byType(SpecimenDetailScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

import 'dart:math' as math;

import 'package:ecosort/data/campaign_configuration.dart';
import 'package:ecosort/data/local_sorting_progress.dart';
import 'package:ecosort/data/mock_lobby_repository.dart';
import 'package:ecosort/data/mock_waste_catalog.dart';
import 'package:ecosort/data/mock_waste_catcher_levels.dart';
import 'package:ecosort/models/level_definition.dart';
import 'package:ecosort/models/lobby_data.dart';
import 'package:ecosort/models/sorting_result.dart';
import 'package:ecosort/models/waste_item.dart';
import 'package:ecosort/waste_catcher/gameplay/sorting_board.dart';
import 'package:ecosort/waste_catcher/gameplay/sorting_session.dart';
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
  test('each group mixes slow, normal, and fast waste at the level speed', () {
    for (final level in [mockWasteCatcherLevels.first, mockWasteCatcherLevels.last]) {
      final settings = level.settings!;
      final session = SortingSession(
        level: level,
        settings: settings,
        pool: defaultWasteItemRepository.resolve(settings.wasteItemIds),
        random: math.Random(7),
        countdownLength: Duration.zero,
      )..prepare();
      addTearDown(session.dispose);
      session.begin();
      final velocities = <double>[];
      while (velocities.length < 8) {
        final item = session.board.items.firstOrNull;
        if (item == null) {
          session.advance(settings.spawn!.interval);
          continue;
        }
        velocities.add(item.velocity);
        session.grab(item.position, .2, .2);
        session.drag(SortingGeometry.opening(item.definition.category).center);
        session.release();
      }
      final base = settings.fallingSpeed!;
      expect(velocities.take(2), [base * .65, base * 1.65]);
      for (var start = 0; start < velocities.length; start += 4) {
        expect(
          velocities.skip(start).take(4),
          unorderedEquals([base * .65, base, base, base * 1.65]),
        );
      }
    }
  });

  test('Catcher levels allow overlapping drops with increasing pressure', () {
    final spawns = mockWasteCatcherLevels.map((level) => level.settings!.spawn!).toList();
    expect(spawns.map((spawn) => spawn.maxActive).toSet(), {3, 4, 5});
    for (var i = 1; i < spawns.length; i++) {
      expect(spawns[i].maxActive, greaterThanOrEqualTo(spawns[i - 1].maxActive));
      expect(spawns[i].interval, lessThan(spawns[i - 1].interval));
    }
    for (final level in mockWasteCatcherLevels) {
      final settings = level.settings!;
      final session = SortingSession(
        level: level,
        settings: settings,
        pool: defaultWasteItemRepository.resolve(settings.wasteItemIds),
        countdownLength: Duration.zero,
      )..prepare();
      addTearDown(session.dispose);
      session.begin();
      final opening = session.board.items.toList();
      expect(opening.map((item) => item.position.dx).toSet(), hasLength(3));
      expect(opening.map((item) => item.spawnedAt).toSet(), {Duration.zero});
      expect(opening.map((item) => item.velocity).toSet(), hasLength(3));
      for (final item in opening) {
        session.grab(item.position, .15, .15);
        session.drag(SortingGeometry.opening(item.definition.category).center);
        session.release();
      }
      session.advance(settings.spawn!.interval * 2);
      expect(session.board.items, isEmpty);
      session.advance(settings.spawn!.interval);
      expect(session.board.items, hasLength(1));
    }
  });

  test('an assigned published upload gets an early turn without duplication', () {
    final level = mockWasteCatcherLevels.first;
    final settings = level.settings!;
    const upload = WasteItemDefinition(
      'published-bottle',
      'Published bottle',
      WasteClassification.recyclable,
      'Plastic bottle',
      assetOverride: 'https://example.com/bottle.webp',
    );
    final bundled = defaultWasteItemRepository.resolve(settings.wasteItemIds);
    for (var seed = 0; seed < 12; seed++) {
      final session = SortingSession(
        level: level,
        settings: settings,
        pool: [...bundled, upload],
        random: math.Random(seed),
        countdownLength: Duration.zero,
        catalogVersion: 8,
      )..prepare();
      session.begin();
      session.advance(settings.spawn!.interval);
      expect(session.board.items.map((item) => item.definition), contains(upload));
      expect(session.board.items.map((item) => item.definition.id).toSet(), hasLength(3));
      session.dispose();
    }
  });

  test('a published pause blocks launches and preserves an in-flight clear', () async {
    final progress = LocalSortingProgress(_MemoryStorage());
    final repo = MockLobbyRepository(
      sortingProgress: progress,
      levelPresentation: {},
    );
    const id = 'wc-waste-challenge';
    Future<ModeProgress> campaign() async =>
        (await repo.loadLobby()).mode(GameMode.catcher);
    final modeBefore = await campaign();
    expect(modeBefore.launchLevel(modeBefore.levels[2]), isNotNull);
    expect(repo.replaceLevelPresentation({
      id: const LevelPresentation(title: 'Field Trial', difficulty: 'Hard', available: false),
    }), isTrue);
    final paused = await campaign();
    expect(paused.levels[2].title, 'Field Trial');
    expect(paused.levels[2].definition!.difficulty, 'Hard');
    expect(paused.accessFor(paused.levels[2]), LevelAccess.disabled);
    expect(await repo.recordSortingResult(SortingResult(
      sessionId: 'in-flight',
      stageId: 'depot',
      levelId: id,
      startedAt: DateTime.utc(2026, 11, 28, 2),
      endedAt: DateTime.utc(2026, 11, 28, 2, 1),
      duration: const Duration(seconds: 60),
      score: 1400,
      correct: 16,
      incorrect: 0,
      missed: 0,
      lives: 5,
      bestCombo: 16,
      state: SessionState.completed,
      stars: 3,
      xp: 100,
      events: const [],
    )), 100);
    final after = await campaign();
    expect(after.levels[2].state, LevelState.cleared);
    expect(after.accessFor(after.levels[2]), LevelAccess.disabled);
    expect(after.stars, modeBefore.stars + 3);
    expect(after.levels[3].state, LevelState.available);
    repo.replaceLevelPresentation({id: const LevelPresentation(available: true)});
    final reopened = await campaign();
    expect(reopened.accessFor(reopened.levels[2]), LevelAccess.cleared);
  });

  test('SortingBoard delta movement, held pause, invalid release, and cancel', () {
    final board = SortingBoard();
    final banana = defaultWasteItemRepository.resolve(['banana']).single;
    final bottle = defaultWasteItemRepository.resolve(['bottle']).single;

    board.spawn(banana, .25, .20, Duration.zero);
    board.spawn(bottle, .75, .20, Duration.zero);
    expect(board.items.length, 2);

    // Both fall downward
    board.advance(const Duration(seconds: 1));
    final first = board.items.first;
    final second = board.items.last;
    expect(first.position.dy, closeTo(.305, .001));
    expect(second.position.dy, closeTo(.305, .001));

    // Holding first freezes only first; second continues falling
    expect(board.grab(first.position, hitRadiusX: .1, hitRadiusY: .1), isTrue);
    expect(board.held, first);
    board.advance(const Duration(seconds: 1));
    expect(first.position.dy, closeTo(.305, .001));
    expect(second.position.dy, closeTo(.505, .001));

    // Dragging upward and releasing outside bins resumes from >= grabY
    board.drag(const Offset(.50, .12));
    expect(board.release(), isNull);
    expect(board.held, isNull);
    expect(first.motion, WasteMotion.falling);
    expect(first.position.dy, closeTo(.305, .001));

    // Cancel restores grab position cleanly
    expect(board.grab(second.position, hitRadiusX: .1, hitRadiusY: .1), isTrue);
    board.drag(const Offset(.40, .85));
    expect(board.hover, WasteClassification.recyclable);
    board.cancel();
    expect(board.held, isNull);
    expect(second.motion, WasteMotion.falling);
    expect(second.position.dy, closeTo(.505, .001));

    // Falling past bottom triggers missed exactly once
    final missed = board.advance(const Duration(seconds: 3));
    expect(missed.length, 1);
    expect(missed.single.outcome, SortOutcome.missed);
    expect(board.items.length, 1);
  });

  test('SortingSession countdown, timer, scoring, combos, lives, pause, and single result', () {
    final level = mockWasteCatcherLevels[1]; // Level 2 has combos and 5 lives
    final pool = defaultWasteItemRepository.resolve(level.settings!.wasteItemIds);
    final session = SortingSession(
      level: level,
      settings: level.settings!,
      pool: pool,
      random: math.Random(7),
      countdownLength: const Duration(seconds: 3),
    );
    addTearDown(session.dispose);

    expect(session.state, SessionState.initializing);
    session.prepare();
    expect(session.state, SessionState.ready);
    session.begin();
    expect(session.state, SessionState.countdown);

    // Countdown does not consume official play time or spawn items
    session.advance(const Duration(seconds: 2));
    expect(session.state, SessionState.countdown);
    expect(session.elapsed, Duration.zero);
    expect(session.board.items, isEmpty);

    // Finishing countdown transitions to playing and releases the opening wave.
    session.advance(const Duration(seconds: 1));
    expect(session.state, SessionState.playing);
    expect(session.board.items.length, 3);

    // Holding an item does not stop the official gameplay timer
    final item1 = session.board.items.first;
    expect(session.grab(item1.position, .15, .15), isTrue);
    session.advance(const Duration(seconds: 1));
    expect(session.elapsed, const Duration(seconds: 1));
    expect(session.timeLeft, const Duration(seconds: 59));

    // Pausing cancels active grip and stops timer progression
    session.pause();
    expect(session.state, SessionState.paused);
    expect(session.board.held, isNull);
    session.advance(const Duration(seconds: 5));
    expect(session.elapsed, const Duration(seconds: 1));
    session.resume();
    expect(session.state, SessionState.playing);

    // Correct sort + combo multiplier check (3 consecutive = 1.2x -> +120)
    for (var i = 0; i < 3; i++) {
      if (session.board.items.isEmpty) {
        session.advance(const Duration(seconds: 3));
      }
      final active = session.board.items.first;
      expect(session.grab(active.position, .2, .2), isTrue);
      session.drag(SortingGeometry.opening(active.definition.category).center);
      session.release();
    }
    expect(session.correct, 3);
    expect(session.combo, 3);
    expect(session.score, 100 + 100 + 120);
    expect(session.accuracy, 100);

    // Incorrect sort resets combo, deducts 25 pts and 1 life
    if (session.board.items.isEmpty) {
      session.advance(level.settings!.spawn!.interval * 3 - session.elapsed);
    }
    final active = session.board.items.first;
    final wrongBin = WasteClassification.values.firstWhere(
      (bin) => bin != active.definition.category,
    );
    expect(session.grab(active.position, .2, .2), isTrue);
    session.drag(SortingGeometry.opening(wrongBin).center);
    session.release();
    expect(session.incorrect, 1);
    expect(session.combo, 0);
    expect(session.score, 295);
    expect(session.remainingLives, 4);
    expect(session.accuracy, closeTo(75.0, .01));

    // Losing remaining 4 lives ends session as failed with immutable result
    for (var i = 0; i < 4; i++) {
      if (session.board.items.isEmpty) {
        session.advance(const Duration(seconds: 3));
      }
      final next = session.board.items.first;
      final wrong = WasteClassification.values.firstWhere(
        (bin) => bin != next.definition.category,
      );
      expect(session.grab(next.position, .2, .2), isTrue);
      session.drag(SortingGeometry.opening(wrong).center);
      session.release();
    }
    expect(session.state, SessionState.failed);
    expect(session.remainingLives, 0);
    expect(session.result, isNotNull);
    expect(session.result?.completed, isFalse);
    expect(session.result?.stars, 0);
    expect(session.result?.xp, 0);
    final finalResult = session.result;

    // Subsequent abandon/advance cannot overwrite generated result
    session.abandon();
    session.advance(const Duration(seconds: 10));
    expect(session.result, same(finalResult));
  });

  test('All 20 campaign levels have valid pools and are deterministically completable', () {
    expect(mockWasteCatcherLevels.length, 20);
    for (var i = 0; i < mockWasteCatcherLevels.length; i++) {
      final level = mockWasteCatcherLevels[i];
      final settings = level.settings!;
      final pool = defaultWasteItemRepository.resolve(settings.wasteItemIds);
      expect(pool, isNotEmpty, reason: 'Level ${i + 1} pool should not be empty');
      expect(level.stage?.order, (i ~/ 5) + 1);

      final session = SortingSession(
        level: level,
        settings: settings,
        pool: pool,
        random: math.Random(100 + i),
        countdownLength: Duration.zero,
      );
      session.prepare();
      session.begin();

      // Simulate valid player sorting every spawned item cleanly until completion
      var steps = 0;
      while (session.state == SessionState.playing && steps < 400) {
        if (session.board.items.isNotEmpty) {
          final item = session.board.items.first;
          session.grab(item.position, .2, .2);
          session.drag(SortingGeometry.opening(item.definition.category).center);
          session.release();
        }
        session.advance(const Duration(milliseconds: 250));
        steps++;
      }

      expect(
        session.state,
        SessionState.completed,
        reason: 'Level ${i + 1} (${level.title}) should be completable cleanly',
      );
      expect(session.result?.stars, greaterThanOrEqualTo(1));
      session.dispose();
    }
  });

  test('LocalSortingProgress persists wins, unlocks stages, and guards duplicate XP/rewards', () async {
    final storage = _MemoryStorage();
    final progress = LocalSortingProgress(storage);
    final repo = MockLobbyRepository(sortingProgress: progress);

    // Demo player starts with L1 & L2 cleared, L3 available, Stages II-IV locked
    var lobby = await repo.loadLobby();
    var catcher = lobby.mode(GameMode.catcher);
    expect(catcher.cleared, 2);
    expect(catcher.levels[2].state, LevelState.available);
    expect(catcher.levels[5].state, LevelState.locked);

    // Failed run on Level 3 does not unlock Level 4 or award XP/stars
    final failedRun = SortingResult(
      sessionId: 'fail-1',
      stageId: 'depot',
      levelId: 'wc-waste-challenge',
      startedAt: DateTime(2026, 11, 28, 1, 0),
      endedAt: DateTime(2026, 11, 28, 1, 1),
      duration: const Duration(seconds: 40),
      score: 300,
      correct: 4,
      incorrect: 5,
      missed: 0,
      lives: 0,
      bestCombo: 2,
      state: SessionState.failed,
      stars: 0,
      xp: 0,
      events: const [],
    );
    expect(await repo.recordSortingResult(failedRun), 0);
    lobby = await repo.loadLobby();
    catcher = lobby.mode(GameMode.catcher);
    expect(catcher.cleared, 2);
    expect(catcher.levels[3].state, LevelState.locked);

    // Complete Level 3, 4, 5 to unlock Stage II (Level 6)
    for (final (id, xp) in [
      ('wc-waste-challenge', 100),
      ('wc-sorting-under-pressure', 110),
      ('wc-eco-sorting-master', 120),
    ]) {
      final win = SortingResult(
        sessionId: 'win-$id',
        stageId: 'depot',
        levelId: id,
        startedAt: DateTime(2026, 11, 28, 2, 0),
        endedAt: DateTime(2026, 11, 28, 2, 1),
        duration: const Duration(seconds: 35),
        score: 1400,
        correct: 16,
        incorrect: 0,
        missed: 0,
        lives: 5,
        bestCombo: 16,
        state: SessionState.completed,
        stars: 3,
        xp: xp,
        events: const [],
      );
      expect(await repo.recordSortingResult(win), xp);
      // Duplicate sessionId is ignored
      expect(await repo.recordSortingResult(win), 0);
    }

    lobby = await repo.loadLobby();
    catcher = lobby.mode(GameMode.catcher);
    expect(catcher.cleared, 5);
    expect(catcher.levels[5].state, LevelState.available); // Stage II Level 6 unlocked!
    expect(lobby.player.totalXp, 1260 + 100 + 110 + 120);

    // Replaying Level 3 with 1 star preserves 3 stars and awards 0 XP
    final replay = SortingResult(
      sessionId: 'replay-wc-waste-challenge',
      stageId: 'depot',
      levelId: 'wc-waste-challenge',
      startedAt: DateTime(2026, 11, 28, 3, 0),
      endedAt: DateTime(2026, 11, 28, 3, 1),
      duration: const Duration(seconds: 50),
      score: 960,
      correct: 10,
      incorrect: 2,
      missed: 0,
      lives: 3,
      bestCombo: 4,
      state: SessionState.completed,
      stars: 1,
      xp: 100,
      events: const [],
    );
    expect(await repo.recordSortingResult(replay), 0);
    lobby = await repo.loadLobby();
    catcher = lobby.mode(GameMode.catcher);
    expect(catcher.cleared, 5);
    expect(catcher.levels[2].stars, 3);
    expect(lobby.player.totalXp, 1260 + 100 + 110 + 120);
  });

  test('Pause freezes timer/items/spawning, resume countdown preserves state, and bin drop targets are non-overlapping', () {
    final level3 = mockWasteCatcherLevels[2];
    final pool = defaultWasteItemRepository.resolve(level3.settings!.wasteItemIds);
    final session = SortingSession(
      level: level3,
      settings: level3.settings!,
      pool: pool,
      random: math.Random(7),
      countdownLength: Duration.zero,
    );
    session.prepare();
    session.begin();
    expect(session.state, SessionState.playing);
    expect(session.board.items.length, 3);

    final first = session.board.items.first;
    final initialPos = first.position;

    // Advance 400ms and grab item
    session.advance(const Duration(milliseconds: 400));
    expect(first.position.dy, greaterThan(initialPos.dy));
    expect(session.grab(first.position, .2, .2), isTrue);
    session.drag(Offset(first.position.dx, .5));
    final heldPos = first.position;

    // Pause during active drag: cancels grip safely, no penalty, no reward
    session.pause();
    expect(session.state, SessionState.paused);
    expect(session.board.held, isNull);
    expect(session.incorrect, 0);
    expect(session.correct, 0);
    expect(session.score, 0);
    expect(session.remainingLives, level3.settings!.startingLives);

    final frozenPos = first.position;
    final frozenElapsed = session.elapsed;
    final frozenCount = session.board.items.length;

    // Advancing while paused does nothing
    session.advance(const Duration(seconds: 10));
    expect(session.elapsed, frozenElapsed);
    expect(first.position, frozenPos);
    expect(session.board.items.length, frozenCount);

    // Resume with 3s countdown: gameplay remains frozen during countdown
    session.resume(countdown: const Duration(seconds: 3));
    expect(session.state, SessionState.countdown);
    expect(session.isResuming, isTrue);

    // Repeated resume calls are ignored and do not reset countdown
    session.advance(const Duration(seconds: 1));
    expect(session.countdown, const Duration(seconds: 2));
    session.resume(countdown: const Duration(seconds: 3));
    expect(session.countdown, const Duration(seconds: 2));
    expect(session.elapsed, frozenElapsed);
    expect(first.position, frozenPos);

    // Finish resume countdown -> resumes active play without extra spawn
    session.advance(const Duration(seconds: 2));
    expect(session.state, SessionState.playing);
    expect(session.isResuming, isFalse);
    expect(session.elapsed, frozenElapsed);
    expect(session.board.items.length, frozenCount);
    expect(heldPos.dy, greaterThan(initialPos.dy));

    // Verify all 4 bin openings are distinct and non-overlapping
    final openings = [for (final c in WasteClassification.values) SortingGeometry.opening(c)];
    for (var i = 0; i < openings.length; i++) {
      expect(SortingGeometry.binAt(openings[i].center), WasteClassification.values[i]);
      for (var j = i + 1; j < openings.length; j++) {
        expect(openings[i].overlaps(openings[j]), isFalse);
      }
    }
  });
}

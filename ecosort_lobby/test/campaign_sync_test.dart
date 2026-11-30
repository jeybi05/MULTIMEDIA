import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:ecosort/data/campaign_sync.dart';
import 'package:ecosort/data/local_sorting_progress.dart';
import 'package:ecosort/data/mock_lobby_repository.dart';
import 'package:ecosort/data/mock_waste_catalog.dart';
import 'package:ecosort/data/mock_waste_catcher_levels.dart';
import 'package:ecosort/maze/maze_layout.dart';
import 'package:ecosort/maze/maze_levels.dart';
import 'package:ecosort/maze/maze_session.dart';
import 'package:ecosort/models/lobby_data.dart';
import 'package:ecosort/models/sorting_result.dart';
import 'package:ecosort/quiz/quiz_levels.dart';
import 'package:ecosort/quiz/quiz_repository.dart';
import 'package:ecosort/quiz/quiz_session.dart';
import 'package:ecosort/waste_catcher/gameplay/sorting_board.dart';
import 'package:ecosort/waste_catcher/gameplay/sorting_session.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('campaign saves all modes offline and recovers a lost acknowledgement', () async {
    final storage = _Storage();
    var progress = LocalSortingProgress(storage, queueCampaignSessions: true);
    var repo = MockLobbyRepository(newPlayer: true, sortingProgress: progress);
    var now = DateTime.now().toUtc().subtract(const Duration(hours: 1));
    final catcher = mockWasteCatcherLevels.first;
    final sorting = SortingSession(
      level: catcher,
      settings: catcher.settings!,
      pool: defaultWasteItemRepository.resolve(catcher.settings!.wasteItemIds),
      random: Random(3),
      countdownLength: Duration.zero,
      now: () => now,
    )..prepare();
    addTearDown(sorting.dispose);
    sorting.begin();
    while (sorting.state == SessionState.playing) {
      if (sorting.board.items.isEmpty) {
        const step = Duration(seconds: 3);
        now = now.add(step);
        sorting.advance(step);
      }
      final item = sorting.board.items.first;
      expect(sorting.grab(item.position, .2, .2), isTrue);
      sorting.drag(SortingGeometry.opening(item.definition.category).center);
      sorting.release();
    }
    expect(await repo.recordSortingResult(sorting.result!), 80);
    expect(await repo.recordSortingResult(sorting.result!), 0);

    final mazeLevel = mazeLevels.first;
    final maze = MazeSession(
      level: mazeLevel,
      layout: generateMaze(mazeLevel),
      items: mazeLevel.items(defaultWasteItemRepository),
      countdownLength: Duration.zero,
      feedbackLength: Duration.zero,
      now: () => now,
    )..start();
    addTearDown(maze.dispose);
    while (maze.state == SessionState.playing) {
      const step = Duration(seconds: 3);
      now = now.add(step);
      maze.advance(step);
      final route = maze.layout.routeTo(maze.item!.mazeMaterial!);
      expect(maze.grab(1, maze.position), isTrue);
      for (final cell in route.skip(1)) {
        maze.move(1, cellCenter(cell));
      }
      maze.release(1);
    }
    expect(await repo.recordMazeResult(maze.result!), 90);

    final quizLevel = quizLevels.first;
    final quiz = QuizSession(
      level: quizLevel,
      rounds: defaultQuizRepository.select(quizLevel, Random(3)),
      random: Random(3),
      now: () => now,
    );
    addTearDown(quiz.dispose);
    while (quiz.phase == QuizPhase.answering) {
      const step = Duration(seconds: 1);
      now = now.add(step);
      quiz.advance(step);
      final question = quiz.round.question;
      expect(quiz.submit(question.id, question.task.answerKey), isTrue);
      quiz.next();
    }
    expect(await repo.recordQuizResult(quiz.result!), 90);

    // Reopening the store simulates a process restart before the first upload.
    progress = LocalSortingProgress(storage, queueCampaignSessions: true);
    final pending = (await progress.campaignSyncState()).pending;
    expect(pending, hasLength(3));
    expect(pending.map((record) => record.id).toSet(), hasLength(3));
    if (Platform.environment['ECOSORT_CAMPAIGN_TEST_FIXTURE']
        case final path?) {
      await File(path).writeAsString(
        jsonEncode([
          for (final receipt in pending)
            {...receipt.toJson(), 'at': receipt.at.toUtc().toIso8601String()},
        ]),
      );
    }

    final gateway = _Gateway();
    Future<bool> sync() => syncCampaignRecords(
      gateway,
      progress,
      'player-a',
      isActive: () => true,
    );
    await sync();
    expect((await progress.campaignSyncState()).pending, hasLength(3));
    gateway.online = true;
    await sync();
    expect(gateway.records['player-a'], hasLength(1));
    expect((await progress.campaignSyncState()).pending, hasLength(3));
    await sync();
    expect(gateway.records['player-a'], hasLength(3));
    expect((await progress.campaignSyncState()).pending, isEmpty);
    expect(await progress.read(), hasLength(3));

    final secondDevice = LocalSortingProgress(_Storage());
    await syncCampaignRecords(
      gateway,
      secondDevice,
      'player-a',
      isActive: () => true,
    );
    repo = MockLobbyRepository(newPlayer: true, sortingProgress: secondDevice);
    final lobby = await repo.loadLobby();
    expect(lobby.player.totalXp, 260);
    for (final mode in [GameMode.catcher, GameMode.maze, GameMode.quiz]) {
      expect(lobby.mode(mode).levels.first.state, LevelState.cleared);
      expect(lobby.mode(mode).levels[1].state, LevelState.available);
    }
    final otherPlayer = LocalSortingProgress(_Storage());
    await syncCampaignRecords(
      gateway,
      otherPlayer,
      'player-b',
      isActive: () => true,
    );
    expect(await otherPlayer.read(), isEmpty);
  });
}

class _Storage implements SortingProgressStorage {
  String? _value;

  @override
  Future<String?> read() async => _value;

  @override
  Future<void> write(String value) async => _value = value;
}

class _Gateway implements CampaignGateway {
  bool online = false;
  bool loseFirstAcknowledgement = true;
  final records = <String, List<SortingReceipt>>{};

  @override
  Future<CampaignPage> read(String playerId, int after) async {
    if (!online) throw TimeoutException('offline');
    final receipts = records[playerId] ?? const [];
    return (cursor: receipts.length, receipts: receipts.skip(after).toList());
  }

  @override
  Future<SortingReceipt> submit(String playerId, SortingReceipt receipt) async {
    final receipts = records.putIfAbsent(playerId, () => []);
    receipts.add(receipt);
    if (loseFirstAcknowledgement) {
      loseFirstAcknowledgement = false;
      throw TimeoutException('response lost after commit');
    }
    return receipt;
  }
}

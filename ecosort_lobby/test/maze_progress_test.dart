import 'dart:convert';

import 'package:ecosort/data/local_sorting_progress.dart';
import 'package:ecosort/data/mock_lobby_repository.dart';
import 'package:ecosort/maze/maze_levels.dart';
import 'package:ecosort/maze/maze_result.dart';
import 'package:ecosort/models/lobby_data.dart';
import 'package:ecosort/models/sorting_result.dart';
import 'package:flutter_test/flutter_test.dart';

class _Storage implements SortingProgressStorage {
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String value) async => this.value = value;
}

MazeResult _result(
  int index, {
  required String id,
  bool success = true,
  int score = 900,
  int stars = 3,
}) {
  final level = mazeLevels[index];
  final start = DateTime.utc(2026, 11, 28, 12);
  return MazeResult(
    sessionId: id,
    stageId: level.definition.stage!.id,
    levelId: level.definition.id,
    startedAt: start,
    endedAt: start.add(const Duration(seconds: 1)),
    duration: const Duration(seconds: 1),
    score: score,
    lives: success ? 3 : 0,
    bestCombo: 0,
    stars: success ? stars : 0,
    xp: success ? level.rewardXp : 0,
    state: success ? SessionState.completed : SessionState.failed,
    deliveries: const [],
  );
}

void main() {
  test('existing local records, demo Maze stars, XP, and personal best survive progression upgrade', () async {
    final storage = _Storage()
      ..value = jsonEncode({
        'version': 1,
        'sessions': [
          SortingReceipt(
            'catcher-saved',
            'wc-waste-challenge',
            1200,
            2,
            true,
            DateTime.utc(2026, 11, 18),
            105,
          ).toJson(),
        ],
      });
    final repo = MockLobbyRepository(
      sortingProgress: LocalSortingProgress(storage),
    );
    final before = await repo.loadLobby();
    expect(before.totalLevels, 60);
    expect(before.totalPossibleStars, 180);
    expect(before.player.totalXp, 1365);
    expect(before.mode(GameMode.maze).levels.first.stars, 2);
    expect(before.mode(GameMode.maze).personalBestScore, 680);
    expect(before.mode(GameMode.maze).nextLevel?.number, 2);
    expect(
      await repo.recordMazeResult(
        _result(0, id: 'maze-replay', score: 690, stars: 1),
      ),
      0,
    );
    await repo.completeMazeTutorial();
    final reloaded = await MockLobbyRepository(
      sortingProgress: LocalSortingProgress(storage),
    ).loadLobby();
    expect(reloaded.player.totalXp, before.player.totalXp);
    expect(reloaded.mode(GameMode.maze).levels.first.stars, 2);
    expect(reloaded.mode(GameMode.maze).personalBestScore, 690);
    expect(reloaded.mode(GameMode.catcher).levels[2].stars, 2);
    expect(jsonDecode(storage.value!)['mazeTutorialCompleted'], isTrue);
  });

  test('all 20 sequential unlocks work across stages, with no duplicate XP or phantom Level 21', () async {
    final storage = _Storage();
    final progress = LocalSortingProgress(storage);
    final repo = MockLobbyRepository(
      newPlayer: true,
      sortingProgress: progress,
    );
    var state = (await repo.loadLobby()).mode(GameMode.maze);
    expect(state.nextLevel?.number, 1);
    expect(state.launchLevel(state.levels[1]), isNull);
    expect(await repo.recordMazeResult(_result(1, id: 'locked')), 0);
    expect(
      await repo.recordMazeResult(_result(0, id: 'fail', success: false)),
      0,
    );
    expect((await repo.loadLobby()).mode(GameMode.maze).nextLevel?.number, 1);
    var accumulatedXp = 0;
    for (var index = 0; index < mazeLevels.length; index++) {
      final result = _result(index, id: 'win-$index');
      final granted = await Future.wait([
        repo.recordMazeResult(result),
        repo.recordMazeResult(result),
      ]);
      expect(granted.reduce((a, b) => a + b), result.xp);
      accumulatedXp += result.xp;
      final snapshot = await repo.loadLobby();
      state = snapshot.mode(GameMode.maze);
      expect(state.cleared, index + 1);
      expect(
        state.nextLevel?.number,
        index == mazeLevels.length - 1 ? null : index + 2,
      );
      expect(snapshot.player.totalXp, accumulatedXp);
      expect(snapshot.mode(GameMode.catcher).nextLevel?.number, 1);
    }
    expect(state.isComplete, isTrue);
    expect(state.stars, state.maxStars);
    expect((await progress.read()).length, 21);
    expect((await progress.read()).last.result['gameModeId'], 'maze');
  });
}

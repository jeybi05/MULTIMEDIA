import 'package:ecosort/data/mock_waste_catalog.dart';
import 'package:ecosort/maze/maze_layout.dart';
import 'package:ecosort/maze/maze_levels.dart';
import 'package:ecosort/maze/maze_result.dart';
import 'package:ecosort/maze/maze_session.dart';
import 'package:ecosort/models/maze_material.dart';
import 'package:ecosort/models/sorting_result.dart';
import 'package:flutter_test/flutter_test.dart';

MazeSession run(MazeLevel level, {Duration countdown = Duration.zero}) =>
    MazeSession(
      level: level,
      layout: generateMaze(level),
      items: level.items(defaultWasteItemRepository),
      countdownLength: countdown,
      feedbackLength: Duration.zero,
    );

void deliver(MazeSession game, MazeMaterial material) {
  final path = game.layout.routeTo(material);
  expect(game.grab(1, game.position), isTrue);
  for (final cell in path.skip(1)) {
    game.move(1, cellCenter(cell));
  }
  game.release(1);
}

void main() {
  test(
    'all 20 seeded layouts are distinct, valid, and mechanically completable',
    () {
      expect(mazeLevels, hasLength(20));
      final signatures = <String>{};
      final deliveredMaterials = <MazeMaterial>{};
      for (final level in mazeLevels) {
        final game = run(level)..start();
        final layout = game.layout;
        final regenerated = generateMaze(level);
        expect(regenerated.paths, layout.paths);
        expect(regenerated.destinations, layout.destinations);
        expect(
          signatures.add(
            '${layout.columns}:${layout.rows}:${layout.paths.join(',')}',
          ),
          isTrue,
        );
        expect(layout.paths.contains(layout.start), isTrue);
        var elapsedBudget = .0;
        for (final material in level.materials) {
          final route = layout.routeTo(material);
          expect(route.last, layout.destinations[material]);
          for (var step = 1; step < route.length; step++) {
            expect(
              layout.canSweep(
                cellCenter(route[step - 1]),
                cellCenter(route[step]),
              ),
              isTrue,
            );
          }
        }
        while (game.state == SessionState.playing) {
          final material = game.item!.mazeMaterial!;
          deliveredMaterials.add(material);
          final moves = layout.routeTo(material).length - 1;
          elapsedBudget += moves / 3 + 2;
          expect(
            elapsedBudget,
            lessThan(level.seconds.toDouble()),
            reason: level.definition.id,
          );
          game.advance(
            Duration(milliseconds: (moves / 3 * 1000 + 2000).round()),
          );
          deliver(game, material);
        }
        expect(game.result?.completed, isTrue, reason: level.definition.id);
        expect(game.result?.stars, 3, reason: level.definition.id);
        expect(game.result?.deliveries, hasLength(level.requiredCorrect));
        expect(game.result?.accuracy, 100);
        expect(() => game.result!.deliveries.clear(), throwsUnsupportedError);
        game.dispose();
      }
      expect(deliveredMaterials, MazeMaterial.values.toSet());
      expect(
        defaultWasteItemRepository
            .resolve(['battery', 'mask', 'phone'])
            .every((item) => item.mazeMaterial == null),
        isTrue,
      );
    },
  );

  test('invalid dimensions, open walls and blocked or overlapping destinations are rejected', () {
    expect(
      () => MazeLayout(
        columns: 5,
        rows: 5,
        paths: {(0, 1), (1, 1)},
        start: (1, 1),
        destinations: {MazeMaterial.paper: (0, 1)},
      ),
      throwsFormatException,
    );
    expect(
      () => MazeLayout(
        columns: 5,
        rows: 5,
        paths: {(1, 1), (3, 3)},
        start: (1, 1),
        destinations: {MazeMaterial.paper: (3, 3)},
      ),
      throwsFormatException,
    );
    expect(
      () => MazeLayout(
        columns: 5,
        rows: 5,
        paths: {(1, 1), (2, 1)},
        start: (1, 1),
        destinations: {MazeMaterial.paper: (2, 1), MazeMaterial.glass: (2, 1)},
      ),
      throwsFormatException,
    );
  });

  test('fast input cannot tunnel, release preserves position, and extra pointers are ignored', () {
    final level = mazeLevels.first;
    final layout = MazeLayout(
      columns: 7,
      rows: 5,
      paths: {
        (1, 1),
        (2, 1),
        (3, 1),
        (4, 1),
        (5, 1),
        (1, 2),
        (5, 2),
        (1, 3),
        (5, 3),
      },
      start: (1, 2),
      destinations: {MazeMaterial.paper: (5, 3), MazeMaterial.organic: (1, 3)},
    );
    final game = MazeSession(
      level: level,
      layout: layout,
      items: level.items(defaultWasteItemRepository),
      countdownLength: Duration.zero,
    )..start();
    expect(game.grab(9, cellCenter((5, 3))), isFalse);
    expect(game.grab(1, game.position), isTrue);
    expect(game.grab(2, game.position), isFalse);
    final initial = game.position;
    game.move(2, cellCenter((1, 3)));
    expect(game.position, initial);
    game.move(1, cellCenter((5, 2)));
    expect(game.position.dx, lessThan(2));
    expect(game.wallContacts, 1);
    final blocked = game.position;
    game.release(1);
    expect(game.position, blocked);
    expect(game.latest, isNull);
    expect(game.grab(3, game.position), isTrue);
    game.move(3, cellCenter((1, 1)));
    expect(game.position.dy, closeTo(1.5, .005));
    game.move(3, cellCenter((1, -5)));
    expect(game.position.dy, greaterThanOrEqualTo(1));
    game.dispose();
  });

  test(
    'countdown, pause, penalty and timeout preserve authoritative history',
    () {
      final game = run(mazeLevels.first, countdown: const Duration(seconds: 3))
        ..start();
      expect(game.grab(1, game.position), isFalse);
      game.advance(const Duration(seconds: 2));
      expect(game.elapsed, Duration.zero);
      game.pause();
      game.advance(const Duration(seconds: 20));
      expect(game.countdown, const Duration(seconds: 1));
      game.resume();
      game.advance(const Duration(seconds: 1));
      final correct = game.item!.mazeMaterial!;
      deliver(game, correct);
      final wrong = game.level.materials.firstWhere(
        (item) => item != game.item!.mazeMaterial,
      );
      deliver(game, wrong);
      expect(game.latest?.selected, wrong);
      expect(game.latest?.outcome, MazeOutcome.incorrect);
      expect(game.lives, game.level.lives - 1);
      expect(game.score, 75);
      expect(game.combo, 0);
      expect(game.accuracy, 50);
      game.advance(game.timeLeft);
      final result = game.result!;
      expect(result.failureReason, FailureReason.timeExpired);
      expect(result.deliveries.last.outcome, MazeOutcome.unfinished);
      expect(result.deliveries.last.selected, isNull);
      expect(result.accuracy, 50);
      expect(game.grab(1, game.position), isFalse);
      game.resume();
      game.advance(const Duration(seconds: 5));
      expect(game.result, same(result));
      game.dispose();
    },
  );

  test('lives exhaustion finalizes once and never awards rewards', () {
    final game = run(mazeLevels.last)..start();
    while (game.state == SessionState.playing) {
      deliver(
        game,
        game.level.materials.firstWhere(
          (kind) => kind != game.item!.mazeMaterial,
        ),
      );
    }
    expect(game.result?.failureReason, FailureReason.noLivesRemaining);
    expect(game.result?.incorrect, 3);
    expect(game.result?.unfinished, 0);
    expect(game.result?.xp, 0);
    expect(game.result?.stars, 0);
    game.dispose();
  });
}

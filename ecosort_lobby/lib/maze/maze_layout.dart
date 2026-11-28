import 'dart:collection';
import 'dart:math' as math;
import 'dart:ui';

import '../models/maze_material.dart';
import 'maze_levels.dart';

typedef MazeCell = (int column, int row);

const _directions = [(1, 0), (-1, 0), (0, 1), (0, -1)];
Offset cellCenter(MazeCell cell) => Offset(cell.$1 + .5, cell.$2 + .5);

class MazeLayout {
  MazeLayout({
    required this.columns,
    required this.rows,
    required Set<MazeCell> paths,
    required this.start,
    required Map<MazeMaterial, MazeCell> destinations,
  }) : paths = Set.unmodifiable(paths),
       destinations = Map.unmodifiable(destinations) {
    if (columns < 3 ||
        rows < 3 ||
        this.paths.any(
          (cell) =>
              cell.$1 <= 0 ||
              cell.$2 <= 0 ||
              cell.$1 >= columns - 1 ||
              cell.$2 >= rows - 1,
        )) {
      throw const FormatException(
        'Maze paths must stay inside a closed outer wall.',
      );
    }
    if (!this.paths.contains(start) ||
        this.destinations.isEmpty ||
        this.destinations.values.toSet().length != this.destinations.length ||
        this.destinations.values.any(
          (cell) => cell == start || !this.paths.contains(cell),
        )) {
      throw const FormatException(
        'Maze needs a walkable start and distinct destinations.',
      );
    }
    for (final entry in this.destinations.entries) {
      if (routeTo(entry.key).isEmpty) {
        throw FormatException(
          'Maze destination ${entry.key.label} is unreachable from the start.',
        );
      }
    }
  }

  final int columns, rows;
  final Set<MazeCell> paths;
  final MazeCell start;
  final Map<MazeMaterial, MazeCell> destinations;
  static const itemRadius = .17;
  static const destinationRadius = .36;

  List<MazeCell> routeTo(MazeMaterial material) {
    final goal = destinations[material];
    if (goal == null) return const [];
    final forbidden = destinations.values.toSet()..remove(goal);
    final prior = <MazeCell, MazeCell?>{start: null};
    final queue = Queue<MazeCell>()..add(start);
    while (queue.isNotEmpty) {
      final at = queue.removeFirst();
      if (at == goal) {
        final reversed = <MazeCell>[];
        for (MazeCell? cell = at; cell != null; cell = prior[cell]) {
          reversed.add(cell);
        }
        return reversed.reversed.toList();
      }
      for (final direction in _directions) {
        final next = (at.$1 + direction.$1, at.$2 + direction.$2);
        if (paths.contains(next) &&
            !forbidden.contains(next) &&
            !prior.containsKey(next)) {
          prior[next] = at;
          queue.add(next);
        }
      }
    }
    return const [];
  }

  MazeMaterial? destinationAt(Offset position) {
    for (final entry in destinations.entries) {
      if ((cellCenter(entry.value) - position).distanceSquared <=
          destinationRadius * destinationRadius) {
        return entry.key;
      }
    }
    return null;
  }

  bool canSweep(Offset from, Offset to) {
    if (!from.isFinite ||
        !to.isFinite ||
        to.dx < itemRadius ||
        to.dy < itemRadius ||
        to.dx > columns - itemRadius ||
        to.dy > rows - itemRadius) {
      return false;
    }
    final lowX = math.max(0, (math.min(from.dx, to.dx) - itemRadius).floor());
    final highX = math.min(
      columns - 1,
      (math.max(from.dx, to.dx) + itemRadius).floor(),
    );
    final lowY = math.max(0, (math.min(from.dy, to.dy) - itemRadius).floor());
    final highY = math.min(
      rows - 1,
      (math.max(from.dy, to.dy) + itemRadius).floor(),
    );
    for (var y = lowY; y <= highY; y++) {
      for (var x = lowX; x <= highX; x++) {
        if (!paths.contains((x, y)) && _intersectsWall(from, to, x, y)) {
          return false;
        }
      }
    }
    return true;
  }

  // Segment clipping against an inflated wall. This conservatively contains
  // the item's circular footprint, including at a corner shared by two walls.
  bool _intersectsWall(Offset from, Offset to, int x, int y) {
    var enter = 0.0;
    var leave = 1.0;
    final delta = to - from;
    for (final (origin, motion, low, high) in [
      (from.dx, delta.dx, x - itemRadius, x + 1 + itemRadius),
      (from.dy, delta.dy, y - itemRadius, y + 1 + itemRadius),
    ]) {
      if (motion == 0) {
        if (origin <= low || origin >= high) return false;
      } else {
        final t1 = (low - origin) / motion;
        final t2 = (high - origin) / motion;
        enter = math.max(enter, math.min(t1, t2));
        leave = math.min(leave, math.max(t1, t2));
        if (enter >= leave) return false;
      }
    }
    return enter < leave;
  }
}

MazeLayout generateMaze(MazeLevel level) {
  final columns = level.columns;
  final rows = level.rows;
  if (columns < 5 ||
      rows < 5 ||
      columns.isEven ||
      rows.isEven ||
      level.materials.isEmpty ||
      level.materials.toSet().length != level.materials.length) {
    throw const FormatException(
      'Maze generation needs odd dimensions and unique materials.',
    );
  }
  final random = math.Random(level.seed);
  final start = ((columns ~/ 2) | 1, (rows ~/ 2) | 1);
  for (var attempt = 0; attempt < 200; attempt++) {
    final paths = <MazeCell>{start};
    final active = <MazeCell>[start];
    while (active.isNotEmpty) {
      final index = random.nextInt(3) == 0
          ? active.length - 1
          : random.nextInt(active.length);
      final (x, y) = active[index];
      final options = [
        for (final (dx, dy) in _directions)
          if (x + 2 * dx > 0 &&
              x + 2 * dx < columns - 1 &&
              y + 2 * dy > 0 &&
              y + 2 * dy < rows - 1 &&
              !paths.contains((x + 2 * dx, y + 2 * dy)))
            (dx, dy),
      ];
      if (options.isEmpty) {
        active.removeAt(index);
      } else {
        final (dx, dy) = options[random.nextInt(options.length)];
        paths.add((x + dx, y + dy));
        final next = (x + 2 * dx, y + 2 * dy);
        paths.add(next);
        active.add(next);
      }
    }
    final exits =
        paths
            .where(
              (cell) =>
                  cell != start &&
                  _directions
                          .where(
                            (step) => paths.contains((
                              cell.$1 + step.$1,
                              cell.$2 + step.$2,
                            )),
                          )
                          .length ==
                      1,
            )
            .toList()
          ..shuffle(random);
    if (exits.length < level.materials.length) continue;
    final reserved = exits.take(level.materials.length).toSet();
    final shortcuts = <MazeCell>[];
    for (var y = 1; y < rows - 1; y++) {
      for (var x = 1; x < columns - 1; x++) {
        if (x.isEven == y.isEven || paths.contains((x, y))) continue;
        final neighbors = _directions.map((step) => (x + step.$1, y + step.$2));
        if (neighbors.any(reserved.contains)) continue;
        if (neighbors.where(paths.contains).length == 2) shortcuts.add((x, y));
      }
    }
    shortcuts.shuffle(random);
    paths.addAll(shortcuts.take(level.extraPassages));
    return MazeLayout(
      columns: columns,
      rows: rows,
      paths: paths,
      start: start,
      destinations: {
        for (final (index, material) in level.materials.indexed)
          material: exits[index],
      },
    );
  }
  throw const FormatException(
    'The maze seed could not produce enough delivery bays.',
  );
}

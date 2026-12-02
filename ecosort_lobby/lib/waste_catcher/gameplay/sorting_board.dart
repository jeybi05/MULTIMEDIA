import 'dart:math' as math;
import 'dart:ui';

import 'package:ecosort_cosmetics/ecosort_cosmetics.dart';

import '../../models/level_definition.dart';
import '../../models/sorting_result.dart';
import '../../models/waste_item.dart';

enum WasteMotion { falling, held, dragging, correct, incorrect, missed }

/// Fixed normalized openings, shared by hit detection and rendering.
abstract final class SortingGeometry {
  static const spawnY = .105;
  static const bottom = .97;

  static Rect opening(WasteClassification bin) => Rect.fromLTWH(
    CatcherBinPlacement.openingLeft(bin.index),
    CatcherBinPlacement.openingTop,
    CatcherBinPlacement.openingWidth,
    CatcherBinPlacement.openingHeight,
  );

  static WasteClassification? binAt(Offset point) {
    for (final bin in WasteClassification.values) {
      if (opening(bin).contains(point)) return bin;
    }
    return null;
  }
}

final class FallingWaste {
  FallingWaste({
    required this.runtimeId,
    required this.definition,
    required this.position,
    required this.velocity,
    required this.spawnedAt,
    this.spin = .6,
  });

  final int runtimeId;
  final WasteItemDefinition definition;
  final double velocity;
  final Duration spawnedAt;
  final double spin;
  final double spriteWidth = .145;
  Offset position;
  double rotation = 0;
  WasteMotion motion = WasteMotion.falling;
  bool get held => motion == WasteMotion.held || motion == WasteMotion.dragging;
}

final class WasteResolution {
  const WasteResolution(this.item, this.outcome, this.bin);
  final FallingWaste item;
  final SortOutcome outcome;
  final WasteClassification? bin;
}

/// Shared direct-manipulation and collision rules for training and real runs.
final class SortingBoard {
  final _items = <FallingWaste>[];
  Iterable<FallingWaste> get items => _items;
  FallingWaste? _held;
  FallingWaste? get held => _held;
  Offset? _grabPosition;
  Offset _fingerOffset = Offset.zero;
  int _nextItem = 0;

  WasteClassification? get hover =>
      _held == null ? null : SortingGeometry.binAt(_held!.position);

  void spawn(
    WasteItemDefinition item,
    double lane,
    double speed,
    Duration now, {
    double spin = .6,
  }) {
    _items.add(
      FallingWaste(
        runtimeId: ++_nextItem,
        definition: item,
        position: Offset(lane, SortingGeometry.spawnY),
        velocity: speed,
        spawnedAt: now,
        spin: spin,
      ),
    );
  }

  List<WasteResolution> advance(Duration delta) {
    final seconds = delta.inMicroseconds / Duration.microsecondsPerSecond;
    final missed = <WasteResolution>[];
    for (var index = _items.length - 1; index >= 0; index--) {
      final item = _items[index];
      if (item.held) continue;
      item.position += Offset(0, item.velocity * seconds);
      item.rotation = math.sin(item.position.dy * 4 * item.spin) * .20;
      if (item.position.dy >= SortingGeometry.bottom) {
        _items.removeAt(index);
        item.motion = WasteMotion.missed;
        missed.add(WasteResolution(item, SortOutcome.missed, null));
      }
    }
    return missed.reversed.toList(growable: false);
  }

  bool grab(
    Offset point, {
    required double hitRadiusX,
    required double hitRadiusY,
  }) {
    if (_held != null) return false;
    FallingWaste? nearest;
    var distance = double.infinity;
    for (final item in _items) {
      final offset = item.position - point;
      final dx = offset.dx / hitRadiusX;
      final dy = offset.dy / hitRadiusY;
      final candidate = dx * dx + dy * dy;
      if (candidate <= 1 && candidate < distance) {
        nearest = item;
        distance = candidate;
      }
    }
    if (nearest == null) return false;
    _held = nearest;
    _grabPosition = nearest.position;
    _fingerOffset = nearest.position - point;
    nearest.motion = WasteMotion.held;
    return true;
  }

  void drag(Offset point) {
    final item = _held;
    if (item == null) return;
    final destination = point + _fingerOffset;
    item.position = Offset(
      destination.dx.clamp(.06, .94),
      destination.dy.clamp(.04, 1),
    );
    if ((item.position - _grabPosition!).distance >= .012) {
      item.motion = WasteMotion.dragging;
    }
  }

  WasteResolution? release() {
    final item = _held;
    if (item == null) return null;
    final previous = _grabPosition!;
    _clearGrip();
    final bin = item.motion == WasteMotion.dragging
        ? SortingGeometry.binAt(item.position)
        : null;
    final outcome = bin != null
        ? (bin == item.definition.category
              ? SortOutcome.correct
              : SortOutcome.incorrect)
        : (item.position.dy >= SortingGeometry.bottom
              ? SortOutcome.missed
              : null);
    if (outcome == null) {
      item.position = Offset(
        item.position.dx,
        math.max(previous.dy, item.position.dy),
      );
      item.motion = WasteMotion.falling;
      return null;
    }
    _items.remove(item);
    item.motion = switch (outcome) {
      SortOutcome.correct => WasteMotion.correct,
      SortOutcome.incorrect => WasteMotion.incorrect,
      SortOutcome.missed => WasteMotion.missed,
    };
    return WasteResolution(item, outcome, bin);
  }

  void cancel() {
    if (_held case final item?) {
      item.position = _grabPosition!;
      item.motion = WasteMotion.falling;
      _clearGrip();
    }
  }

  void _clearGrip() {
    _held = null;
    _grabPosition = null;
    _fingerOffset = Offset.zero;
  }

  void clear() {
    _clearGrip();
    _items.clear();
  }
}

import 'dart:math' as math;

import 'package:ecosort_cosmetics/ecosort_cosmetics.dart';
import 'package:flutter/material.dart';

import '../../economy/cosmetic_catalog.dart';
import '../../ui/waste_artwork.dart';

import '../../models/level_definition.dart';
import '../../models/sorting_result.dart';
import '../../settings/models/waste_classification_ext.dart';
import '../../settings/services/settings_controller.dart';
import '../../theme/game_theme.dart';
import '../../ui/waste_bin_badge.dart';
import 'sorting_board.dart';

const arenaArt = 'assets/art/arena/shaft.webp';
const fixedBinArt = binArtworkAssets;

String bundledBinArtwork(String? skin, WasteClassification category) =>
    skin == 'bins-classic' || itemsById[skin]?.slot != EquipmentSlot.catcherBinSkin
    ? fixedBinArt[category.index]
    : 'assets/art/gear/$skin-${binSlots[category.index].name}.png';

class SortingArena extends StatefulWidget {
  const SortingArena({
    required this.board,
    required this.repaint,
    required this.onGrab,
    required this.onDrag,
    required this.onRelease,
    required this.onCancel,
    this.enabled = true,
    this.training = false,
    this.guide = false,
    this.reducedMotion = false,
    this.latest,
    this.elapsed,
    this.background,
    this.binSkin,
    this.binArtwork = const {},
    super.key,
  });

  final SortingBoard board;
  final Listenable repaint;
  final bool Function(Offset, double, double) onGrab;
  final ValueChanged<Offset> onDrag;
  final VoidCallback onRelease;
  final VoidCallback onCancel;
  final bool enabled;
  final bool training;
  final bool guide;
  final bool reducedMotion;
  final SortingEvent? Function()? latest;
  final Duration Function()? elapsed;
  final String? background, binSkin;
  final Map<String, String> binArtwork;

  @override
  State<SortingArena> createState() => _SortingArenaState();
}

class _SortingArenaState extends State<SortingArena> {
  int? _pointer;
  late SortingBoard _board = widget.board;

  @override
  void didUpdateWidget(covariant SortingArena oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.board != _board || !widget.enabled) _pointer = null;
    _board = widget.board;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final size = Size(constraints.maxWidth, constraints.maxHeight);
      if (size.isEmpty) return const SizedBox.shrink();
      final hitSize = math.max(26.0, size.width * .082);
      Offset normalized(Offset point) =>
          Offset(point.dx / size.width, point.dy / size.height);
      return ClipRRect(
        borderRadius: BorderRadius.circular(CatcherBinPlacement.arenaRadius),
        child: Listener(
          key: const ValueKey('sorting-arena'),
          behavior: HitTestBehavior.opaque,
          onPointerDown: (event) {
            if (_pointer == null &&
                widget.enabled &&
                widget.onGrab(
                  normalized(event.localPosition),
                  hitSize / size.width,
                  hitSize / size.height,
                )) {
              _pointer = event.pointer;
            }
          },
          onPointerMove: (event) {
            if (_pointer == event.pointer) {
              widget.onDrag(normalized(event.localPosition));
            }
          },
          onPointerUp: (event) {
            if (_pointer != event.pointer) return;
            _pointer = null;
            widget.onRelease();
          },
          onPointerCancel: (event) {
            if (_pointer != event.pointer) return;
            _pointer = null;
            widget.onCancel();
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              RepaintBoundary(
                child: _ArenaScenery(
                  training: widget.training,
                  art: widget.background,
                ),
              ),
              ListenableBuilder(
                listenable: widget.repaint,
                builder: (context, _) {
                  final hovered = widget.board.hover;
                  final last = widget.latest?.call();
                  final age = last == null
                      ? 2.0
                      : ((widget.elapsed?.call() ?? last.elapsed) -
                                    last.elapsed)
                                .inMilliseconds /
                            1000;
                  final active = last != null && age >= 0 && age < .68;
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      for (final category in WasteClassification.values)
                        _Bin(
                          category: category,
                          skin: widget.binArtwork.isEmpty ? widget.binSkin : null,
                          artwork: widget.binArtwork[binSlots[category.index].name],
                          size: size,
                          hovered: category == hovered,
                          reaction: active && last.selectedBin == category
                              ? last.outcome
                              : null,
                          reactionAge: age,
                          reducedMotion:
                              widget.reducedMotion ||
                              MediaQuery.disableAnimationsOf(context),
                        ),
                      if (widget.guide && widget.board.held == null) ...[
                        const Positioned(
                          left: 0,
                          right: 0,
                          top: 10,
                          child: Center(child: _ArenaTag('HOLD AND DRAG')),
                        ),
                        if (widget.board.items.isNotEmpty)
                          Positioned.fill(
                            child: IgnorePointer(
                              child: _DragGuideHint(
                                target: widget.board.items.first.position,
                                reducedMotion: widget.reducedMotion,
                              ),
                            ),
                          ),
                      ],
                      for (final item in widget.board.items.where(
                        (item) => !item.held,
                      ))
                        _WasteSprite(
                          key: ValueKey(item.runtimeId),
                          item: item,
                          size: size,
                        ),
                      if (widget.board.held case final item?)
                        _WasteSprite(
                          key: ValueKey(item.runtimeId),
                          item: item,
                          size: size,
                        ),
                      if (active &&
                          last.selectedBin != null &&
                          !widget.reducedMotion &&
                          !MediaQuery.disableAnimationsOf(context))
                        Positioned.fill(
                          child: IgnorePointer(
                            child: CustomPaint(
                              painter: _SortingBurst(
                                last.selectedBin!,
                                last.outcome,
                                age,
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _ArenaScenery extends StatelessWidget {
  const _ArenaScenery({required this.training, this.art});
  final bool training;
  final String? art;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Image(
        image: cosmeticImage(art ?? arenaArt),
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => Image.asset(arenaArt, fit: BoxFit.cover),
      ),
      if (art != null) const ColoredBox(color: Color(0x4d061d26)),
      const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0, .35, .70, 1],
            colors: [
              Color(0x14041A22),
              Color(0x2D041A22),
              Color(0x41041A22),
              Color(0xF202151C),
            ],
          ),
        ),
      ),
      const CustomPaint(painter: _LaneMarks()),
      DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFF81623D)),
          borderRadius: BorderRadius.circular(CatcherBinPlacement.arenaRadius),
        ),
      ),
      if (!training)
        const Positioned(top: 10, left: 10, child: _ArenaTag('LIVE FEED')),
    ],
  );
}

class _ArenaTag extends StatelessWidget {
  const _ArenaTag(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
    decoration: BoxDecoration(
      color: GameColors.deep.withValues(alpha: .88),
      borderRadius: BorderRadius.circular(5),
      border: Border.all(color: const Color(0xFF74593A)),
    ),
    child: Text(text, style: GameType.label(10, color: GameColors.gold)),
  );
}

class _Bin extends StatelessWidget {
  const _Bin({
    required this.category,
    required this.size,
    required this.hovered,
    this.reaction,
    this.reactionAge = 0,
    this.reducedMotion = false,
    this.skin,
    this.artwork,
  });

  final WasteClassification category;
  final Size size;
  final bool hovered;
  final SortOutcome? reaction;
  final double reactionAge;
  final bool reducedMotion;
  final String? skin;
  final String? artwork;

  @override
  Widget build(BuildContext context) {
    final enhancedId =
        SettingsScope.maybeOf(context)?.state.enhancedWasteIdentification ??
        false;
    final opening = SortingGeometry.opening(category);
    final tint = wasteBinColor(category);
    final feedback = reaction == SortOutcome.correct
        ? GameColors.mint
        : reaction == SortOutcome.incorrect
        ? const Color(0xFFFF776B)
        : tint;
    final engaged = hovered || reaction != null;
    final scale = reducedMotion
        ? 1.0
        : reaction == SortOutcome.correct
        ? 1.0 + math.sin((reactionAge / .68).clamp(0.0, 1.0) * math.pi) * .07
        : hovered
        ? 1.04
        : 1.0;
    final shakeX = !reducedMotion && reaction == SortOutcome.incorrect
        ? math.sin((reactionAge / .68).clamp(0.0, 1.0) * math.pi * 6) *
              (1 - (reactionAge / .68).clamp(0.0, 1.0)) *
              4.5
        : 0.0;

    return Positioned(
      left: opening.left * size.width,
      width: opening.width * size.width,
      top: opening.top * size.height,
      bottom: size.height * CatcherBinPlacement.containerBottom,
      child: Semantics(
        label: '${category.label} bin',
        child: Transform.translate(
          offset: Offset(shakeX, 0),
          child: AnimatedScale(
            scale: scale,
            duration: reducedMotion
                ? Duration.zero
                : const Duration(milliseconds: 110),
            curve: Curves.easeOutCubic,
            child: Stack(
              clipBehavior: Clip.none,
              fit: StackFit.expand,
              children: [
                Positioned(
                  left: -size.width * CatcherBinPlacement.artworkSideBleed,
                  right: -size.width * CatcherBinPlacement.artworkSideBleed,
                  top: -size.height * CatcherBinPlacement.artworkTopBleed,
                  bottom: size.height * CatcherBinPlacement.artworkBottomInset,
                  child: Image(
                    image: cosmeticImage(
                      artwork ?? bundledBinArtwork(skin, category),
                    ),
                    fit: BoxFit.contain,
                    alignment: Alignment.bottomCenter,
                    filterQuality: FilterQuality.medium,
                    excludeFromSemantics: true,
                    errorBuilder: (_, _, _) => Image.asset(
                      fixedBinArt[category.index],
                      fit: BoxFit.contain,
                      alignment: Alignment.bottomCenter,
                    ),
                  ),
                ),
                IgnorePointer(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Container(
                      key: ValueKey('drop-${category.name}'),
                      width: opening.width * size.width,
                      height: opening.height * size.height,
                      decoration: BoxDecoration(
                        color: feedback.withValues(alpha: engaged ? .16 : 0),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: feedback.withValues(
                            alpha: engaged ? .96 : .24,
                          ),
                          width: engaged ? 2 : 1,
                        ),
                        boxShadow: [
                          if (engaged)
                            BoxShadow(
                              color: feedback.withValues(alpha: .36),
                              blurRadius: 14,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (enhancedId)
                  IgnorePointer(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 4),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: GameColors.deep.withValues(alpha: 0.88),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: tint.withValues(alpha: 0.85),
                          ),
                        ),
                        child: Text(
                          category.code,
                          style: GameType.label(9.5, color: tint),
                        ),
                      ),
                    ),
                  ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xEC061C22),
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(
                        color: tint.withValues(alpha: .38),
                        width: .8,
                      ),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        category.label,
                        style: GameType.text(11, weight: 800, color: tint),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WasteSprite extends StatelessWidget {
  const _WasteSprite({required this.item, required this.size, super.key});
  final FallingWaste item;
  final Size size;

  @override
  Widget build(BuildContext context) {
    final side =
        (size.width * item.spriteWidth).clamp(43.0, 84.0) *
        (item.held ? 1.13 : 1);
    return Positioned(
      left: item.position.dx * size.width - side / 2,
      top: item.position.dy * size.height - side / 2,
      width: side,
      height: side,
      child: IgnorePointer(
        child: Semantics(
          label: '${item.definition.name}${item.held ? ', held' : ', falling'}',
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: item.held
                  ? const Color(0x394DDBC4)
                  : const Color(0x4B0D2026),
              border: Border.all(
                color: item.held ? GameColors.mint : const Color(0x9763897F),
              ),
              boxShadow: [
                BoxShadow(
                  color: item.held
                      ? const Color(0xB26DE0BE)
                      : const Color(0x70000E14),
                  blurRadius: item.held ? 17 : 9,
                  offset: Offset(0, item.held ? 3 : 5),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(5),
              child: Transform.rotate(
                angle: item.held ? 0 : item.rotation,
                child: Image(
                  image: wasteArtworkProvider(item.definition.asset),
                  errorBuilder: (_, _, _) => Center(child: Text(item.definition.name, textAlign: TextAlign.center)),
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.medium,
                  excludeFromSemantics: true,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LaneMarks extends CustomPainter {
  const _LaneMarks();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0x237BB9C5)
      ..strokeWidth = 1;
    for (final lane in [.25, .5, .75]) {
      for (var step = 0; step < 16; step++) {
        final y = size.height * (.21 + step * .036);
        canvas.drawLine(
          Offset(size.width * lane, y),
          Offset(size.width * lane, y + 5),
          p,
        );
      }
    }
    p.color = const Color(0x70EAAF60);
    canvas.drawLine(
      Offset(size.width * .035, size.height * .79),
      Offset(size.width * .965, size.height * .79),
      p,
    );
  }

  @override
  bool shouldRepaint(covariant _LaneMarks oldDelegate) => false;
}

class _SortingBurst extends CustomPainter {
  _SortingBurst(this.bin, this.outcome, this.age);
  final WasteClassification bin;
  final SortOutcome outcome;
  final double age;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color =
          (outcome == SortOutcome.correct ? GameColors.mint : GameColors.orange)
              .withValues(alpha: (1 - age / .68).clamp(0, 1));
    final origin = Offset(
      size.width * SortingGeometry.opening(bin).center.dx,
      size.height * .82,
    );
    for (var i = 0; i < 9; i++) {
      final angle = i * math.pi * .25 - math.pi;
      final radius = 9 + age * (56 + (i % 3) * 28);
      final point =
          origin +
          Offset(math.cos(angle) * radius, math.sin(angle) * radius - age * 16);
      canvas.drawCircle(point, 1.4 + (i % 3) * .6, p);
    }
  }

  @override
  bool shouldRepaint(covariant _SortingBurst oldDelegate) =>
      age != oldDelegate.age || bin != oldDelegate.bin;
}

class _DragGuideHint extends StatefulWidget {
  const _DragGuideHint({required this.target, this.reducedMotion = false});
  final Offset target;
  final bool reducedMotion;

  @override
  State<_DragGuideHint> createState() => _DragGuideHintState();
}

class _DragGuideHintState extends State<_DragGuideHint>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1450),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncMotion();
  }

  @override
  void didUpdateWidget(covariant _DragGuideHint oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reducedMotion != widget.reducedMotion) _syncMotion();
  }

  void _syncMotion() {
    if (widget.reducedMotion || MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still =
        widget.reducedMotion || MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => CustomPaint(
        painter: _DragGuidePainter(
          start: widget.target,
          end: SortingGeometry.opening(WasteClassification.biodegradable)
              .center,
          progress: still ? .55 : _controller.value,
        ),
      ),
    );
  }
}

class _DragGuidePainter extends CustomPainter {
  const _DragGuidePainter({
    required this.start,
    required this.end,
    required this.progress,
  });

  final Offset start;
  final Offset end;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final from = Offset(start.dx * size.width, start.dy * size.height);
    final to = Offset(end.dx * size.width, end.dy * size.height);
    final control = Offset((from.dx + to.dx) * .45, (from.dy + to.dy) * .55);
    final path = Path()
      ..moveTo(from.dx, from.dy)
      ..quadraticBezierTo(control.dx, control.dy, to.dx, to.dy);

    final track = Paint()
      ..color = GameColors.mint.withValues(alpha: .36)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, track);

    final t = Curves.easeInOutCubic.transform(progress);
    final inv = 1 - t;
    final current = Offset(
      inv * inv * from.dx + 2 * inv * t * control.dx + t * t * to.dx,
      inv * inv * from.dy + 2 * inv * t * control.dy + t * t * to.dy,
    );
    canvas.drawCircle(
      current,
      11,
      Paint()..color = GameColors.mint.withValues(alpha: .22),
    );
    canvas.drawCircle(
      current,
      5.5,
      Paint()..color = GameColors.mint.withValues(alpha: .85),
    );
  }

  @override
  bool shouldRepaint(covariant _DragGuidePainter oldDelegate) =>
      oldDelegate.start != start ||
      oldDelegate.end != end ||
      oldDelegate.progress != progress;
}

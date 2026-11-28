import 'package:flutter/material.dart';

import '../models/level_definition.dart';
import '../models/lobby_data.dart';
import '../theme/game_theme.dart';
import '../ui/outpost_style.dart';
import '../ui/game_controls.dart';
import '../ui/game_glyph.dart';

extension LevelPresentation on LevelAccess {
  String get label => switch (this) {
    LevelAccess.cleared => 'Cleared',
    LevelAccess.available => 'Available',
    LevelAccess.locked => 'Locked',
    LevelAccess.disabled => 'Unavailable',
  };

  Glyph get glyph => switch (this) {
    LevelAccess.cleared => Glyph.check,
    LevelAccess.available => Glyph.arrow,
    LevelAccess.locked || LevelAccess.disabled => Glyph.lock,
  };

  Color get color => switch (this) {
    LevelAccess.cleared => GameColors.mint,
    LevelAccess.available => OutpostColors.lime,
    LevelAccess.locked => const Color(0xFFBFD0CD),
    LevelAccess.disabled => const Color(0xFFCEA8A5),
  };
}

class DepotRoute extends StatelessWidget {
  const DepotRoute({
    required this.mode,
    required this.levels,
    required this.selected,
    required this.onSelect,
    this.stage,
    super.key,
  });

  final ModeProgress mode;
  final List<LevelProgress> levels;
  final LevelProgress selected;
  final ValueChanged<LevelProgress> onSelect;
  final CampaignStage? stage;

  static const _stopsPerPanel = 5;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (
        var offset = 0;
        offset < levels.length;
        offset += _stopsPerPanel
      ) ...[
        if (offset > 0) const SizedBox(height: 11),
        _DepotPanel(
          mode: mode,
          levels: levels.skip(offset).take(_stopsPerPanel).toList(),
          selected: selected,
          onSelect: onSelect,
          firstPanel: offset == 0,
          stage: stage,
        ),
      ],
    ],
  );
}

class _DepotPanel extends StatelessWidget {
  const _DepotPanel({
    required this.mode,
    required this.levels,
    required this.selected,
    required this.onSelect,
    required this.firstPanel,
    required this.stage,
  });

  final ModeProgress mode;
  final List<LevelProgress> levels;
  final LevelProgress selected;
  final ValueChanged<LevelProgress> onSelect;
  final bool firstPanel;
  final CampaignStage? stage;

  static const _stops = [
    Offset(.24, .115),
    Offset(.75, .115),
    Offset(.50, .405),
    Offset(.25, .69),
    Offset(.76, .69),
  ];

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final width = bounds.maxWidth;
      final nodeWidth = (width * .44).clamp(80.0, 174.0);
      final scale = MediaQuery.textScalerOf(context).scale(12) / 12;
      final panelHeight =
          (width * .89).clamp(304.0, 374.0) +
          ((scale - 1) * 145).clamp(0.0, 240.0);
      final points = _stops.take(levels.length).map((point) {
        final left = (width * point.dx - nodeWidth / 2).clamp(
          4.0,
          width - nodeWidth - 4,
        );
        return Offset(left + nodeWidth / 2, panelHeight * point.dy);
      }).toList();
      final states = levels.map(mode.accessFor).toList();
      return Container(
        height: panelHeight,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          border: Border.all(color: OutpostColors.metal),
          borderRadius: BorderRadius.circular(20),
          color: GameColors.surface,
          boxShadow: const [
            BoxShadow(
              color: Color(0x7205141A),
              blurRadius: 22,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              stage?.art ?? GameAssets.depotCampaign,
              fit: BoxFit.cover,
              alignment: Alignment.center,
              filterQuality: FilterQuality.medium,
              excludeFromSemantics: true,
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0, .20, .58, 1],
                  colors: [
                    Color(0xC1081D24),
                    Color(0x25081D24),
                    Color(0x42081D24),
                    Color(0xB7081D24),
                  ],
                ),
              ),
            ),
            RepaintBoundary(
              child: CustomPaint(
                painter: _TrackPainter(
                  points.map((point) => point + const Offset(0, 25)).toList(),
                  states,
                ),
              ),
            ),
            Positioned(
              top: 8,
              left: 12,
              right: 12,
              child: Row(
                children: [
                  const GameGlyph(
                    Glyph.compass,
                    color: GameColors.gold,
                    size: 14,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      firstPanel
                          ? stage?.name.toUpperCase() ?? 'DEPOT ROUTE'
                          : 'ROUTE EXTENSION',
                      style: outpostLabel(12, color: GameColors.gold),
                    ),
                  ),
                ],
              ),
            ),
            for (var index = 0; index < levels.length; index++)
              Positioned(
                key: ValueKey(levels[index].selectionId),
                left: points[index].dx - nodeWidth / 2,
                top: points[index].dy,
                width: nodeWidth,
                child: DepotLevelNode(
                  level: levels[index],
                  access: states[index],
                  selected: levels[index] == selected,
                  onPressed: () => onSelect(levels[index]),
                ),
              ),
          ],
        ),
      );
    },
  );
}

class DepotLevelNode extends StatelessWidget {
  const DepotLevelNode({
    required this.level,
    required this.access,
    required this.selected,
    required this.onPressed,
    super.key,
  });

  final LevelProgress level;
  final LevelAccess access;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final color = access.color;
    final difficulty = level.definition?.difficulty;
    final outline = selected ? GameColors.gold : color;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final score = level.personalBestScore;
    final identity = level.definition == null ? '' : ', ${level.title}';
    return GamePressable(
      key: ValueKey('depot-level-${level.number}'),
      label:
          'Level ${level.number}$identity, ${access.label}'
          '${difficulty == null ? '' : ', $difficulty'}'
          ', ${level.stars} of ${level.maxStars} stars'
          '${score == null ? '' : ', best ${compactNumber(score)}'}',
      selected: selected,
      onPressed: onPressed,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox.square(
            dimension: 50,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                AnimatedContainer(
                  duration: reduced
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  width: selected ? 50 : 44,
                  height: selected ? 50 : 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        selected
                            ? OutpostColors.selected
                            : const Color(0xFF254441),
                        GameColors.deep,
                      ],
                    ),
                    border: Border.all(
                      color: outline,
                      width: selected ? 2 : 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xAC040D12),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                      if (selected)
                        BoxShadow(
                          color: GameColors.orange.withValues(alpha: .67),
                          blurRadius: 15,
                        ),
                    ],
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${level.number}',
                      style: GameType.text(
                        24,
                        weight: 850,
                        color: selected ? GameColors.ink : color,
                        height: 1,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: -1,
                  bottom: -1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: GameColors.deep,
                      shape: BoxShape.circle,
                      border: Border.all(color: outline),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(2.5),
                      child: GameGlyph(access.glyph, color: color, size: 11),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          DecoratedBox(
            decoration: BoxDecoration(
              color: selected
                  ? OutpostColors.selected
                  : const Color(0xF2092228),
              border: Border.all(
                color: outline.withValues(alpha: selected ? .88 : .56),
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(5, 4, 5, 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    level.title,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GameType.text(12, weight: 780, height: 1.06),
                  ),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          difficulty == null
                              ? access.label
                              : '$difficulty · ${access.label}',
                          style: GameType.text(
                            10,
                            weight: 630,
                            color: color,
                            height: 1.1,
                          ),
                        ),
                        if (level.stars > 0) ...[
                          const SizedBox(width: 4),
                          const GameGlyph(
                            Glyph.star,
                            color: GameColors.gold,
                            size: 10,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            '${level.stars}',
                            style: GameType.text(
                              10,
                              weight: 720,
                              color: GameColors.gold,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrackPainter extends CustomPainter {
  _TrackPainter(this.points, this.states);

  final List<Offset> points;
  final List<LevelAccess> states;

  @override
  void paint(Canvas canvas, Size size) {
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (var index = 1; index < points.length; index++) {
      final start = points[index - 1];
      final end = points[index];
      final next = states[index];
      final open = next == LevelAccess.cleared || next == LevelAccess.available;
      final gateY = (start.dy + end.dy) / 2;
      final path = Path()
        ..moveTo(start.dx, start.dy)
        ..cubicTo(start.dx, gateY, end.dx, gateY, end.dx, end.dy);
      canvas.drawPath(
        path,
        track
          ..strokeWidth = 7
          ..color = const Color(0xAD09232A),
      );
      canvas.drawPath(
        path,
        track
          ..strokeWidth = open ? 2.5 : 1.6
          ..color = (open ? GameColors.orange : GameColors.muted).withValues(
            alpha: open ? .88 : .48,
          ),
      );
    }
  }

  @override
  bool shouldRepaint(_TrackPainter oldDelegate) => true;
}

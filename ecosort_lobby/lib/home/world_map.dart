import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/lobby_data.dart';
import '../settings/services/settings_controller.dart';
import '../theme/game_theme.dart';
import '../ui/game_controls.dart';
import '../ui/game_glyph.dart';
import '../ui/outpost_style.dart';

class TideglassArtwork extends StatelessWidget {
  const TideglassArtwork({super.key});

  @override
  Widget build(BuildContext context) {
    final envAnim =
        SettingsScope.maybeOf(context)
            ?.state
            .effectiveEnvironmentalAnimations ??
        true;
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: GameColors.deep),
        Image.asset(
          GameAssets.world,
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          filterQuality: FilterQuality.medium,
          excludeFromSemantics: true,
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0, .13, .25, .69, .88, 1],
              colors: [
                Color(0xF0091C23),
                Color(0xC3091C23),
                Color(0x02091C23),
                Color(0x00091C23),
                Color(0x9C091C23),
                GameColors.deep,
              ],
            ),
          ),
        ),
        if (envAnim) const IgnorePointer(child: _LagoonGlints()),
      ],
    );
  }
}

class WorldMap extends StatelessWidget {
  const WorldMap({required this.data, required this.onSelect, super.key});

  final LobbyData data;
  final ValueChanged<ModeProgress> onSelect;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final height = constraints.maxHeight;
      final width = constraints.maxWidth;
      final panelWidth = math.min(184.0, width * .53);
      final reach = (height * .29 - 60).clamp(8.0, 49.0);
      final stationHeight = 60 + reach;
      final stations = [
        (
          mode: data.mode(GameMode.catcher),
          anchor: const Offset(.72, .185),
          footprint: const Rect.fromLTRB(.47, 0, .99, .155),
        ),
        (
          mode: data.mode(GameMode.maze),
          anchor: const Offset(.31, .475),
          footprint: const Rect.fromLTRB(.01, .16, .55, .42),
        ),
        (
          mode: data.mode(GameMode.quiz),
          anchor: const Offset(.73, .785),
          footprint: const Rect.fromLTRB(.47, .46, .99, .74),
        ),
      ];

      return Stack(
        clipBehavior: Clip.none,
        children: [
          for (final station in stations)
            Positioned.fromRect(
              rect: Rect.fromLTRB(
                width * station.footprint.left,
                height * station.footprint.top,
                width * station.footprint.right,
                height * station.footprint.bottom,
              ),
              child: GestureDetector(
                key: ValueKey('landmark-${station.mode.game.mode.name}'),
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onSelect(station.mode);
                },
              ),
            ),
          for (final (:mode, :anchor, footprint: _) in stations)
            Positioned(
              left: (width * anchor.dx - panelWidth / 2).clamp(
                10.0,
                width - panelWidth - 10,
              ),
              top: (height * anchor.dy - 30 - reach / 2).clamp(
                0.0,
                math.max(0.0, height - stationHeight),
              ),
              width: panelWidth,
              height: stationHeight,
              child: _StationMarker(
                mode: mode,
                recommended:
                    data.recommendation?.mode.game.mode == mode.game.mode,
                onPressed: () => onSelect(mode),
              ),
            ),
        ],
      );
    },
  );
}

class _StationMarker extends StatelessWidget {
  const _StationMarker({
    required this.mode,
    required this.recommended,
    required this.onPressed,
  });

  final ModeProgress mode;
  final bool recommended;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tint = GameColors.forMode(mode.game.mode);
    final status = !mode.available
        ? 'Closed'
        : mode.nextLevel == null
        ? (mode.replayLevel != null ? 'Cleared' : 'Locked')
        : 'Open';
    return GamePressable(
      key: ValueKey('station-${mode.game.mode.name}'),
      label:
          '${mode.game.name}, $status, ${mode.cleared} of ${mode.totalPublishedLevels} levels cleared',
      onPressed: onPressed,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: CustomPaint(
                size: const Size(29, 24),
                painter: _MarkerPainter(tint, recommended, mode.available),
              ),
            ),
          ),
          SizedBox(
            height: 60,
            child: DecoratedBox(
              decoration: outpostGlass(
                context,
                radius: 14,
                edge: recommended ? OutpostColors.lime : OutpostColors.metal,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 5, 8, 5),
                child: Row(
                  children: [
                    IconTile(
                      mode.available ? modeGlyph(mode.game.mode) : Glyph.lock,
                      tint,
                      size: 33,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              mode.game.name,
                              style: GameType.text(
                                15,
                                weight: 800,
                                color: OutpostColors.cream,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Row(
                              children: [
                                LevelPips(mode, tint),
                                const SizedBox(width: 3),
                                Text(
                                  '${mode.cleared}/${mode.totalPublishedLevels} · $status',
                                  style: GameType.text(
                                    10.5,
                                    weight: 650,
                                    color: OutpostColors.mist,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MarkerPainter extends CustomPainter {
  const _MarkerPainter(this.tint, this.recommended, this.available);

  final Color tint;
  final bool recommended;
  final bool available;

  @override
  void paint(Canvas canvas, Size size) {
    final point = Offset(size.width / 2, 8);
    final outline = Paint()
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke
      ..color = tint;
    final diamond = Path()
      ..moveTo(point.dx, point.dy - 5)
      ..lineTo(point.dx + 5, point.dy)
      ..lineTo(point.dx, point.dy + 5)
      ..lineTo(point.dx - 5, point.dy)
      ..close();
    canvas.drawCircle(
      point,
      8,
      Paint()..color = GameColors.deep.withValues(alpha: .88),
    );
    if (available) {
      canvas.drawCircle(
        point,
        recommended ? 10 : 7,
        Paint()
          ..color = tint.withValues(alpha: .72)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
    }
    canvas.drawPath(
      diamond,
      Paint()..color = available ? tint : GameColors.surface,
    );
    canvas.drawPath(diamond, outline);
    canvas.drawLine(
      Offset(point.dx, 13),
      Offset(point.dx, size.height),
      outline,
    );
  }

  @override
  bool shouldRepaint(_MarkerPainter old) =>
      tint != old.tint ||
      recommended != old.recommended ||
      available != old.available;
}

class _LagoonGlints extends StatefulWidget {
  const _LagoonGlints();

  @override
  State<_LagoonGlints> createState() => _LagoonGlintsState();
}

class _LagoonGlintsState extends State<_LagoonGlints>
    with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _clock.stop();
    } else if (!_clock.isAnimating) {
      _clock.repeat();
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: _GlintPainter(_clock),
      isComplex: false,
      willChange: true,
    ),
  );
}

class _GlintPainter extends CustomPainter {
  _GlintPainter(this.clock) : super(repaint: clock);

  final Animation<double> clock;
  static const points = [
    Offset(.19, .26),
    Offset(.10, .34),
    Offset(.92, .39),
    Offset(.87, .41),
    Offset(.18, .61),
    Offset(.16, .63),
    Offset(.08, .58),
    Offset(.85, .52),
    Offset(.11, .76),
    Offset(.29, .82),
    Offset(.32, .85),
    Offset(.89, .74),
    Offset(.87, .17),
    Offset(.09, .22),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..strokeCap = StrokeCap.round;
    for (var index = 0; index < points.length; index++) {
      final phase = clock.value * 2 * math.pi + index * 1.41;
      final glow = math.pow((math.sin(phase) + 1) / 2, 3).toDouble();
      final point = points[index];
      final origin = Offset(
        point.dx * size.width + 5 * math.sin(phase),
        point.dy * size.height,
      );
      paint.color = const Color(0xFFF2FFF6).withValues(alpha: glow * .56);
      paint.strokeWidth = 1.1;
      canvas.drawLine(
        origin - const Offset(4, 0),
        origin + const Offset(4, 0),
        paint,
      );
      if (index.isEven) {
        canvas.drawLine(
          origin - const Offset(0, 2.5),
          origin + const Offset(0, 2.5),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_GlintPainter oldDelegate) => clock != oldDelegate.clock;
}

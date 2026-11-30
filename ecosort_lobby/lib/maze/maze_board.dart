import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../ui/waste_artwork.dart';

import '../models/maze_material.dart';
import '../theme/game_theme.dart';
import 'maze_layout.dart';
import 'maze_result.dart';
import 'maze_session.dart';
import 'maze_style.dart';

class MazeBoard extends StatefulWidget {
  const MazeBoard({
    required this.session,
    this.guide,
    this.onGrab,
    this.theme,
    super.key,
  });
  final MazeSession session;
  final List<MazeCell>? guide;
  final VoidCallback? onGrab;
  final Color? theme;

  @override
  State<MazeBoard> createState() => _MazeBoardState();
}

mixin _HedgeTextureMixin<T extends StatefulWidget> on State<T> {
  ImageStream? _stream;
  ImageInfo? _hedge;
  late final _listener = ImageStreamListener(_receive, onError: (_, _) {});

  ui.Image? get hedgeImage => _hedge?.image;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final stream = const AssetImage('assets/art/maze/hedge.png')
        .resolve(createLocalImageConfiguration(context));
    if (stream.key == _stream?.key) return;
    _stream?.removeListener(_listener);
    _stream = stream;
    stream.addListener(_listener);
  }

  void _receive(ImageInfo image, bool synchronous) {
    final prior = _hedge;
    if (synchronous) {
      _hedge = image;
    } else {
      setState(() => _hedge = image);
    }
    if (prior != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => prior.dispose());
    }
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    _hedge?.dispose();
    super.dispose();
  }
}

/// Renders a live miniature Living Maze board using [_GardenPainter] to preview
/// maze themes in Eco Shop and My Collection.
class MazeThemePreview extends StatefulWidget {
  const MazeThemePreview({this.color, super.key});

  final Color? color;

  @override
  State<MazeThemePreview> createState() => _MazeThemePreviewState();
}

class _MazeThemePreviewState extends State<MazeThemePreview>
    with _HedgeTextureMixin {
  static final MazeLayout _previewLayout = MazeLayout(
    columns: 7,
    rows: 5,
    paths: const {
      (1, 2),
      (2, 2),
      (3, 2),
      (3, 1),
      (4, 1),
      (5, 1),
      (3, 3),
      (4, 3),
      (5, 3),
    },
    start: const (1, 2),
    destinations: const {
      MazeMaterial.paper: (5, 1),
      MazeMaterial.organic: (5, 3),
    },
  );
  static const List<MazeCell> _previewGuide = [
    (1, 2),
    (2, 2),
    (3, 2),
    (3, 1),
    (4, 1),
    (5, 1),
  ];

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final cell = math.min(
        bounds.maxWidth / _previewLayout.columns,
        bounds.maxHeight / _previewLayout.rows,
      );
      if (cell <= 0 || !cell.isFinite) return const SizedBox.shrink();
      return ExcludeSemantics(
        child: Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              width: cell * _previewLayout.columns,
              height: cell * _previewLayout.rows,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  RepaintBoundary(
                    child: CustomPaint(
                      painter: _GardenPainter(
                        layout: _previewLayout,
                        hedge: hedgeImage,
                        stage: 1,
                        guide: _previewGuide,
                        theme: widget.color,
                      ),
                    ),
                  ),
                  for (final destination in _previewLayout.destinations.entries)
                    _DeliveryBay(
                      material: destination.key,
                      coordinate: cellCenter(destination.value),
                      cell: cell,
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _MazeBoardState extends State<MazeBoard> with _HedgeTextureMixin {
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final session = widget.session;
      final layout = session.layout;
      final cell = math.min(
        bounds.maxWidth / layout.columns,
        bounds.maxHeight / layout.rows,
      );
      if (cell <= 0 || !cell.isFinite) return const SizedBox.shrink();
      return Center(
        child: Semantics(
          label: 'Living Maze playfield',
          child: ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: Listener(
              key: const ValueKey('maze-board'),
              behavior: HitTestBehavior.opaque,
              onPointerDown: (event) {
                if (session.grab(event.pointer, event.localPosition / cell)) {
                  widget.onGrab?.call();
                }
              },
              onPointerMove: (event) =>
                  session.move(event.pointer, event.localPosition / cell),
              onPointerUp: (event) => session.release(event.pointer),
              onPointerCancel: (event) => session.release(event.pointer),
              child: SizedBox(
                width: cell * layout.columns,
                height: cell * layout.rows,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    RepaintBoundary(
                      child: CustomPaint(
                        painter: _GardenPainter(
                          layout: layout,
                          hedge: hedgeImage,
                          stage: session.level.definition.stage?.order ?? 1,
                          guide: widget.guide,
                          theme: widget.theme,
                        ),
                      ),
                    ),
                    for (final destination in layout.destinations.entries)
                      _DeliveryBay(
                        material: destination.key,
                        coordinate: cellCenter(destination.value),
                        cell: cell,
                      ),
                    AnimatedBuilder(
                      animation: session,
                      builder: (context, _) {
                        final item = session.item;
                        if (item == null) {
                          final event = session.latest;
                          final bay = layout.destinations[event?.selected];
                          if (bay == null ||
                              session.feedbackLeft == Duration.zero) {
                            return const SizedBox.shrink();
                          }
                          final center = cellCenter(bay) * cell;
                          final tint = event?.outcome == MazeOutcome.correct
                              ? GameColors.mint
                              : mazeCoral;
                          return Stack(
                            children: [
                              Positioned(
                                left: center.dx - cell * .46,
                                top: center.dy - cell * .46,
                                width: cell * .92,
                                height: cell * .92,
                                child: IgnorePointer(
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(color: tint, width: 2),
                                      boxShadow: [
                                        BoxShadow(
                                          color: tint.withValues(alpha: .45),
                                          blurRadius: 11,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        }
                        return Stack(
                          children: [
                            Positioned(
                              left: session.position.dx * cell - cell * .46,
                              top: session.position.dy * cell - cell * .46,
                              width: cell * .92,
                              height: cell * .92,
                              child: Semantics(
                                label: item.name,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: const Color(0xCC132F24),
                                    border: Border.all(
                                      color: session.blocked
                                          ? mazeCoral
                                          : session.holding
                                          ? GameColors.mint
                                          : mazeCream,
                                      width: session.holding ? 2 : 1,
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Colors.black54,
                                        blurRadius: 6,
                                        offset: Offset(1, 3),
                                      ),
                                    ],
                                  ),
                                  child: Padding(
                                    padding: EdgeInsets.all(cell * .08),
                                    child: Image(
                                      image: wasteArtworkProvider(item.asset),
                                      excludeFromSemantics: true,
                                      errorBuilder: (_, _, _) =>
                                          const Icon(Icons.recycling, size: 16),
                                    ),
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
            ),
          ),
        ),
      );
    },
  );
}

class _DeliveryBay extends StatelessWidget {
  const _DeliveryBay({
    required this.material,
    required this.coordinate,
    required this.cell,
  });
  final MazeMaterial material;
  final Offset coordinate;
  final double cell;

  @override
  Widget build(BuildContext context) {
    final tint = materialTint(material);
    return Positioned(
      left: (coordinate.dx - .75) * cell,
      top: (coordinate.dy - .52) * cell,
      width: 1.5 * cell,
      height: 1.06 * cell,
      child: Semantics(
        label: '${material.label} destination',
        child: IgnorePointer(
          child: Column(
            children: [
              Expanded(
                child: Container(
                  width: .83 * cell,
                  decoration: BoxDecoration(
                    color: const Color(0xAA142C23),
                    shape: BoxShape.circle,
                    border: Border.all(color: tint),
                    boxShadow: [
                      BoxShadow(
                        color: tint.withValues(alpha: .45),
                        blurRadius: 5,
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(.04 * cell),
                    child: Image.asset(
                      materialArt(material),
                      fit: BoxFit.contain,
                      excludeFromSemantics: true,
                      errorBuilder: (_, _, _) => Icon(
                        materialIcon(material),
                        size: cell * .40,
                        color: tint,
                      ),
                    ),
                  ),
                ),
              ),
              Container(
                color: const Color(0xF011251E),
                padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    material.label,
                    style: GameType.text(
                      math.max(9, math.min(13, cell * .34)),
                      color: tint,
                      weight: 820,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GardenPainter extends CustomPainter {
  const _GardenPainter({
    required this.layout,
    required this.hedge,
    required this.stage,
    required this.guide,
    this.theme,
  });
  final MazeLayout layout;
  final ui.Image? hedge;
  final int stage;
  final List<MazeCell>? guide;
  final Color? theme;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / layout.columns;
    final field = Offset.zero & size;
    final random = math.Random(layout.columns * 100 + layout.rows);
    final paint = Paint()..color = const Color(0xFF244331);
    canvas.drawRect(field, paint);
    final walls = Path();
    final floors = Path();
    for (var y = 0; y < layout.rows; y++) {
      for (var x = 0; x < layout.columns; x++) {
        final rect = Rect.fromLTWH(x * cell, y * cell, cell, cell);
        if (layout.paths.contains((x, y))) {
          floors.addRect(rect);
          final tile = const [
            Color(0xFFD5BD8D),
            Color(0xFFE3CCA1),
            Color(0xFFC9B383),
          ][random.nextInt(3)];
          paint.color = Color.lerp(
            tile,
            theme == null
                ? const Color(0xFF86A198)
                : Color.lerp(theme, const Color(0xffeee6d2), .72),
            theme == null ? (stage - 1) * .09 : .62,
          )!;
          canvas.drawRect(rect, paint);
          paint.color = const Color(0x50654C32);
          canvas.drawLine(
            rect.bottomLeft,
            rect.bottomRight,
            paint..strokeWidth = .7,
          );
          canvas.drawLine(
            Offset(rect.left + cell * .52, rect.top),
            Offset(rect.left + cell * .52, rect.bottom),
            paint,
          );
          for (var point = 0; point < 7; point++) {
            canvas.drawCircle(
              rect.topLeft +
                  Offset(
                    random.nextDouble() * cell,
                    random.nextDouble() * cell,
                  ),
              math.max(.45, cell * .016),
              paint,
            );
          }
        } else {
          walls.addRect(rect);
        }
      }
    }

    canvas.save();
    canvas.clipPath(walls, doAntiAlias: false);
    paint.shader = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF799148), Color(0xFF294D31), Color(0xFF132F25)],
    ).createShader(field);
    canvas.drawRect(field, paint);
    paint.shader = null;
    if (hedge case final texture?) {
      paint.filterQuality = FilterQuality.low;
      for (var y = 0; y < layout.rows; y++) {
        for (var x = 0; x < layout.columns; x++) {
          if (layout.paths.contains((x, y))) continue;
          final rectangle = Rect.fromLTWH(x * cell, y * cell, cell, cell);
          final source = Rect.fromLTWH(
            texture.width * (.10 + .12 * random.nextDouble()),
            texture.height * (.11 + .12 * random.nextDouble()),
            texture.width * .66,
            texture.height * .62,
          );
          canvas.save();
          canvas.translate(rectangle.center.dx, rectangle.center.dy);
          canvas.rotate(math.pi * .5 * random.nextInt(4));
          canvas.drawImageRect(
            texture,
            source,
            Rect.fromCenter(
              center: Offset.zero,
              width: cell + .7,
              height: cell + .7,
            ),
            paint..color = Colors.white,
          );
          canvas.restore();
          if (theme case final tint?) {
            paint.color = tint.withValues(alpha: .68);
            canvas.drawRect(rectangle, paint);
          }
          paint.color = const Color(0xFF101F16)
              .withValues(alpha: .05 + random.nextDouble() * .18);
          canvas.drawRect(rectangle, paint);
        }
      }
    } else {
      for (var y = 0; y < layout.rows * 3; y++) {
        for (var x = 0; x < layout.columns * 3; x++) {
          paint.color = const [
            Color(0xFF395E38),
            Color(0xFF447640),
            Color(0xFF588143),
            Color(0xFF254D32),
          ][random.nextInt(4)];
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(
                (x + random.nextDouble()) * cell / 3,
                (y + random.nextDouble()) * cell / 3,
              ),
              width: cell * .65,
              height: cell * .52,
            ),
            paint,
          );
        }
      }
    }
    canvas.restore();

    canvas.save();
    canvas.clipPath(floors);
    canvas.drawShadow(walls, const Color(0xB51A2B19), cell * .16, true);
    canvas.restore();

    // Edge highlights describe the exact exposed wall sides and leave paths open.
    for (final (x, y) in layout.paths) {
      final top = y * cell, left = x * cell;
      final right = left + cell, bottom = top + cell;
      paint.strokeWidth = math.max(1, cell * .065);
      paint.color = const Color(0xB03B4C2B);
      if (!layout.paths.contains((x, y - 1))) {
        canvas.drawLine(Offset(left, top), Offset(right, top), paint);
      }
      if (!layout.paths.contains((x - 1, y))) {
        canvas.drawLine(Offset(left, top), Offset(left, bottom), paint);
      }
      paint.color = const Color(0xB6ADBC72);
      if (!layout.paths.contains((x, y + 1))) {
        canvas.drawLine(Offset(left, bottom), Offset(right, bottom), paint);
      }
      if (!layout.paths.contains((x + 1, y))) {
        canvas.drawLine(Offset(right, top), Offset(right, bottom), paint);
      }
    }

    final start = cellCenter(layout.start) * cell;
    canvas.drawCircle(
      start,
      cell * .39,
      paint..color = const Color(0xC7435840),
    );
    paint.style = PaintingStyle.stroke;
    canvas.drawCircle(
      start,
      cell * .33,
      paint
        ..color = mazeCream
        ..strokeWidth = 1.4,
    );
    paint.style = PaintingStyle.fill;
    if (guide case final guide?) {
      for (final tile in guide.skip(1)) {
        canvas.drawCircle(
          cellCenter(tile) * cell,
          cell * .081,
          paint..color = const Color(0xEE31543F),
        );
      }
    }
    paint.style = PaintingStyle.stroke;
    canvas.drawRRect(
      RRect.fromRectAndRadius(field.deflate(1), const Radius.circular(14)),
      paint
        ..color = const Color(0xFFA79263)
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_GardenPainter oldDelegate) =>
      oldDelegate.layout != layout ||
      oldDelegate.hedge != hedge ||
      oldDelegate.stage != stage ||
      oldDelegate.theme != theme ||
      oldDelegate.guide != guide;
}

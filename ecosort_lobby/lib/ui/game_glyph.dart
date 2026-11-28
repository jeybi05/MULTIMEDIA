import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../models/lobby_data.dart';

enum Glyph {
  sprout,
  home,
  games,
  guide,
  podium,
  profile,
  catcher,
  maze,
  quiz,
  star,
  arrow,
  close,
  compass,
  progress,
  history,
  lock,
  check,
  chevron,
}

Glyph modeGlyph(GameMode mode) => switch (mode) {
  GameMode.catcher => Glyph.catcher,
  GameMode.maze => Glyph.maze,
  GameMode.quiz => Glyph.quiz,
};

class GameGlyph extends StatelessWidget {
  const GameGlyph(this.glyph, {this.size = 24, required this.color, super.key});

  final Glyph glyph;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(size),
      painter: _GlyphPainter(glyph, color),
    ),
  );
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.glyph, this.color);

  final Glyph glyph;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 28, size.height / 28);
    final stroke = Paint()
      ..color = color
      ..strokeWidth = 1.8
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final fill = Paint()..color = color.withValues(alpha: .19);
    final solid = Paint()..color = color;

    void line(double x, double y, double endX, double endY) {
      canvas.drawLine(Offset(x, y), Offset(endX, endY), stroke);
    }

    void shape(Path path, {bool filled = true}) {
      if (filled) canvas.drawPath(path, fill);
      canvas.drawPath(path, stroke);
    }

    void dot(double x, double y, [double radius = 1.3]) {
      canvas.drawCircle(Offset(x, y), radius, solid);
    }

    void plate(double x, double y, double width, double height) {
      final frame = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, width, height),
        const Radius.circular(2),
      );
      canvas.drawRRect(frame, fill);
      canvas.drawRRect(frame, stroke);
    }

    switch (glyph) {
      case Glyph.sprout:
        shape(
          Path()
            ..moveTo(13, 21)
            ..cubicTo(6, 20, 3, 14, 4, 9)
            ..cubicTo(10, 9, 14, 13, 14, 18)
            ..cubicTo(14, 10, 17, 5, 25, 4)
            ..cubicTo(25, 12, 22, 19, 14, 20),
        );
        line(14, 25, 14, 19);
        line(15, 18, 21, 10);
        line(13, 19, 8, 14);
      case Glyph.home:
        shape(
          Path()
            ..moveTo(5, 12)
            ..lineTo(14, 5)
            ..lineTo(23, 12)
            ..lineTo(22, 23)
            ..lineTo(6, 23)
            ..close(),
        );
        shape(
          Path()
            ..moveTo(2, 14)
            ..lineTo(14, 4)
            ..lineTo(26, 14),
          filled: false,
        );
        shape(
          Path()
            ..moveTo(11, 22)
            ..lineTo(11, 17)
            ..quadraticBezierTo(14, 12, 17, 17)
            ..lineTo(17, 22),
          filled: false,
        );
        line(8, 26, 20, 26);
      case Glyph.games:
        shape(
          Path()
            ..moveTo(8, 8)
            ..lineTo(20, 8)
            ..cubicTo(23, 8, 25, 13, 26, 19)
            ..quadraticBezierTo(26, 25, 22, 23)
            ..lineTo(17, 19)
            ..lineTo(11, 19)
            ..lineTo(6, 23)
            ..quadraticBezierTo(2, 25, 2, 19)
            ..cubicTo(3, 13, 5, 8, 8, 8)
            ..close(),
        );
        line(7, 14, 13, 14);
        line(10, 11, 10, 17);
        dot(19, 13);
        dot(22, 16);
      case Glyph.guide:
        shape(
          Path()
            ..moveTo(3, 6)
            ..quadraticBezierTo(9, 5, 14, 9)
            ..quadraticBezierTo(20, 5, 25, 6)
            ..lineTo(25, 22)
            ..quadraticBezierTo(19, 21, 14, 24)
            ..quadraticBezierTo(9, 21, 3, 22)
            ..close(),
        );
        line(14, 9, 14, 23);
        line(6, 13, 11, 14);
        line(6, 17, 11, 18);
        shape(
          Path()
            ..moveTo(17, 16)
            ..quadraticBezierTo(16, 10, 22, 11)
            ..quadraticBezierTo(24, 16, 17, 17)
            ..close(),
        );
      case Glyph.podium:
        plate(3, 17, 7, 7);
        plate(10, 12, 8, 12);
        plate(18, 15, 7, 9);
        canvas.drawPath(_star(14, 6, 4.1), solid);
      case Glyph.profile:
        canvas.drawCircle(const Offset(14, 9), 4.4, fill);
        canvas.drawCircle(const Offset(14, 9), 4.4, stroke);
        shape(
          Path()
            ..moveTo(5, 24)
            ..lineTo(5, 22)
            ..cubicTo(5, 15, 23, 15, 23, 22)
            ..lineTo(23, 24)
            ..close(),
        );
        line(9, 21, 12, 21);
      case Glyph.catcher:
        shape(
          Path()
            ..moveTo(5, 12)
            ..lineTo(7, 25)
            ..lineTo(21, 25)
            ..lineTo(23, 12)
            ..close(),
        );
        line(3, 12, 25, 12);
        line(11, 16, 12, 21);
        line(17, 16, 16, 21);
        line(14, 2.5, 14, 9);
        shape(
          Path()
            ..moveTo(10.5, 6)
            ..lineTo(14, 9.5)
            ..lineTo(17.5, 6),
          filled: false,
        );
      case Glyph.maze:
        shape(
          Path()
            ..moveTo(3, 9)
            ..lineTo(3, 3)
            ..lineTo(24, 3)
            ..lineTo(24, 24)
            ..lineTo(6, 24)
            ..lineTo(6, 13)
            ..lineTo(15, 13)
            ..lineTo(15, 8)
            ..lineTo(20, 8)
            ..lineTo(20, 19)
            ..lineTo(11, 19),
          filled: false,
        );
        line(8, 3, 8, 8);
        line(3, 17, 3, 25);
        dot(11, 19, 1.9);
        dot(3, 9, 1.5);
      case Glyph.quiz:
        shape(
          Path()
            ..moveTo(11, 4)
            ..lineTo(17, 4)
            ..lineTo(17, 11)
            ..lineTo(23, 21)
            ..quadraticBezierTo(25, 25, 20, 25)
            ..lineTo(8, 25)
            ..quadraticBezierTo(3, 25, 5, 21)
            ..lineTo(11, 11)
            ..close(),
        );
        line(9, 4, 19, 4);
        line(8, 19, 20, 19);
        dot(14, 14);
        dot(14, 22);
        dot(23, 9, 1.7);
      case Glyph.star:
        shape(_star(14, 14, 11));
        canvas.drawPath(_star(14, 14, 8), solid);
      case Glyph.arrow:
        line(5, 14, 22, 14);
        shape(
          Path()
            ..moveTo(14, 6)
            ..lineTo(22, 14)
            ..lineTo(14, 22),
          filled: false,
        );
      case Glyph.close:
        line(7, 7, 21, 21);
        line(21, 7, 7, 21);
      case Glyph.compass:
        canvas.drawCircle(const Offset(14, 14), 10.5, stroke);
        shape(
          Path()
            ..moveTo(18.5, 9.5)
            ..lineTo(16, 16)
            ..lineTo(9.5, 18.5)
            ..lineTo(12, 12)
            ..close(),
        );
      case Glyph.progress:
        line(5, 22, 5, 7);
        line(5, 22, 24, 22);
        shape(
          Path()
            ..moveTo(8, 17)
            ..lineTo(13, 12)
            ..lineTo(17, 14)
            ..lineTo(23, 7),
          filled: false,
        );
        dot(23, 7, 2);
      case Glyph.history:
        canvas.drawArc(
          const Rect.fromLTWH(4, 4, 20, 20),
          3.7,
          5.55,
          false,
          stroke,
        );
        shape(
          Path()
            ..moveTo(2, 7)
            ..lineTo(3.8, 13)
            ..lineTo(9, 10),
          filled: false,
        );
        line(14, 8, 14, 14);
        line(14, 14, 18, 16);
      case Glyph.lock:
        plate(6, 12, 16, 12);
        shape(
          Path()
            ..moveTo(9, 12)
            ..lineTo(9, 9)
            ..cubicTo(9, 2, 19, 2, 19, 9)
            ..lineTo(19, 12),
          filled: false,
        );
        dot(14, 17);
        line(14, 18, 14, 21);
      case Glyph.check:
        shape(
          Path()
            ..moveTo(5, 14)
            ..lineTo(11, 20)
            ..lineTo(23, 8),
          filled: false,
        );
      case Glyph.chevron:
        shape(
          Path()
            ..moveTo(10, 6)
            ..lineTo(18, 14)
            ..lineTo(10, 22),
          filled: false,
        );
    }
  }

  Path _star(double x, double y, double radius) {
    final path = Path();
    for (var index = 0; index < 10; index++) {
      final angle = index * math.pi / 5 - math.pi / 2;
      final distance = index.isEven ? radius : radius * .46;
      final point = Offset(
        x + math.cos(angle) * distance,
        y + math.sin(angle) * distance,
      );
      if (index == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    return path..close();
  }

  @override
  bool shouldRepaint(_GlyphPainter oldDelegate) =>
      glyph != oldDelegate.glyph || color != oldDelegate.color;
}

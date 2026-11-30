import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../ui/waste_artwork.dart';

import '../theme/game_theme.dart';
import '../ui/outpost_style.dart';
import 'quiz_question.dart';

const labDark = OutpostColors.ink;
const labPanel = OutpostColors.panel;
const labLine = OutpostColors.divider;
const labAccent = OutpostColors.lime;
const labGold = Color(0xFFFFD39A);
const labCool = Color(0xFFABC8FA);
const labWrong = Color(0xFFFFB2A4);

IconData quizIcon(QuizKind kind) => switch (kind) {
  QuizKind.visual => Icons.biotech_rounded,
  QuizKind.material => Icons.layers_outlined,
  QuizKind.truth => Icons.fact_check_outlined,
  QuizKind.scenario => Icons.travel_explore_rounded,
  QuizKind.matching => Icons.hub_outlined,
  QuizKind.sequence => Icons.view_timeline_outlined,
};

BoxDecoration labSurface(BuildContext context, {Color edge = labLine}) =>
    outpostGlass(context, radius: 17, edge: edge);

class LabArt extends StatelessWidget {
  const LabArt(
    this.asset, {
    this.shade = .82,
    this.alignment = Alignment.center,
    super.key,
  });
  final String asset;
  final double shade;
  final Alignment alignment;
  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const ColoredBox(color: labPanel),
      Image(
        image: wasteArtworkProvider(asset),
        fit: BoxFit.cover,
        alignment: alignment,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => const ColoredBox(color: labPanel),
      ),
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0x06061D26),
              labDark.withValues(alpha: shade),
            ],
            stops: const [.10, 1],
          ),
        ),
      ),
    ],
  );
}

class LabAction extends StatelessWidget {
  const LabAction(
    this.label, {
    required this.onPress,
    this.icon = Icons.arrow_forward_rounded,
    super.key,
  });
  final String label;
  final VoidCallback? onPress;
  final IconData icon;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: outpostActionSurface(enabled: onPress != null),
    child: FilledButton.icon(
      onPressed: onPress,
      icon: Icon(icon, size: 19),
      label: Text(label, textAlign: TextAlign.center),
      style: FilledButton.styleFrom(
        backgroundColor: Colors.transparent,
        foregroundColor: OutpostColors.actionText,
        disabledBackgroundColor: Colors.transparent,
        disabledForegroundColor: OutpostColors.mist,
        minimumSize: const Size(48, 50),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        textStyle: GameType.text(15, weight: 850).copyWith(
          fontStyle: FontStyle.italic,
          shadows: const [
            Shadow(
              color: Color(0xcd062a00),
              blurRadius: 4,
              offset: Offset(0, 1),
            ),
          ],
        ),
        shape: const StadiumBorder(),
      ),
    ),
  );
}

class LabDial extends CustomPainter {
  const LabDial();
  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.shortestSide * .46;
    final center = size.center(Offset.zero);
    final fill = Paint()
      ..shader = const RadialGradient(
        colors: [Color(0xce316678), Color(0x95122f39), Color(0x50061d26)],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, fill);
    final rim = Paint()
      ..color = const Color(0xb5cde1df)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawCircle(center, radius, rim);
    rim.color = const Color(0x4dcde1df);
    canvas.drawCircle(center, radius * .82, rim);
    for (var mark = 0; mark < 32; mark++) {
      final angle = mark * math.pi / 16;
      final axis = Offset(math.cos(angle), math.sin(angle));
      rim.color = mark % 4 == 0 ? labGold : const Color(0x8388adad);
      canvas.drawLine(
        center + axis * (radius * .91),
        center + axis * (radius * .98),
        rim,
      );
    }
  }

  @override
  bool shouldRepaint(LabDial oldDelegate) => false;
}

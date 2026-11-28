import 'package:flutter/material.dart';

import '../theme/game_theme.dart';

TextStyle outpostLabel(double size, {Color color = OutpostColors.mist}) =>
    GameType.text(size, weight: 770, color: color, spacing: .75, height: 1.1);

AppBar outpostAppBar(
  BuildContext context, {
  required String title,
  Widget? leading,
  List<Widget>? actions,
}) {
  final contrast = MediaQuery.highContrastOf(context);
  return AppBar(
    title: OutpostTitle(title, size: 22, maxLines: 2),
    leading: leading,
    actions: actions,
    titleSpacing: 4,
    toolbarHeight: MediaQuery.textScalerOf(context).scale(58).clamp(58.0, 96.0),
    elevation: 0,
    scrolledUnderElevation: 0,
    backgroundColor: OutpostColors.ink,
    foregroundColor: OutpostColors.cream,
    flexibleSpace: DecoratedBox(
      decoration: BoxDecoration(
        gradient: contrast
            ? null
            : const LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [OutpostColors.panel, OutpostColors.ink],
              ),
        border: Border(
          bottom: BorderSide(
            color: contrast ? OutpostColors.mist : OutpostColors.divider,
          ),
        ),
      ),
    ),
  );
}

BoxDecoration outpostActionSurface({required bool enabled}) => BoxDecoration(
  color: enabled ? null : const Color(0xff223738),
  gradient: enabled ? OutpostColors.action : null,
  borderRadius: BorderRadius.circular(26),
  border: Border.all(
    color: enabled ? const Color(0xffd7f26d) : const Color(0xff5b7565),
    width: 1.45,
  ),
  boxShadow: enabled
      ? const [
          BoxShadow(
            color: Color(0x426ca621),
            blurRadius: 13,
            offset: Offset(0, 4),
          ),
        ]
      : null,
);

BoxDecoration outpostGlass(
  BuildContext context, {
  double radius = 15,
  Color? edge,
  bool selected = false,
}) {
  final contrast = MediaQuery.highContrastOf(context);
  return BoxDecoration(
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(
      color: selected
          ? OutpostColors.lime
          : contrast
          ? OutpostColors.mist
          : edge ?? const Color(0xff6d9394),
      width: selected || contrast ? 1.4 : 1,
    ),
    gradient: LinearGradient(
      begin: Alignment.topRight,
      end: Alignment.bottomLeft,
      colors: selected
          ? const [Color(0xff365923), Color(0xff173b27)]
          : contrast
          ? const [Color(0xff0b2932), Color(0xff041a21)]
          : const [
              OutpostColors.glassLight,
              OutpostColors.panel,
              OutpostColors.glassDark,
            ],
      stops: selected || contrast ? null : const [0, .46, 1],
    ),
  );
}

class OutpostTitle extends StatelessWidget {
  const OutpostTitle(
    this.title, {
    this.size = 30,
    this.maxLines,
    this.textAlign,
    super.key,
  });

  final String title;
  final double size;
  final int? maxLines;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final split = title.lastIndexOf(' ') + 1;
    return Semantics(
      header: true,
      child: Text.rich(
        maxLines: maxLines,
        textAlign: textAlign,
        overflow: maxLines == null ? null : TextOverflow.ellipsis,
        TextSpan(
          text: title.substring(0, split),
          children: [
            TextSpan(
              text: title.substring(split),
              style: const TextStyle(color: OutpostColors.lime),
            ),
          ],
        ),
        style:
            GameType.text(
              size,
              weight: 880,
              color: OutpostColors.cream,
              height: 1.03,
              spacing: -.55,
            ).copyWith(
              fontStyle: FontStyle.italic,
              shadows: const [
                Shadow(
                  color: Color(0xbb001015),
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
      ),
    );
  }
}

class OutpostBackdrop extends StatelessWidget {
  const OutpostBackdrop({required this.child, super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: OutpostColors.ink,
    child: Stack(
      fit: StackFit.expand,
      children: [
        if (!MediaQuery.highContrastOf(context))
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 420,
            child: RepaintBoundary(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    GameAssets.welcomeScene,
                    fit: BoxFit.cover,
                    alignment: const Alignment(0, -.14),
                    excludeFromSemantics: true,
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xee061d26),
                          Color(0xc6061d26),
                          OutpostColors.ink,
                        ],
                        stops: [0, .36, 1],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        Material(type: MaterialType.transparency, child: child),
      ],
    ),
  );
}

class _CutCorners extends CustomClipper<Path> {
  const _CutCorners();

  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    return Path()
      ..moveTo(28, 0)
      ..lineTo(w - 27, 0)
      ..quadraticBezierTo(w - 23, 0, w - 19, 4)
      ..lineTo(w - 3, 21)
      ..quadraticBezierTo(w, 24, w, 30)
      ..lineTo(w, h - 26)
      ..quadraticBezierTo(w, h - 22, w - 4, h - 18)
      ..lineTo(w - 19, h - 4)
      ..quadraticBezierTo(w - 23, h, w - 28, h)
      ..lineTo(28, h)
      ..quadraticBezierTo(24, h, 19, h - 4)
      ..lineTo(4, h - 18)
      ..quadraticBezierTo(0, h - 22, 0, h - 28)
      ..lineTo(0, 29)
      ..quadraticBezierTo(0, 24, 3, 21)
      ..lineTo(19, 4)
      ..quadraticBezierTo(23, 0, 28, 0)
      ..close();
  }

  @override
  bool shouldReclip(covariant _CutCorners oldClipper) => false;
}

class OutpostFrame extends StatelessWidget {
  const OutpostFrame({
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 19, 20, 17),
    this.accent = true,
    super.key,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool accent;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.passthrough,
    clipBehavior: Clip.none,
    children: [
      DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          boxShadow: const [
            BoxShadow(
              color: Color(0xa902151b),
              offset: Offset(0, 14),
              blurRadius: 32,
            ),
          ],
        ),
        child: ClipPath(
          clipper: const _CutCorners(),
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xfff8edb1),
                  Color(0xff7fb5ae),
                  Color(0xff254e57),
                  Color(0xffa0d4cc),
                  Color(0xffbd9c5d),
                ],
                stops: [0, .17, .46, .80, 1],
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: ClipPath(
                clipper: const _CutCorners(),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: MediaQuery.highContrastOf(context)
                          ? const [Color(0xff0b2932), Color(0xff041a21)]
                          : const [
                              Color(0xfb1d4954),
                              Color(0xf7072833),
                              Color(0xfd05212b),
                              Color(0xf5113b45),
                            ],
                    ),
                  ),
                  child: Padding(padding: padding, child: child),
                ),
              ),
            ),
          ),
        ),
      ),
      if (accent)
        const Positioned(
          left: -6,
          top: -6,
          child: IgnorePointer(
            child: CustomPaint(size: Size(57, 46), painter: _Leaves()),
          ),
        ),
    ],
  );
}

class _Leaves extends CustomPainter {
  const _Leaves();

  @override
  void paint(Canvas canvas, Size size) {
    void leaf(Offset base, Offset tip, Offset bend, double width) {
      final a = base + bend * .46;
      final b = tip - bend * .64;
      final path = Path()
        ..moveTo(base.dx, base.dy)
        ..cubicTo(
          a.dx - width,
          a.dy - width,
          b.dx - width,
          b.dy - width,
          tip.dx,
          tip.dy,
        )
        ..cubicTo(
          b.dx + width,
          b.dy + width,
          a.dx + width,
          a.dy + width,
          base.dx,
          base.dy,
        )
        ..close();
      canvas.drawShadow(path, const Color(0xaa051a03), 4, false);
      canvas.drawPath(
        path,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xffecfb81), Color(0xff80b719), Color(0xff255405)],
          ).createShader(path.getBounds()),
      );
      canvas.drawLine(
        base,
        tip,
        Paint()
          ..color = const Color(0x65eff689)
          ..strokeWidth = .7,
      );
    }

    leaf(const Offset(11, 37), const Offset(56, 4), const Offset(18, -15), 10);
    leaf(const Offset(15, 36), const Offset(2, 16), const Offset(-8, -5), 7);
    leaf(const Offset(14, 35), const Offset(41, 27), const Offset(13, -6), 7);
  }

  @override
  bool shouldRepaint(covariant _Leaves oldDelegate) => false;
}

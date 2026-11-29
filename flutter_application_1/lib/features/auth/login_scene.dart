part of '../../main.dart';

const _loginForest = Color(0xFF092D23);
const _loginGreen = Color(0xFF076C49);
const _loginLime = Color(0xFFA8F000);
const _loginLine = Color(0xFF9AC4B1);

class _LoginScene extends StatelessWidget {
  const _LoginScene({required this.reducedMotion, required this.form});
  final bool reducedMotion;
  final Widget Function(bool compact) form;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _loginForest,
    body: LayoutBuilder(
      builder: (context, bounds) {
        final width = bounds.maxWidth;
        final height = bounds.maxHeight;
        final desktop = width >= 1040;
        final compact = !desktop || height < 850;
        final still = reducedMotion || MediaQuery.disableAnimationsOf(context);
        return Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/expedition/public/lagoon-panorama.webp',
              fit: BoxFit.cover,
              alignment: desktop ? Alignment.center : const Alignment(.42, 0),
              excludeFromSemantics: true,
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: desktop
                      ? const [
                          Color(0x19003428),
                          Colors.transparent,
                          Color(0x6E003B2D),
                        ]
                      : const [
                          Color(0x18062D24),
                          Color(0x68062D24),
                          Color(0xBC062D24),
                        ],
                  stops: const [0, .36, 1],
                ),
              ),
            ),
            if (desktop) ...[
              const Positioned.fill(
                child: CustomPaint(painter: _LoginLandscapeFrame()),
              ),
              Positioned(
                left: width * .18,
                bottom: height * .065,
                child: _LoginMascot(
                  maxWidth: width * .334,
                  maxHeight: height * .84,
                  reducedMotion: still,
                ),
              ),
              Positioned(
                left: width * .05,
                bottom: height * .139,
                width: width * .153,
                child: _LoginInvitation(size: (width * .033).clamp(35.0, 66.0)),
              ),
              Positioned(
                left: width * .101,
                top: height * .027,
                child: _LoginBrand(width: (width * .124).clamp(131.0, 208.0)),
              ),
            ],
            SafeArea(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: desktop ? 0 : 16,
                  vertical: desktop ? 22 : 14,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: math.max(0, height - (desktop ? 44 : 28)),
                  ),
                  child: Align(
                    alignment: desktop
                        ? const Alignment(.61, 0)
                        : Alignment.center,
                    child: SizedBox(
                      width: desktop ? (width * .378).clamp(415.0, 665.0) : 530,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (!desktop)
                            SizedBox(
                              height: width < 540 ? 115 : 158,
                              child: Stack(
                                children: [
                                  const Positioned(
                                    left: 2,
                                    top: 3,
                                    child: _LoginBrand(width: 124),
                                  ),
                                  Positioned(
                                    right: 0,
                                    bottom: -14,
                                    child: _LoginMascot(
                                      maxWidth: 130,
                                      maxHeight: width < 540 ? 130 : 160,
                                      reducedMotion: still,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          _LoginGlass(
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: desktop ? height * .756 : 0,
                              ),
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(
                                  desktop
                                      ? (width * .035).clamp(28.0, 59.0)
                                      : 22,
                                  compact ? 20 : 25,
                                  desktop
                                      ? (width * .035).clamp(28.0, 59.0)
                                      : 22,
                                  compact ? 22 : 30,
                                ),
                                child: form(compact),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _LoginMascot extends StatelessWidget {
  const _LoginMascot({
    required this.maxWidth,
    required this.maxHeight,
    required this.reducedMotion,
  });
  final double maxWidth, maxHeight;
  final bool reducedMotion;

  @override
  Widget build(BuildContext context) {
    final width = math.min(maxWidth, maxHeight * 980 / 1220);
    return SizedBox(
      width: width,
      height: width * 1220 / 980,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Positioned(
            bottom: 0,
            left: width * .13,
            right: width * .06,
            height: width * .15,
            child: const DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [Color(0x9401261B), Colors.transparent],
                ),
              ),
            ),
          ),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: reducedMotion ? 0 : 8, end: 0),
            duration: reducedMotion
                ? Duration.zero
                : const Duration(milliseconds: 630),
            curve: Curves.easeOutCubic,
            builder: (context, offset, child) =>
                Transform.translate(offset: Offset(0, offset), child: child),
            child: TurtleExplorerMascot(
              key: const ValueKey('login-mascot'),
              size: width,
              reducedMotion: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _LoginBrand extends StatelessWidget {
  const _LoginBrand({required this.width});
  final double width;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/expedition/public/logo.webp',
    width: width,
    height: width * .455,
    fit: BoxFit.contain,
    semanticLabel: 'EcoSort',
  );
}

class _LoginInvitation extends StatelessWidget {
  const _LoginInvitation({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        Transform(
          transform: Matrix4.skewX(-.24),
          child: Row(
            spacing: 5,
            children: [
              for (var i = 0; i < 3; i++)
                const SizedBox(
                  width: 7,
                  height: 14,
                  child: ColoredBox(color: _loginLime),
                ),
            ],
          ),
        ),
        Text.rich(
          const TextSpan(
            children: [
              TextSpan(text: 'Explore.\nLearn.\n'),
              TextSpan(
                text: 'Protect.',
                style: TextStyle(color: _loginLime),
              ),
            ],
          ),
          style: _publicType(
            size,
            color: Colors.white,
            weight: FontWeight.w800,
            height: .98,
            spacing: -2,
          ),
        ),
        Text(
          'Waste segregation through an exciting educational gaming adventure.',
          style: _publicType(
            (size * .38).clamp(15.0, 23.0),
            color: Colors.white,
            height: 1.26,
          ),
        ),
        const SizedBox(
          width: 54,
          height: 4,
          child: ColoredBox(color: _loginLime),
        ),
      ],
    ),
  );
}

class _LoginGlass extends StatelessWidget {
  const _LoginGlass({required this.child});
  final Widget child;
  static const _curve = BorderRadius.all(Radius.circular(32));

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      borderRadius: _curve,
      boxShadow: [
        BoxShadow(
          color: Color(0x4A052C24),
          offset: Offset(0, 18),
          blurRadius: 42,
        ),
        BoxShadow(color: Color(0x464EE278), blurRadius: 20),
      ],
    ),
    child: ClipRRect(
      borderRadius: _curve,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: _curve,
            border: Border.all(color: const Color(0xE0F2FFCD), width: 1.5),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFAFCFFFD), Color(0xF0EAF9F1), Color(0xEBD8F3E3)],
            ),
          ),
          child: child,
        ),
      ),
    ),
  );
}

class _LoginLandscapeFrame extends CustomPainter {
  const _LoginLandscapeFrame();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-1, .59),
          radius: .54,
          colors: [Color(0xE002281F), Color(0x7B05382D), Colors.transparent],
          stops: [0, .52, 1],
        ).createShader(bounds),
    );

    final upper = Path()
      ..moveTo(0, h * .22)
      ..cubicTo(w * .11, h * .05, w * .22, h * .25, w * .40, 0);
    final topFill = Path.from(upper)
      ..lineTo(0, 0)
      ..close();
    canvas.drawPath(
      topFill,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xEE062D24), Color(0x99064B38), Color(0x3A064B38)],
          stops: [0, .31, .58],
        ).createShader(bounds),
    );

    final lower = Path()
      ..moveTo(w * .56, h)
      ..cubicTo(w * .71, h * .87, w * .87, h * .96, w, h * .80);
    final lowerFill = Path.from(lower)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(
      lowerFill,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, Color(0xB8064B38)],
        ).createShader(bounds),
    );

    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..shader = const LinearGradient(
        colors: [Color(0x00A8F000), Color(0xAABBF339), Color(0x68A8F000)],
        stops: [0, .40, 1],
      ).createShader(bounds);
    canvas.drawPath(upper, edge);
    canvas.drawPath(lower, edge);
  }

  @override
  bool shouldRepaint(covariant _LoginLandscapeFrame oldDelegate) => false;
}

part of '../../main.dart';

const _publicPaper = Color(0xFFF7FAF8);
const _publicMint = Color(0xFFE8F3ED);
const _publicInk = Color(0xFF10382B);
const _publicMuted = Color(0xFF4F695D);
const _publicLine = Color(0xFFD6E4DD);
const _publicLime = Color(0xFFB4EF32);
const _publicGreen = Color(0xFF52890B);
const _publicMaxWidth = 1640.0;
const _publicHeaderHeight = 72.0;

TextStyle _publicType(
  double size, {
  Color color = _publicInk,
  FontWeight weight = FontWeight.w500,
  double? spacing,
  double? height,
}) => TextStyle(
  fontFamily: 'Outfit',
  fontSize: size,
  color: color,
  fontWeight: weight,
  letterSpacing: spacing,
  height: height,
);

class _PublicAction extends StatelessWidget {
  const _PublicAction({
    super.key,
    this.id,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.primary = false,
    this.lime = false,
    this.compact = false,
  });
  final String? id;
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool primary, lime, compact;

  @override
  Widget build(BuildContext context) => Semantics(
    identifier: id,
    child: OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: compact ? 16 : 19),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        backgroundColor: primary
            ? _publicInk
            : lime
            ? _publicLime
            : Colors.white,
        foregroundColor: primary ? Colors.white : _publicInk,
        side: BorderSide(
          color: primary
              ? _publicInk
              : lime
              ? _publicLime
              : _publicLine,
        ),
        minimumSize: Size(0, compact ? 41 : 53),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 14 : 21,
          vertical: compact ? 9 : 12,
        ),
        shape: const StadiumBorder(),
        textStyle: _publicType(compact ? 14 : 16, weight: FontWeight.w600),
        animationDuration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 170),
      ),
    ),
  );
}

class _PublicFrame extends StatelessWidget {
  const _PublicFrame({
    super.key,
    required this.child,
    required this.minimum,
    this.color = _publicPaper,
    this.verticalPadding,
  });
  final Widget child;
  final double minimum;
  final Color color;
  final double? verticalPadding;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final desktop = bounds.maxWidth >= 1000;
      return ColoredBox(
        color: color,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: minimum),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: desktop
                  ? 48
                  : bounds.maxWidth >= 580
                  ? 28
                  : 17,
              vertical: verticalPadding ?? (desktop ? 49 : 41),
            ),
            child: Align(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: _publicMaxWidth - 96,
                ),
                child: SizedBox(width: double.infinity, child: child),
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _PublicEyebrow extends StatelessWidget {
  const _PublicEyebrow(this.label, {this.light = false});
  final String label;
  final bool light;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 10,
    children: [
      Transform.rotate(
        angle: .38,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 3,
          children: [
            for (var i = 0; i < 3; i++)
              const SizedBox(
                width: 4,
                height: 13,
                child: ColoredBox(color: _publicLime),
              ),
          ],
        ),
      ),
      Flexible(
        child: Text(
          label,
          style: _publicType(
            12,
            color: light ? const Color(0xFFDDFA9A) : _publicInk,
            weight: FontWeight.w700,
            spacing: 2,
          ),
        ),
      ),
    ],
  );
}

class _PublicHeading extends StatelessWidget {
  const _PublicHeading({
    required this.title,
    required this.eyebrow,
    this.detail,
    this.light = false,
    this.maxSize = 66,
  });
  final String title, eyebrow;
  final String? detail;
  final bool light;
  final double maxSize;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final size = (width * .039).clamp(33.0, maxSize);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        _PublicEyebrow(eyebrow, light: light),
        Semantics(
          header: true,
          child: Text(
            title,
            style: _publicType(
              size,
              color: light ? Colors.white : _publicInk,
              weight: FontWeight.w800,
              height: 1.01,
              spacing: -size * .038,
            ),
          ),
        ),
        if (detail case final copy?)
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 625),
            child: Text(
              copy,
              style: _publicType(
                width < 550 ? 16 : 18,
                color: light ? const Color(0xFFD1E8DC) : _publicMuted,
                height: 1.42,
              ),
            ),
          ),
      ],
    );
  }
}

class _PublicHero extends StatelessWidget {
  const _PublicHero({
    super.key,
    required this.height,
    required this.lagoonScale,
    required this.reducedMotion,
    required this.download,
    required this.explore,
    required this.preview,
    this.introduction,
  });
  final double height;
  final Animation<double> lagoonScale;
  final bool reducedMotion;
  final VoidCallback download, explore, preview;
  final String? introduction;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final width = bounds.maxWidth;
      final desktop = width >= 1000;
      final scaled = MediaQuery.textScalerOf(context).scale(18) / 18;
      return DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white,
              _publicPaper,
              Color(0xFFE8F5EC),
              Color(0xFFCDE9DC),
            ],
            stops: [0, .40, .73, 1],
          ),
        ),
        child: desktop
            ? _desktop(width, math.max(height, 580 * scaled))
            : _compact(width),
      );
    },
  );

  Widget _desktop(double width, double stage) {
    final mascotWidth = math.min(width * .375, stage * .725);
    final contentInset = math.max(40.0, width * .090);
    final copyWidth = (width - mascotWidth) / 2 - contentInset - 8;
    return SizedBox(
      key: const ValueKey('public-hero-stage'),
      height: stage,
      width: width,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Positioned(
            left: width * .516,
            right: 0,
            top: stage * .12,
            bottom: 0,
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (bounds) => const LinearGradient(
                colors: [Colors.transparent, Colors.white, Colors.white],
                stops: [0, .38, 1],
              ).createShader(bounds),
              child: ClipPath(
                clipper: const _PublicShoreClipper(),
                child: _lagoon(alignment: const Alignment(.3, -.29)),
              ),
            ),
          ),
          Positioned(
            top: stage * .073,
            left: contentInset,
            right: 25,
            child: const _PublicEyebrow('THE ECO ADVENTURE STARTS HERE'),
          ),
          Positioned(
            left: width * .081,
            right: width * .072,
            top: stage * .148,
            height: stage * .267,
            child: const ExcludeSemantics(child: _HeroWordmark()),
          ),
          Positioned(
            bottom: -stage * .058,
            left: (width - mascotWidth) / 2,
            width: mascotWidth,
            height: mascotWidth * 1220 / 980,
            child: TurtleExplorerMascot(
              key: const ValueKey('public-hero-mascot'),
              size: mascotWidth,
              reducedMotion: reducedMotion,
            ),
          ),
          Positioned(
            left: contentInset,
            width: math.max(copyWidth, width * .247),
            bottom: stage * .105,
            child: _copy(
              (width * .034).clamp(34, 67).toDouble(),
              compact: false,
            ),
          ),
        ],
      ),
    );
  }

  Widget _compact(double width) {
    final gutter = width >= 580 ? 28.0 : 17.0;
    final stage = (width * .72).clamp(265.0, 480.0);
    final figure = math.min(width * .61, stage * .76);
    return Padding(
      padding: EdgeInsets.fromLTRB(gutter, 25, gutter, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 18,
        children: [
          const _PublicEyebrow('THE ECO ADVENTURE STARTS HERE'),
          _copy(
            ((width - 2 * gutter) * .129).clamp(41, 74).toDouble(),
            compact: true,
          ),
          SizedBox(
            height: stage,
            child: Stack(
              children: [
                Positioned.fill(
                  top: 26,
                  left: width * .10,
                  child: ClipPath(
                    clipper: const _PublicShoreClipper(),
                    child: _lagoon(alignment: const Alignment(.5, -.28)),
                  ),
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: 75,
                  child: ExcludeSemantics(child: _HeroWordmark()),
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: TurtleExplorerMascot(
                    key: const ValueKey('public-hero-mascot'),
                    size: figure,
                    reducedMotion: reducedMotion,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _lagoon({required Alignment alignment}) => RepaintBoundary(
    child: ScaleTransition(
      key: const ValueKey('lagoon-background-motion'),
      scale: lagoonScale,
      child: Image.asset(
        'assets/expedition/lagoon.jpg',
        fit: BoxFit.cover,
        alignment: alignment,
        excludeFromSemantics: true,
      ),
    ),
  );

  Widget _copy(double size, {required bool compact}) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: compact ? 14 : 13,
    children: [
      Semantics(
        header: true,
        child: Text.rich(
          const TextSpan(
            children: [
              TextSpan(text: 'Explore.\nLearn. '),
              TextSpan(
                text: 'Protect.',
                style: TextStyle(color: Color(0xFF168A55)),
              ),
            ],
          ),
          key: const ValueKey('public-hero-headline'),
          style: _publicType(
            size,
            weight: FontWeight.w900,
            spacing: -size * .047,
            height: .98,
          ),
        ),
      ),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Text(
          introduction ?? 'Master waste segregation through an exciting educational gaming adventure.',
          style: _publicType(
            compact ? 17 : 19,
            color: _publicMuted,
            height: 1.37,
          ),
        ),
      ),
      Wrap(
        spacing: 10,
        runSpacing: 8,
        children: [
          _PublicAction(
            key: const ValueKey('hero-download-button'),
            id: 'public-hero-download',
            label: 'Download EcoSort',
            icon: Icons.download_rounded,
            primary: true,
            onPressed: download,
            compact: !compact,
          ),
          _PublicAction(
            key: const ValueKey('hero-explore-games-button'),
            id: 'public-explore-games',
            label: 'Explore Games',
            icon: Icons.sports_esports_outlined,
            onPressed: explore,
            compact: !compact,
          ),
        ],
      ),
      Semantics(
        identifier: 'public-hero-preview',
        child: TextButton.icon(
          onPressed: preview,
          style: TextButton.styleFrom(
            foregroundColor: _publicInk,
            padding: const EdgeInsets.only(right: 10),
          ),
          icon: const Icon(Icons.play_circle_outline_rounded, size: 19),
          label: const Text('Watch Gameplay Preview'),
        ),
      ),
    ],
  );
}

class _HeroWordmark extends StatelessWidget {
  const _HeroWordmark();

  @override
  Widget build(BuildContext context) => Row(
    key: const ValueKey('public-hero-wordmark'),
    children: [
      Expanded(
        flex: 45,
        child: _word('ECO', const Color(0xFF103D2E), Alignment.centerLeft),
      ),
      const Spacer(flex: 22),
      Expanded(
        flex: 50,
        child: _word('SORT', const Color(0xFF8EC81B), Alignment.centerRight),
      ),
    ],
  );

  Widget _word(String text, Color color, Alignment alignment) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 13),
    child: FittedBox(
      fit: BoxFit.contain,
      alignment: alignment,
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.skewX(-.17),
        child: Text(
          text,
          maxLines: 1,
          style: _publicType(
            250,
            color: color,
            weight: FontWeight.w900,
            spacing: -12,
            height: .91,
          ),
        ),
      ),
    ),
  );
}

class _PublicShoreClipper extends CustomClipper<Path> {
  const _PublicShoreClipper();

  @override
  Path getClip(Size size) {
    final w = size.width, h = size.height;
    return Path()
      ..moveTo(0, h * .68)
      ..cubicTo(w * .22, h * .53, w * .15, h * .25, w * .51, h * .24)
      ..cubicTo(w * .76, h * .24, w * .87, h * .115, w, h * .01)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
  }

  @override
  bool shouldReclip(covariant _PublicShoreClipper oldClipper) => false;
}

class _PublicHeroPanel extends StatelessWidget {
  const _PublicHeroPanel({required this.onAbout});
  final VoidCallback onAbout;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 23, vertical: 17),
    decoration: BoxDecoration(
      color: const Color(0xECFFFFFF),
      border: Border.all(color: const Color(0xFFF3FCF6)),
      borderRadius: BorderRadius.circular(31),
      boxShadow: const [
        BoxShadow(
          color: Color(0x10205A39),
          blurRadius: 30,
          offset: Offset(0, 9),
        ),
      ],
    ),
    child: LayoutBuilder(
      builder: (context, bounds) {
        final brand = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 2,
          children: [
            Text(
              'EcoSort',
              style: _publicType(32, weight: FontWeight.w800, spacing: -1.1),
            ),
            Text(
              'ENVIRONMENTAL EDUCATIONAL GAME',
              style: _publicType(10, weight: FontWeight.w700, spacing: 1.65),
            ),
          ],
        );
        final summary = Row(
          spacing: 12,
          children: [
            const CircleAvatar(
              backgroundColor: _publicMint,
              foregroundColor: _publicGreen,
              radius: 23,
              child: Icon(Icons.recycling_rounded, size: 23),
            ),
            Expanded(
              child: Text(
                'A gamified platform that turns waste segregation into an exciting and meaningful learning adventure.',
                style: _publicType(16, color: _publicMuted, height: 1.34),
              ),
            ),
          ],
        );
        final next = Semantics(
          identifier: 'public-hero-about',
          child: IconButton.filled(
            tooltip: 'Go to About EcoSort',
            style: IconButton.styleFrom(
              backgroundColor: _publicInk,
              foregroundColor: Colors.white,
              minimumSize: const Size.square(51),
            ),
            icon: const Icon(Icons.arrow_downward_rounded),
            onPressed: onAbout,
          ),
        );
        if (bounds.maxWidth >= 730) {
          return Row(
            spacing: 30,
            children: [
              Expanded(flex: 2, child: brand),
              const SizedBox(
                height: 52,
                child: VerticalDivider(color: _publicLine, width: 1),
              ),
              Expanded(flex: 4, child: summary),
              next,
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 13,
          children: [
            Row(
              spacing: 12,
              children: [
                Expanded(child: brand),
                next,
              ],
            ),
            summary,
          ],
        );
      },
    ),
  );
}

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

class _PublicHero extends StatefulWidget {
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
  State<_PublicHero> createState() => _PublicHeroState();
}

class _PublicHeroState extends State<_PublicHero>
    with TickerProviderStateMixin {
  static const _handoff = .64;
  late final _move = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..addListener(_switchToVideo);
  late final _rejoin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );
  late final _videoOpacity = _move.drive(
    Tween(begin: .45, end: 1.0).chain(
      CurveTween(curve: const Interval(_handoff, .82, curve: Curves.easeOut)),
    ),
  );
  HeroVideo? _video;
  Timer? _hold;
  bool _opening = false;
  bool _videoVisible = false;

  @override
  void initState() {
    super.initState();
    _prepareVideo();
  }

  @override
  void didUpdateWidget(covariant _PublicHero oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reducedMotion == oldWidget.reducedMotion) return;
    _resetComposition();
    _prepareVideo();
  }

  void _prepareVideo() {
    if (widget.reducedMotion || !HeroVideo.supported) return;
    late final HeroVideo video;
    video = HeroVideo(
      onFailure: () => _videoFailed(video),
      onThumbsUp: () {
        if (mounted && _video == video && _videoVisible) _rejoin.forward();
      },
    );
    _video = video;
    unawaited(_waitToOpen(video));
  }

  Future<void> _waitToOpen(HeroVideo video) async {
    final ready = await video.ready;
    if (!mounted || _video != video) return;
    if (!ready) {
      _videoFailed(video);
      return;
    }
    _hold = Timer(const Duration(milliseconds: 1500), () {
      if (!mounted || _video != video) return;
      setState(() => _opening = true);
      _move.forward();
    });
  }

  void _switchToVideo() {
    final video = _video;
    if (video == null || _videoVisible || _move.value < _handoff) return;
    setState(() => _videoVisible = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _video == video) {
        video.reveal();
        unawaited(_play(video));
      }
    });
  }

  Future<void> _play(HeroVideo video) async {
    if (!await video.play()) _videoFailed(video);
  }

  void _videoFailed(HeroVideo video) {
    if (!mounted || _video != video) return;
    final centered = _videoVisible;
    setState(() {
      _hold?.cancel();
      _video = null;
      _videoVisible = false;
      if (!centered) {
        _opening = false;
        _move.reset();
      }
    });
    if (centered) _rejoin.forward();
    video.dispose();
  }

  void _resetComposition() {
    _hold?.cancel();
    final video = _video;
    _video = null;
    _opening = false;
    _videoVisible = false;
    _move.reset();
    _rejoin.reset();
    video?.dispose();
  }

  @override
  void dispose() {
    _hold?.cancel();
    _video?.dispose();
    _move.dispose();
    _rejoin.dispose();
    super.dispose();
  }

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
            ? _desktop(width, math.max(widget.height, 580 * scaled))
            : _compact(width),
      );
    },
  );

  Widget _desktop(double width, double stage) {
    final mascotWidth = math.min(width * .49, stage * .82);
    final contentInset = math.max(40.0, width * .090);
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
            left: contentInset,
            width: width * .475,
            top: stage * .17,
            height: stage * .24,
            child: _wordmark(
              leftTravel: width * .045 - contentInset,
              rightEdge: width * .96 - contentInset,
              finaleCenter: width / 2 - contentInset,
              finaleWidth: width * .80,
              finaleHeightFactor: 1.75,
            ),
          ),
          ..._mascotLayers(
            width: width,
            stage: stage,
            mascotWidth: mascotWidth,
            startCenter: width * .73,
            startBottom: -stage * .058,
            compact: false,
          ),
          Positioned(
            left: contentInset,
            width: width * .31,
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
    final stage = (width * .86).clamp(265.0, 560.0);
    final figure = math.min(width * .74, stage * .80);
    return Padding(
      padding: EdgeInsets.fromLTRB(gutter, 25, gutter, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 18,
        children: [
          const _PublicEyebrow('THE ECO ADVENTURE STARTS HERE'),
          SizedBox(
            height: (width * .16).clamp(46.0, 95.0),
            child: _wordmark(
              leftTravel: 4 - gutter,
              rightEdge: width - gutter - 4,
              finaleCenter: width / 2 - gutter,
              finaleWidth: width - 2 * gutter,
            ),
          ),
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
                ..._mascotLayers(
                  width: width - gutter * 2,
                  stage: stage,
                  mascotWidth: figure,
                  startCenter: (width - gutter * 2) / 2,
                  startBottom: 0,
                  compact: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _wordmark({
    required double leftTravel,
    required double rightEdge,
    required double finaleCenter,
    required double finaleWidth,
    double finaleHeightFactor = 1,
  }) => ExcludeSemantics(
    child: _HeroWordmark(
      separation: _opening ? _move : null,
      reunion: _rejoin,
      leftTravel: leftTravel,
      rightEdge: rightEdge,
      finaleCenter: finaleCenter,
      finaleWidth: finaleWidth,
      finaleHeightFactor: finaleHeightFactor,
    ),
  );

  List<Widget> _mascotLayers({
    required double width,
    required double stage,
    required double mascotWidth,
    required double startCenter,
    required double startBottom,
    required bool compact,
  }) {
    final mascotHeight = mascotWidth * 1220 / 980;
    final videoWidth = math.min(stage * 2.02, width * (compact ? 2.1 : 1.08));
    final videoHeight = videoWidth * 9 / 16;
    final center = width * (compact ? .5 : .505);
    final ground = stage * (compact ? .89 : .90);
    final video = _video;
    const videoCenter = .15;
    const videoGround = .825;
    final raisedPoseHeight = videoHeight * .72;
    final finaleScale = compact
        ? 1.0
        : math.min(1.0, stage * .49 / raisedPoseHeight);
    double settledScale() =>
        1 + (finaleScale - 1) * Curves.easeInOutCubic.transform(_rejoin.value);

    return [
      if (video != null)
        Positioned(
          key: const ValueKey('hero-video-position'),
          left: center - videoWidth * videoCenter,
          top: ground - videoHeight * videoGround,
          width: videoWidth,
          height: videoHeight,
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _rejoin,
              child: FadeTransition(opacity: _videoOpacity, child: video.view),
              builder: (context, child) => Transform.scale(
                alignment: const Alignment(
                  2 * videoCenter - 1,
                  2 * videoGround - 1,
                ),
                scale: settledScale(),
                child: child,
              ),
            ),
          ),
        ),
      if (!_videoVisible)
        Positioned(
          bottom: startBottom,
          left: startCenter - mascotWidth / 2,
          width: mascotWidth,
          height: mascotHeight,
          child: AnimatedBuilder(
            animation: Listenable.merge([_move, _rejoin]),
            child: TurtleExplorerMascot(
              key: const ValueKey('public-hero-mascot'),
              size: mascotWidth,
              reducedMotion: true,
            ),
            builder: (context, child) {
              final time = _move.value;
              if (time == 0) return child!;
              final entry = const Interval(
                0,
                _handoff,
                curve: Curves.easeInOutCubic,
              ).transform(time);
              final targetScale = (.61 * videoHeight / mascotHeight).clamp(
                .47,
                1.0,
              );
              return Transform.translate(
                offset: Offset(
                  (center - startCenter) * entry,
                  (ground - stage + startBottom) * entry,
                ),
                child: Transform.scale(
                  alignment: Alignment.bottomCenter,
                  scale: (1 + (targetScale - 1) * entry) * settledScale(),
                  child: Opacity(
                    opacity: video == null
                        ? 1
                        : 1 -
                              .55 *
                                  const Interval(.52, _handoff).transform(time),
                    child: child,
                  ),
                ),
              );
            },
          ),
        ),
    ];
  }

  Widget _lagoon({required Alignment alignment}) => RepaintBoundary(
    child: ScaleTransition(
      key: const ValueKey('lagoon-background-motion'),
      scale: widget.lagoonScale,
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
          widget.introduction ?? 'Master waste segregation through an exciting educational gaming adventure.',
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
            onPressed: widget.download,
            compact: !compact,
          ),
          _PublicAction(
            key: const ValueKey('hero-explore-games-button'),
            id: 'public-explore-games',
            label: 'Explore Games',
            icon: Icons.sports_esports_outlined,
            onPressed: widget.explore,
            compact: !compact,
          ),
        ],
      ),
      Semantics(
        identifier: 'public-hero-preview',
        child: TextButton.icon(
          onPressed: widget.preview,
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
  const _HeroWordmark({
    required this.separation,
    required this.reunion,
    required this.leftTravel,
    required this.rightEdge,
    required this.finaleCenter,
    required this.finaleWidth,
    required this.finaleHeightFactor,
  });

  static const _key = ValueKey('public-hero-wordmark');
  static const _eco = Color(0xFF103D2E);
  static const _sort = Color(0xFF8EC81B);
  static const _text = TextSpan(
    text: 'ECO',
    children: [
      TextSpan(
        text: 'SORT',
        style: TextStyle(color: _sort),
      ),
    ],
  );
  final Animation<double>? separation;
  final Animation<double> reunion;
  final double leftTravel;
  final double rightEdge;
  final double finaleCenter, finaleWidth, finaleHeightFactor;

  static TextStyle get _style => _publicType(
    250,
    color: _eco,
    weight: FontWeight.w900,
    spacing: -12,
    height: .91,
  );

  @override
  Widget build(BuildContext context) {
    if (separation case final motion?) {
      return CustomPaint(
        key: _key,
        painter: _SeparatingWordmark(
          motion: motion,
          reunion: reunion,
          style: DefaultTextStyle.of(context).style.merge(_style),
          scaler: MediaQuery.textScalerOf(context),
          direction: Directionality.of(context),
          leftTravel: leftTravel,
          rightEdge: rightEdge,
          finaleCenter: finaleCenter,
          finaleWidth: finaleWidth,
          finaleHeightFactor: finaleHeightFactor,
        ),
      );
    }
    return FittedBox(
      key: _key,
      fit: BoxFit.contain,
      alignment: Alignment.centerLeft,
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.skewX(-.17),
        child: Text.rich(_text, maxLines: 1, style: _style),
      ),
    );
  }
}

class _SeparatingWordmark extends CustomPainter {
  _SeparatingWordmark({
    required this.motion,
    required this.reunion,
    required this.style,
    required this.scaler,
    required this.direction,
    required this.leftTravel,
    required this.rightEdge,
    required this.finaleCenter,
    required this.finaleWidth,
    required this.finaleHeightFactor,
  }) : super(repaint: Listenable.merge([motion, reunion]));

  final Animation<double> motion;
  final Animation<double> reunion;
  final TextStyle style;
  final TextScaler scaler;
  final TextDirection direction;
  final double leftTravel, rightEdge;
  final double finaleCenter, finaleWidth, finaleHeightFactor;
  Size? _wordSize;
  double _sortStart = 0;

  TextPainter _layout(TextSpan span) => TextPainter(
    text: span,
    textDirection: direction,
    textScaler: scaler,
    maxLines: 1,
  )..layout();

  void _draw(Canvas canvas, TextSpan text, double x, double y, double scale) {
    final painter = _layout(text);
    canvas.save();
    canvas.translate(x, y);
    canvas.scale(scale);
    canvas.skew(-.17, 0);
    painter.paint(canvas, Offset(0, -painter.height / 2));
    canvas.restore();
    painter.dispose();
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    if (_wordSize == null) {
      final full = _layout(
        TextSpan(style: style, children: [_HeroWordmark._text]),
      );
      _wordSize = full.size;
      _sortStart = full
          .getBoxesForSelection(
            const TextSelection(baseOffset: 3, extentOffset: 7),
          )
          .first
          .left;
      full.dispose();
    }
    final wordSize = _wordSize!;
    final openingScale =
        applyBoxFit(BoxFit.contain, wordSize, size).destination.width /
        wordSize.width;
    final finaleScale = math.min(
      finaleWidth / wordSize.width,
      size.height * finaleHeightFactor / wordSize.height,
    );
    final opening = Curves.easeInOutCubic.transform(motion.value);
    final closing = Curves.easeInOutCubic.transform(reunion.value);
    final scale = openingScale + (finaleScale - openingScale) * closing;
    final finaleLeft = finaleCenter - wordSize.width * finaleScale / 2;
    final y = size.height / 2;
    if (closing == 1) {
      _draw(
        canvas,
        TextSpan(style: style, children: [_HeroWordmark._text]),
        finaleLeft,
        y,
        scale,
      );
      return;
    }
    final rightTravel = math.max(
      0.0,
      rightEdge - wordSize.width * openingScale,
    );
    final ecoLeft = leftTravel * opening;
    final sortLeft = _sortStart * openingScale + rightTravel * opening;
    final finaleSortLeft = finaleLeft + _sortStart * finaleScale;
    _draw(
      canvas,
      TextSpan(text: 'ECO', style: style),
      ecoLeft + (finaleLeft - ecoLeft) * closing,
      y,
      scale,
    );
    _draw(
      canvas,
      TextSpan(
        text: 'SORT',
        style: style.copyWith(color: _HeroWordmark._sort),
      ),
      sortLeft + (finaleSortLeft - sortLeft) * closing,
      y,
      scale,
    );
  }

  @override
  bool shouldRepaint(covariant _SeparatingWordmark oldDelegate) =>
      motion != oldDelegate.motion ||
      reunion != oldDelegate.reunion ||
      style != oldDelegate.style ||
      scaler != oldDelegate.scaler ||
      direction != oldDelegate.direction ||
      leftTravel != oldDelegate.leftTravel ||
      rightEdge != oldDelegate.rightEdge ||
      finaleCenter != oldDelegate.finaleCenter ||
      finaleWidth != oldDelegate.finaleWidth ||
      finaleHeightFactor != oldDelegate.finaleHeightFactor;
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

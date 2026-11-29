part of '../../main.dart';

class TurtleExplorerMascot extends StatefulWidget {
  const TurtleExplorerMascot({
    super.key,
    required this.size,
    this.reducedMotion = false,
  });

  final double size;
  final bool reducedMotion;

  @override
  State<TurtleExplorerMascot> createState() => _TurtleExplorerMascotState();
}

class _TurtleExplorerMascotState extends State<TurtleExplorerMascot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _idle;

  @override
  void initState() {
    super.initState();
    _idle = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );
    _setMotion();
  }

  @override
  void didUpdateWidget(covariant TurtleExplorerMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reducedMotion != widget.reducedMotion) _setMotion();
  }

  void _setMotion() {
    if (widget.reducedMotion) {
      _idle.reset();
    } else {
      _idle.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _idle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _idle,
    child: Image.asset(
      'assets/expedition/public/mascot.webp',
      width: widget.size,
      height: widget.size * 1220 / 980,
      fit: BoxFit.contain,
      alignment: Alignment.bottomCenter,
      semanticLabel: 'EcoSort’s turtle explorer',
    ),
    builder: (context, child) => Transform.translate(
      offset: Offset(0, -6 * Curves.easeInOutSine.transform(_idle.value)),
      child: child,
    ),
  );
}

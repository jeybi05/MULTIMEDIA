part of '../../main.dart';

class TurtleExplorerMascot extends StatefulWidget {
  const TurtleExplorerMascot({
    super.key,
    this.size = 220,
    this.reducedMotion = false,
    this.autoAnimate = true,
    this.showGreeting = true,
  });

  final double size;
  final bool reducedMotion;
  final bool autoAnimate;
  final bool showGreeting;

  @override
  State<TurtleExplorerMascot> createState() => _TurtleExplorerMascotState();
}

class _TurtleExplorerMascotState extends State<TurtleExplorerMascot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  int? _speechIndex;

  static const _greetings = [
    'Aloha, Explorer! I am Shelly, your island field guide!',
    'Catch waste before it reaches the coral reef!',
    'Remember: Clean paper goes to blue, banana peels to green!',
    'Together, we protect marine wildlife one bin at a time!',
    'Restoring Expedition: All systems green!',
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
      value: .5,
    );
    _updateMotion();
  }

  @override
  void didUpdateWidget(covariant TurtleExplorerMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reducedMotion != oldWidget.reducedMotion ||
        widget.autoAnimate != oldWidget.autoAnimate) {
      _updateMotion();
    }
  }

  void _updateMotion() {
    if (widget.autoAnimate && !widget.reducedMotion) {
      _controller.repeat(reverse: true);
    } else {
      _controller.value = .5;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _cycleGreeting() {
    setState(() {
      _speechIndex = ((_speechIndex ?? -1) + 1) % _greetings.length;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: Column(
        children: [
          GestureDetector(
            onTap: widget.showGreeting ? _cycleGreeting : null,
            child: AnimatedBuilder(
              animation: _controller,
              child: Image.asset(
                'assets/expedition/shelly.png',
                width: widget.size,
                height: widget.size * 1.24,
                fit: BoxFit.contain,
                semanticLabel: 'Captain Shelly the Sea Turtle Explorer Mascot',
              ),
              builder: (context, child) {
                final offset = Curves.easeInOutSine.transform(
                  _controller.value,
                );
                return Transform.translate(
                  offset: Offset(0, (offset - .5) * 10),
                  child: child,
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          if (widget.showGreeting)
            OutlinedButton.icon(
              onPressed: _cycleGreeting,
              icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
              label: const Text(
                'Captain Shelly • Official Island Mascot',
                textAlign: TextAlign.center,
              ),
              style: OutlinedButton.styleFrom(
                backgroundColor: _expeditionNavy,
                foregroundColor: _expeditionCream,
                side: const BorderSide(color: Color(0xFF79C4BC)),
                textStyle: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          if ((widget.showGreeting ? _speechIndex : null) case final int index)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Semantics(
                liveRegion: true,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: _expeditionCream,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    child: Text(
                      _greetings[index],
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: _expeditionNavy),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

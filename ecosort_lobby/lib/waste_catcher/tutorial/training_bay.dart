import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../theme/game_theme.dart';
import '../../ui/outpost_style.dart';
import '../gameplay/sorting_arena.dart';
import 'practice_controller.dart';
import 'tutorial_content.dart';

enum BayMode { overview, controls, drill }

class TrainingBay extends StatefulWidget {
  const TrainingBay({
    required this.round,
    required this.mode,
    this.paused = false,
    this.compact = false,
    super.key,
  });

  final PracticeController round;
  final BayMode mode;
  final bool paused;
  final bool compact;

  @override
  State<TrainingBay> createState() => _TrainingBayState();
}

class _TrainingBayState extends State<TrainingBay>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final Ticker _ticker = createTicker(_tick);
  Duration? _previous;
  bool _enabled = true;
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _foreground = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
    widget.round.addListener(_syncTicker);
    _syncTicker();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _enabled = TickerMode.valuesOf(context).enabled;
    _syncTicker();
  }

  @override
  void didUpdateWidget(covariant TrainingBay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.round != widget.round) {
      oldWidget.round.removeListener(_syncTicker);
      widget.round.addListener(_syncTicker);
    }
    _syncTicker();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _syncTicker();
  }

  void _syncTicker() {
    final active =
        _foreground && _enabled && !widget.paused && widget.round.running;
    if (active && !_ticker.isActive) {
      _ticker.start();
    } else if (!active && _ticker.isActive) {
      _ticker.stop();
      _previous = null;
    }
  }

  void _tick(Duration elapsed) {
    final previous = _previous;
    _previous = elapsed;
    if (previous == null) return;
    final delta = elapsed - previous;
    if (widget.round.running) widget.round.advance(delta);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.round.removeListener(_syncTicker);
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, limits) {
      final boardHeight = widget.compact
          ? (limits.maxWidth * .56).clamp(164.0, 210.0)
          : (limits.maxWidth * .82).clamp(226.0, 330.0);
      final interactive = widget.mode != BayMode.overview;
      return Container(
        height: boardHeight,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: GameColors.deep,
          borderRadius: BorderRadius.circular(19),
          border: Border.all(color: const Color(0xFF92704B)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x85071114),
              blurRadius: 19,
              offset: Offset(0, 7),
            ),
          ],
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            SortingArena(
              key: ObjectKey(widget.round),
              board: widget.round.board,
              repaint: widget.round,
              enabled:
                  interactive && !widget.paused && widget.round.result == null,
              training: true,
              guide: widget.mode == BayMode.controls && !widget.round.passed,
              onGrab: (point, rx, ry) => widget.round.grab(point, rx, ry),
              onDrag: widget.round.drag,
              onRelease: widget.round.release,
              onCancel: widget.round.cancel,
            ),
            Positioned(
              top: 9,
              left: 10,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xE90C2A30),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFF856844)),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 4,
                  ),
                  child: Text(
                    widget.paused
                        ? 'DEMO PAUSED'
                        : switch (widget.mode) {
                            BayMode.overview => 'DEPOT DEMO',
                            BayMode.controls => 'TOUCH & DRAG',
                            BayMode.drill => 'TRAINING BAY',
                          },
                    style: outpostLabel(11, color: GameColors.gold),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class WasteItemSprite extends StatelessWidget {
  const WasteItemSprite(this.item, {super.key});
  final TutorialWasteItem item;

  @override
  Widget build(BuildContext context) => Image.asset(
    item.asset,
    fit: BoxFit.contain,
    filterQuality: FilterQuality.medium,
    excludeFromSemantics: true,
  );
}

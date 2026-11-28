import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/lobby_data.dart';
import '../theme/game_theme.dart';
import 'outpost_style.dart';
import 'game_glyph.dart';

class GamePressable extends StatefulWidget {
  const GamePressable({
    required this.onPressed,
    required this.child,
    this.label,
    this.selected = false,
    this.semanticContainer = false,
    super.key,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final String? label;
  final bool selected;
  final bool semanticContainer;

  @override
  State<GamePressable> createState() => _GamePressableState();
}

class _GamePressableState extends State<GamePressable> {
  bool _pressed = false;
  bool _focused = false;

  void _activate() {
    final onPressed = widget.onPressed;
    if (onPressed == null) return;
    HapticFeedback.selectionClick();
    onPressed();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      container: widget.semanticContainer,
      button: true,
      label: widget.label,
      selected: widget.selected ? true : null,
      enabled: enabled,
      onTap: enabled ? _activate : null,
      excludeSemantics: widget.label != null,
      child: FocusableActionDetector(
        enabled: enabled,
        mouseCursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
        onShowFocusHighlight: (value) => setState(() => _focused = value),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) => _activate(),
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
          onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
          onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
          onTap: enabled ? _activate : null,
          child: AnimatedScale(
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 115),
            scale: _pressed && !reduceMotion ? .96 : 1,
            child: Stack(
              alignment: Alignment.center,
              children: [
                widget.child,
                if (_focused)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: GameColors.mint, width: 2),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class IconTile extends StatelessWidget {
  const IconTile(this.glyph, this.tint, {this.size = 42, super.key});

  final Glyph glyph;
  final Color tint;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: tint.withValues(alpha: .12),
      borderRadius: BorderRadius.circular(size * .28),
      border: Border.all(color: tint.withValues(alpha: .34)),
    ),
    child: GameGlyph(glyph, size: size * .56, color: tint),
  );
}

class GameAction extends StatelessWidget {
  const GameAction(
    this.label, {
    required this.onPressed,
    this.tint = GameColors.mint,
    this.glyph = Glyph.arrow,
    this.branded = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color tint;
  final Glyph glyph;
  final bool branded;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final foreground = branded
        ? (enabled ? OutpostColors.actionText : OutpostColors.mist)
        : GameColors.deep;
    return GamePressable(
      label: label,
      onPressed: onPressed,
      semanticContainer: branded,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: branded
            ? outpostActionSurface(enabled: enabled)
            : BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color.lerp(tint, Colors.white, .28)!, tint],
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withValues(alpha: .34)),
                boxShadow: [
                  BoxShadow(
                    color: tint.withValues(alpha: .16),
                    blurRadius: 13,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style:
                    GameType.text(
                      13.5,
                      weight: branded ? 850 : 760,
                      color: foreground,
                    ).copyWith(
                      fontStyle: branded ? FontStyle.italic : FontStyle.normal,
                      shadows: branded
                          ? const [
                              Shadow(
                                color: Color(0xcd062a00),
                                blurRadius: 4,
                                offset: Offset(0, 1),
                              ),
                            ]
                          : null,
                    ),
              ),
            ),
            const SizedBox(width: 7),
            GameGlyph(glyph, size: 16, color: foreground),
          ],
        ),
      ),
    );
  }
}

class AnimatedMeter extends StatelessWidget {
  const AnimatedMeter({
    required this.value,
    required this.label,
    this.tint = GameColors.mint,
    this.height = 5,
    super.key,
  });

  final double value;
  final String label;
  final Color tint;
  final double height;

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: label,
      value: '${(value * 100).round()}%',
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.clamp(0, 1).toDouble()),
        duration: reduced ? Duration.zero : const Duration(milliseconds: 750),
        curve: Curves.easeOutCubic,
        builder: (context, progress, child) => SizedBox(
          height: height,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(height),
            child: Stack(
              fit: StackFit.expand,
              children: [
                const ColoredBox(color: Color(0xFF224641)),
                FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: progress,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [const Color(0xFF54BE9B), tint],
                      ),
                      borderRadius: BorderRadius.circular(height),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class LevelPips extends StatelessWidget {
  const LevelPips(this.mode, this.tint, {super.key});

  final ModeProgress mode;
  final Color tint;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final level in mode.publishedLevels)
          Container(
            margin: const EdgeInsets.only(right: 3),
            width: 7,
            height: 4,
            decoration: BoxDecoration(
              color: switch (level.state) {
                LevelState.cleared => tint,
                LevelState.available => tint.withValues(alpha: .40),
                LevelState.locked => const Color(0xFF3A5453),
              },
              borderRadius: BorderRadius.circular(3),
            ),
          ),
      ],
    ),
  );
}

BoxDecoration gamePanel({double radius = 18, Color? edge, Color? top}) =>
    BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          top ?? OutpostColors.glassLight,
          OutpostColors.panel,
          OutpostColors.glassDark,
        ],
        stops: const [0, .46, 1],
      ),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: edge ?? OutpostColors.divider),
      boxShadow: const [
        BoxShadow(
          color: Color(0x5C031316),
          blurRadius: 18,
          offset: Offset(0, 5),
        ),
      ],
    );

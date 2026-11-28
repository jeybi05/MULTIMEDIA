import 'package:flutter/material.dart';

import '../models/lobby_data.dart';
import '../theme/game_theme.dart';
import '../ui/game_controls.dart';
import '../ui/game_glyph.dart';
import '../ui/outpost_style.dart';
import 'station_preview.dart';

class GamesScreen extends StatefulWidget {
  const GamesScreen({required this.data, required this.onPlay, super.key});

  final LobbyData data;
  final ValueChanged<PlayRecommendation> onPlay;

  @override
  State<GamesScreen> createState() => _GamesScreenState();
}

class _GamesScreenState extends State<GamesScreen> {
  GameMode? _selected;

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final modes = data.modes;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final wanted = _selected ?? data.recommendation?.mode.game.mode;
    final selected =
        modes.where((mode) => mode.game.mode == wanted).firstOrNull ??
        modes.firstOrNull;

    return OutpostBackdrop(
      child: SingleChildScrollView(
        key: const PageStorageKey('games-scroll'),
        padding: const EdgeInsets.fromLTRB(15, 13, 15, 20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _GamesHeader(data: data),
                const SizedBox(height: 15),
                if (selected == null)
                  Text(
                    'Stations are currently unavailable.',
                    style: GameType.text(15),
                  )
                else ...[
                  Row(
                    children: [
                      for (var index = 0; index < modes.length; index++) ...[
                        if (index > 0) const SizedBox(width: 7),
                        Expanded(
                          child: _StationTab(
                            mode: modes[index],
                            selected:
                                modes[index].game.mode == selected.game.mode,
                            onPressed: () => setState(
                              () => _selected = modes[index].game.mode,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                  AnimatedSwitcher(
                    duration: reduced
                        ? Duration.zero
                        : const Duration(milliseconds: 240),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeIn,
                    layoutBuilder: (current, previous) => Stack(
                      alignment: Alignment.topCenter,
                      children: [
                        for (final child in previous)
                          IgnorePointer(child: ExcludeSemantics(child: child)),
                        ?current,
                      ],
                    ),
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween(
                          begin: const Offset(0, .018),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: StationPreview(
                      key: ValueKey(selected.game.mode),
                      progress: selected,
                      onPlay: widget.onPlay,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GamesHeader extends StatelessWidget {
  const _GamesHeader({required this.data});

  final LobbyData data;

  @override
  Widget build(BuildContext context) {
    final percent = (data.completion * 100).round();
    return OutpostFrame(
      padding: const EdgeInsets.fromLTRB(15, 15, 15, 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 23),
            child: OutpostTitle('Games', size: 34),
          ),
          const SizedBox(height: 4),
          Text(
            'Pick a station and build your sorting skills.',
            style: GameType.text(13.5, color: OutpostColors.mist, height: 1.25),
          ),
          const SizedBox(height: 12),
          DecoratedBox(
            decoration: outpostGlass(context, radius: 12),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 5,
                        child: _HeaderStat(
                          glyph: Glyph.compass,
                          tint: OutpostColors.lime,
                          value:
                              '${data.completedLevels} / ${data.totalLevels}',
                          caption: 'Levels cleared',
                        ),
                      ),
                      Expanded(
                        flex: 4,
                        child: _HeaderStat(
                          glyph: Glyph.star,
                          tint: GameColors.gold,
                          value: compactNumber(data.totalStars),
                          caption: 'Stars earned',
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: _HeaderStat(
                          value: '$percent%',
                          caption: 'Complete',
                          tint: OutpostColors.lime,
                          alignment: CrossAxisAlignment.end,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  AnimatedMeter(
                    value: data.completion,
                    label: 'Overall game progression',
                    tint: OutpostColors.lime,
                    height: 4,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderStat extends StatelessWidget {
  const _HeaderStat({
    required this.value,
    required this.caption,
    required this.tint,
    this.glyph,
    this.alignment = CrossAxisAlignment.start,
  });

  final String value;
  final String caption;
  final Color tint;
  final Glyph? glyph;
  final CrossAxisAlignment alignment;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$value $caption',
    excludeSemantics: true,
    child: Column(
      crossAxisAlignment: alignment,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (glyph case final icon?) ...[
                GameGlyph(icon, color: tint, size: 16),
                const SizedBox(width: 4),
              ],
              Text(
                value,
                style: GameType.text(
                  19,
                  weight: 800,
                  color: tint,
                  height: 1.05,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 3),
        Text(
          caption,
          textAlign: alignment == CrossAxisAlignment.end
              ? TextAlign.end
              : TextAlign.start,
          style: GameType.text(10.5, color: OutpostColors.mist),
        ),
      ],
    ),
  );
}

class _StationTab extends StatelessWidget {
  const _StationTab({
    required this.mode,
    required this.selected,
    required this.onPressed,
  });

  final ModeProgress mode;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final id = mode.game.mode;
    final tint = GameColors.forMode(id);
    final shortName = switch (id) {
      GameMode.catcher => 'Catcher',
      GameMode.maze => 'Maze',
      GameMode.quiz => 'Quiz',
    };
    return GamePressable(
      key: ValueKey('games-select-${id.name}'),
      label: 'Select ${mode.game.name}',
      selected: selected,
      onPressed: onPressed,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: selected ? OutpostColors.lime : OutpostColors.metal,
          borderRadius: BorderRadius.circular(11),
          boxShadow: [
            if (selected)
              BoxShadow(
                color: tint.withValues(alpha: .21),
                blurRadius: 10,
                spreadRadius: -1,
              ),
          ],
        ),
        child: Padding(
          padding: EdgeInsets.all(selected ? 1.5 : 1),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              height: 58,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    GameAssets.stationArt(id),
                    fit: BoxFit.cover,
                    cacheWidth: 320,
                    alignment: const Alignment(0, -.14),
                    excludeFromSemantics: true,
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          GameColors.deep.withValues(
                            alpha: selected ? .04 : .36,
                          ),
                          GameColors.deep.withValues(alpha: .96),
                        ],
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.bottomLeft,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(7, 0, 6, 5),
                      child: Row(
                        children: [
                          GameGlyph(
                            mode.available ? modeGlyph(id) : Glyph.lock,
                            size: 15,
                            color: tint,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                shortName,
                                style: GameType.text(
                                  13,
                                  weight: 740,
                                  color: selected
                                      ? OutpostColors.lime
                                      : OutpostColors.cream,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

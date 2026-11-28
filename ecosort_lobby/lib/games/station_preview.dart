import 'package:flutter/material.dart';

import '../models/lobby_data.dart';
import '../theme/game_theme.dart';
import '../ui/game_controls.dart';
import '../ui/game_glyph.dart';
import '../ui/outpost_style.dart';

class StationPreview extends StatelessWidget {
  const StationPreview({
    required this.progress,
    required this.onPlay,
    super.key,
  });

  final ModeProgress progress;
  final ValueChanged<PlayRecommendation> onPlay;

  @override
  Widget build(BuildContext context) {
    final tint = GameColors.forMode(progress.game.mode);
    final status = !progress.available
        ? 'Station closed'
        : progress.isComplete
        ? 'All levels cleared'
        : progress.launch == null
        ? 'Levels locked'
        : progress.hasPlayed
        ? 'In progress'
        : 'Ready to play';

    return OutpostFrame(
      accent: false,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _StationArtwork(
            game: progress.game,
            tint: tint,
            status: status,
            available: progress.launch != null,
          ),
          _StationDossier(progress: progress, tint: tint, onPlay: onPlay),
        ],
      ),
    );
  }
}

class _StationArtwork extends StatelessWidget {
  const _StationArtwork({
    required this.game,
    required this.tint,
    required this.status,
    required this.available,
  });

  final GameDefinition game;
  final Color tint;
  final String status;
  final bool available;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final compact = bounds.maxWidth < 330;
      final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;
      final extraHeight = ((textScale - 1) * 85).clamp(0.0, 150.0);
      final height = (bounds.maxWidth * .66).clamp(182.0, 310.0) + extraHeight;
      return SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: GameColors.raised),
            Image.asset(
              GameAssets.stationArt(game.mode),
              key: ValueKey('games-art-${game.mode.name}'),
              fit: BoxFit.cover,
              alignment: const Alignment(0, -.12),
              filterQuality: FilterQuality.medium,
              excludeFromSemantics: true,
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x6609181F),
                    Color(0x0609181F),
                    Color(0x0C09181F),
                    Color(0xEF09181F),
                  ],
                  stops: [0, .28, .51, 1],
                ),
              ),
            ),
            IgnorePointer(child: CustomPaint(painter: _BrassCorners(tint))),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 13, 14, 15),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 6,
                    runSpacing: 5,
                    children: [
                      _ArtworkBadge(
                        glyph: modeGlyph(game.mode),
                        text: game.station,
                        tint: tint,
                      ),
                      _ArtworkBadge(
                        glyph: available ? Glyph.star : Glyph.lock,
                        text: status,
                        tint: available ? GameColors.mint : OutpostColors.mist,
                      ),
                    ],
                  ),
                  Semantics(
                    header: true,
                    child: Text(
                      game.name,
                      style:
                          GameType.text(
                            compact ? 29 : 35,
                            weight: 850,
                            height: .99,
                            spacing: -.7,
                          ).copyWith(
                            shadows: const [
                              Shadow(
                                color: Color(0xE5001518),
                                blurRadius: 9,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _ArtworkBadge extends StatelessWidget {
  const _ArtworkBadge({
    required this.glyph,
    required this.text,
    required this.tint,
  });

  final Glyph glyph;
  final String text;
  final Color tint;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: const Color(0xED0A2629),
      border: Border.all(color: tint.withValues(alpha: .62)),
      borderRadius: BorderRadius.circular(7),
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(6, 4, 7, 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GameGlyph(glyph, size: 13, color: tint),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text.toUpperCase(),
              style: outpostLabel(
                10.5,
                color: tint,
              ).copyWith(letterSpacing: .8),
            ),
          ),
        ],
      ),
    ),
  );
}

class _StationDossier extends StatelessWidget {
  const _StationDossier({
    required this.progress,
    required this.tint,
    required this.onPlay,
  });

  final ModeProgress progress;
  final Color tint;
  final ValueChanged<PlayRecommendation> onPlay;

  @override
  Widget build(BuildContext context) {
    final launch = progress.launch;
    final score = progress.personalBestScore;
    final action = launch == null
        ? 'Unavailable'
        : launch.replay
        ? 'Replay'
        : progress.hasPlayed
        ? 'Continue'
        : 'Play';
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomRight,
          colors: [Color(0xff10343e), Color(0xff0d2b36), OutpostColors.ink],
          stops: [0, .56, 1],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(13, 10, 13, 13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              progress.game.description,
              style: GameType.text(
                13.5,
                color: OutpostColors.mist,
                height: 1.32,
              ),
            ),
            const SizedBox(height: 10),
            DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0x88051C22),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: tint.withValues(alpha: .21)),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 7),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 4,
                          child: _Record(
                            value:
                                '${progress.cleared} / ${progress.totalPublishedLevels}',
                            label: 'Levels cleared',
                            tint: tint,
                            glyph: Glyph.compass,
                          ),
                        ),
                        Expanded(
                          flex: 3,
                          child: _Record(
                            value: compactNumber(progress.stars),
                            label: 'Stars earned',
                            tint: GameColors.gold,
                            glyph: Glyph.star,
                          ),
                        ),
                        Expanded(
                          flex: 4,
                          child: _Record(
                            value: score == null ? '—' : compactNumber(score),
                            label: 'Personal best',
                            tint: GameColors.ink,
                            glyph: Glyph.podium,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    AnimatedMeter(
                      value: progress.completion,
                      label: '${progress.game.name} progression',
                      tint: tint,
                      height: 4,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        launch == null
                            ? 'STATION ACCESS'
                            : launch.replay
                            ? 'REPLAY LEVEL'
                            : 'NEXT AVAILABLE',
                        style: outpostLabel(11, color: tint),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        launch == null
                            ? (progress.available
                                  ? 'No playable level'
                                  : 'Temporarily closed')
                            : 'Level ${launch.level.number}',
                        style: GameType.text(17, weight: 780, height: 1.1),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 9),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 140),
                  child: GameAction(
                    branded: true,
                    action,
                    key: const ValueKey('games-play'),
                    tint: launch == null ? const Color(0xFFA1B3AC) : tint,
                    glyph: launch == null ? Glyph.lock : Glyph.arrow,
                    onPressed: launch == null ? null : () => onPlay(launch),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 11),
            Wrap(
              spacing: 5,
              runSpacing: 5,
              children: [
                for (final topic in progress.game.topics)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: tint.withValues(alpha: .07),
                      border: Border.all(color: tint.withValues(alpha: .25)),
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 3,
                      ),
                      child: Text(
                        topic,
                        style: GameType.text(10.5, weight: 590, color: tint),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Record extends StatelessWidget {
  const _Record({
    required this.value,
    required this.label,
    required this.tint,
    required this.glyph,
  });

  final String value;
  final String label;
  final Color tint;
  final Glyph glyph;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$label $value',
    excludeSemantics: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              GameGlyph(glyph, size: 15, color: tint),
              const SizedBox(width: 4),
              Text(value, style: GameType.text(17, weight: 790, color: tint)),
            ],
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: GameType.text(10.5, color: OutpostColors.mist, height: 1.1),
        ),
      ],
    ),
  );
}

class _BrassCorners extends CustomPainter {
  const _BrassCorners(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: .79)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    const inset = 6.0;
    const turn = 4.0;
    const length = 17.0;
    for (final (x, y, dx, dy) in [
      (inset, inset, 1, 1),
      (size.width - inset, inset, -1, 1),
      (inset, size.height - inset, 1, -1),
      (size.width - inset, size.height - inset, -1, -1),
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(x, y + length * dy)
          ..lineTo(x, y + turn * dy)
          ..lineTo(x + turn * dx, y)
          ..lineTo(x + length * dx, y),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_BrassCorners oldDelegate) => oldDelegate.color != color;
}

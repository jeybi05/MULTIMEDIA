import 'package:flutter/material.dart';

import '../models/level_definition.dart';
import '../models/lobby_data.dart';
import '../theme/game_theme.dart';
import '../ui/outpost_style.dart';
import '../ui/game_glyph.dart';
import '../ui/waste_bin_badge.dart';
import 'depot_route.dart';

class LevelBriefing extends StatelessWidget {
  const LevelBriefing({
    required this.level,
    required this.access,
    required this.isNext,
    super.key,
  });

  final LevelProgress level;
  final LevelAccess access;
  final bool isNext;

  @override
  Widget build(BuildContext context) {
    final definition = level.definition;
    final score = level.personalBestScore;
    final note = switch (access) {
      LevelAccess.locked =>
        definition?.unlockRequirement ??
            'Complete the previous required level to unlock this one.',
      LevelAccess.disabled => 'This level is currently unavailable.',
      LevelAccess.cleared || LevelAccess.available => null,
    };
    final settings = definition?.settings;
    final parameters = settings == null
        ? const <(String, String)>[]
        : [
            if (settings.timeLimitSeconds case final seconds?)
              ('Time limit', '$seconds s'),
            if (settings.targetScore case final target?)
              ('Target score', compactNumber(target)),
            if (settings.requiredAccuracyPercent case final accuracy?)
              (
                'Required accuracy',
                '${accuracy.toStringAsFixed(accuracy % 1 == 0 ? 0 : 1)}%',
              ),
            if (settings.startingLives case final lives?)
              ('Starting lives', '$lives'),
            if (settings.fallingSpeedLabel case final speed?)
              ('Falling speed', speed)
            else if (settings.fallingSpeed case final speed?)
              ('Falling speed', speed.toString()),
            if (settings.starThresholds case final thresholds?
                when thresholds.isNotEmpty)
              (
                'Star score targets',
                thresholds.map((star) => compactNumber(star.score)).join(' / '),
              ),
            if (settings.spawn != null) ...[
              ('Minimum processed', '${settings.minimumProcessed}'),
              ('Active at once', '${settings.spawn!.maxActive}'),
            ],
            if (settings.xpReward case final xp?)
              ('XP reward', compactNumber(xp)),
          ];
    return OutpostFrame(
      accent: false,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  isNext
                      ? 'NEXT AVAILABLE · LEVEL ${level.number}'
                      : 'LEVEL ${level.number} BRIEFING',
                  style: outpostLabel(12, color: GameColors.gold),
                ),
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GameGlyph(access.glyph, color: access.color, size: 14),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        access.label,
                        style: GameType.text(
                          11,
                          color: access.color,
                          weight: 730,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Semantics(
            header: true,
            child: Text(
              level.title,
              key: const ValueKey('depot-briefing-title'),
              style: GameType.text(28, weight: 840, spacing: -.6, height: 1.02),
            ),
          ),
          if (definition != null) ...[
            const SizedBox(height: 5),
            Text(
              definition.description,
              style: GameType.text(14, color: GameColors.muted, height: 1.3),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (definition != null)
                _Fact(
                  glyph: Glyph.progress,
                  title: definition.difficulty,
                  tint: GameColors.orange,
                ),
              _Fact(
                glyph: Glyph.star,
                title: '${level.stars} / ${level.maxStars} stars',
                tint: GameColors.gold,
              ),
              if (score != null)
                _Fact(
                  glyph: Glyph.podium,
                  title: 'Best ${compactNumber(score)}',
                  tint: GameColors.ink,
                ),
            ],
          ),
          if (note != null) ...[
            const SizedBox(height: 10),
            Text(
              note,
              key: const ValueKey('depot-access-note'),
              style: GameType.text(
                13,
                color: access.color,
                weight: 650,
                height: 1.26,
              ),
            ),
          ],
          if (definition?.completionRequirement case final requirement?) ...[
            const SizedBox(height: 12),
            Text(
              'COMPLETION REQUIREMENT',
              style: outpostLabel(12, color: GameColors.gold),
            ),
            const SizedBox(height: 4),
            Text(
              requirement,
              style: GameType.text(13, color: GameColors.muted, height: 1.25),
            ),
          ],
          if (definition != null && definition.objectives.isNotEmpty) ...[
            const SizedBox(height: 13),
            Text(
              'LEARNING OBJECTIVES',
              style: outpostLabel(12, color: GameColors.gold),
            ),
            const SizedBox(height: 4),
            for (final objective in definition.objectives)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 1),
                      child: GameGlyph(
                        Glyph.check,
                        color: GameColors.orange,
                        size: 13,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        objective,
                        style: GameType.text(
                          13,
                          color: GameColors.muted,
                          height: 1.25,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
          if (parameters.isNotEmpty) ...[
            const SizedBox(height: 13),
            Text(
              'LEVEL PARAMETERS',
              style: outpostLabel(12, color: GameColors.gold),
            ),
            const SizedBox(height: 4),
            for (final (label, value) in parameters)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '$label · $value',
                  style: GameType.text(13, color: GameColors.muted),
                ),
              ),
          ],
          if (definition != null && definition.classifications.isNotEmpty) ...[
            const SizedBox(height: 15),
            Text(
              'WASTE CLASSIFICATIONS',
              style: outpostLabel(12, color: GameColors.gold),
            ),
            const SizedBox(height: 7),
            _ClassificationBins(values: definition.classifications),
          ],
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.glyph, required this.title, required this.tint});

  final Glyph glyph;
  final String title;
  final Color tint;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(7),
      color: tint.withValues(alpha: .10),
      border: Border.all(color: tint.withValues(alpha: .34)),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GameGlyph(glyph, color: tint, size: 14),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              title,
              style: GameType.text(12, color: tint, weight: 680),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ClassificationBins extends StatelessWidget {
  const _ClassificationBins({required this.values});

  final List<WasteClassification> values;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final scale = MediaQuery.textScalerOf(context).scale(12) / 12;
      final columns = bounds.maxWidth / scale >= 326 ? 4 : 2;
      final width = (bounds.maxWidth - (columns - 1) * 6) / columns;
      return Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final category in values)
            SizedBox(width: width, child: WasteBinBadge(category)),
        ],
      );
    },
  );
}

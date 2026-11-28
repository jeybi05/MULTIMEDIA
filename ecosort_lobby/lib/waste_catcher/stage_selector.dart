import 'package:flutter/material.dart';

import '../models/lobby_data.dart';
import '../theme/game_theme.dart';
import '../ui/outpost_style.dart';
import '../ui/game_controls.dart';
import '../ui/game_glyph.dart';

/// Horizontal stage tab bar that lets the player switch between campaign stages.
class StageSelector extends StatelessWidget {
  const StageSelector({
    required this.mode,
    required this.groups,
    required this.onSelect,
    this.active,
    super.key,
  });

  final ModeProgress mode;
  final List<List<LevelProgress>> groups;
  final String? active;
  final ValueChanged<List<LevelProgress>> onSelect;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: (27 + MediaQuery.textScalerOf(context).scale(24)).clamp(
      54.0,
      double.infinity,
    ),
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.zero,
      itemCount: groups.length,
      separatorBuilder: (_, _) => const SizedBox(width: 6),
      itemBuilder: (context, index) {
        final group = groups[index];
        final stage = group.first.definition?.stage;
        final id = stage?.id ?? index.toString();
        final isActive = id == active;
        final cleared = group
            .where((l) => l.state == LevelState.cleared)
            .length;
        final total = group.length;
        final unlocked = group.any(
          (l) =>
              mode.accessFor(l) == LevelAccess.cleared ||
              mode.accessFor(l) == LevelAccess.available,
        );
        final tint = unlocked ? OutpostColors.lime : GameColors.muted;
        return GamePressable(
          key: ValueKey('stage-tab-$id'),
          label: stage?.name ?? 'Stage ${index + 1}',
          selected: isActive,
          onPressed: () => onSelect(group),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: outpostGlass(context, radius: 13, selected: isActive),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GameGlyph(
                      unlocked ? Glyph.compass : Glyph.lock,
                      size: 11,
                      color: tint,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      stage?.name.toUpperCase() ?? 'STAGE ${index + 1}',
                      style: outpostLabel(10, color: tint),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '$cleared/$total',
                  style: GameType.text(
                    13,
                    weight: 760,
                    color: isActive ? GameColors.ink : GameColors.muted,
                    height: 1,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

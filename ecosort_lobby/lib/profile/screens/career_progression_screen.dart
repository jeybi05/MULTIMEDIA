import 'package:flutter/material.dart';

import '../../models/lobby_data.dart';
import '../../theme/game_theme.dart';
import '../../ui/outpost_style.dart';
import '../../ui/game_controls.dart';
import '../widgets/profile_widgets.dart';

class CareerProgressionScreen extends StatelessWidget {
  const CareerProgressionScreen({
    required this.lobby,
    required this.onOpenStation,
    super.key,
  });

  final LobbyData lobby;
  final ValueChanged<ModeProgress> onOpenStation;

  @override
  Widget build(BuildContext context) {
    final player = lobby.player;
    final remainingXp = (player.xpTarget - player.xpInLevel).clamp(
      0,
      player.xpTarget,
    );

    return Scaffold(
      backgroundColor: OutpostColors.ink,
      appBar: outpostAppBar(context, title: 'Career Progression'),
      body: OutpostBackdrop(
        child: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              OutpostFrame(
                padding: const EdgeInsets.fromLTRB(18, 33, 18, 17),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      player.rank.toUpperCase(),
                      style: outpostLabel(11, color: GameColors.gold),
                    ),
                    const SizedBox(height: 4),
                    OutpostTitle('Explorer Level ${player.level}', size: 27),
                    const SizedBox(height: 4),
                    Text(
                      '${compactNumber(player.totalXp)} total XP · $remainingXp XP to Level ${player.level + 1}',
                      style: GameType.text(13.5, color: GameColors.muted),
                    ),
                    const SizedBox(height: 12),
                    AnimatedMeter(
                      value: player.xpProgress,
                      tint: OutpostColors.lime,
                      height: 7,
                      label: 'Level XP progress',
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 16,
                      runSpacing: 8,
                      children: [
                        _SummaryMetric(
                          'CAMPAIGN',
                          '${lobby.completedLevels}/${lobby.totalLevels} (${(lobby.completion * 100).round()}%)',
                        ),
                        _SummaryMetric(
                          'STARS EARNED',
                          '★ ${lobby.totalStars}/${lobby.totalPossibleStars}',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'STATION PROGRESSION',
                style: outpostLabel(11.5, color: GameColors.mint),
              ),
              const SizedBox(height: 8),
              for (final mode in lobby.modes) ...[
                () {
                  final tint = GameColors.forMode(mode.game.mode);
                  final next = mode.nextLevel;
                  final stageName =
                      next?.definition?.stage?.name ??
                      mode.replayLevel?.definition?.stage?.name ??
                      mode.game.station;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: profileCardDecoration(
                      edge: tint.withValues(alpha: 0.42),
                    ),
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    mode.game.station.toUpperCase(),
                                    style: outpostLabel(10.5, color: tint),
                                  ),
                                  Text(
                                    mode.game.name,
                                    style: GameType.text(17, weight: 800),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '${(mode.completion * 100).round()}%',
                              style: GameType.text(
                                16,
                                weight: 820,
                                color: tint,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        AnimatedMeter(
                          value: mode.completion,
                          tint: tint,
                          height: 6,
                          label: '${mode.game.name} completion',
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${mode.cleared}/${mode.totalPublishedLevels} cleared · ★ ${mode.stars}/${mode.maxStars} · Stage: $stageName',
                          style: GameType.text(12.5, color: GameColors.muted),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          next != null
                              ? 'Next available: Level ${next.number} · ${next.title}'
                              : 'All published levels cleared',
                          style: GameType.text(13, color: GameColors.ink),
                        ),
                        const SizedBox(height: 10),
                        GameAction(
                          'Open ${mode.game.station}',
                          tint: tint,
                          onPressed: () => onOpenStation(mode),
                          branded: true,
                        ),
                      ],
                    ),
                  );
                }(),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: outpostLabel(9.5)),
      const SizedBox(height: 2),
      Text(value, style: GameType.text(15, weight: 780, color: GameColors.ink)),
    ],
  );
}

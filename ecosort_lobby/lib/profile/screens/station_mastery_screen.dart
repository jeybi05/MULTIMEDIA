import 'package:flutter/material.dart';

import '../../models/lobby_data.dart';
import '../../theme/game_theme.dart';
import '../../ui/outpost_style.dart';
import '../../ui/game_controls.dart';
import '../models/profile_models.dart';
import '../widgets/profile_widgets.dart';

class StationMasteryScreen extends StatelessWidget {
  const StationMasteryScreen({
    required this.snapshot,
    required this.onOpenCampaign,
    required this.onOpenModeHistory,
    super.key,
  });

  final ProfileSnapshot snapshot;
  final ValueChanged<ModeProgress> onOpenCampaign;
  final ValueChanged<GameMode> onOpenModeHistory;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: OutpostColors.ink,
      appBar: outpostAppBar(context, title: 'Station Mastery'),
      body: OutpostBackdrop(
        child: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              for (final modeProgress in snapshot.lobby.modes) ...[
                () {
                  final mode = modeProgress.game.mode;
                  final data = snapshot.stations[mode]!;
                  final tint = GameColors.forMode(mode);
                  return Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: profileCardDecoration(
                      edge: tint.withValues(alpha: 0.45),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(15),
                          ),
                          child: SizedBox(
                            height: 112,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                ProfileArtBackdrop(
                                  GameAssets.stationArt(mode),
                                  shade: 0.85,
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      Text(
                                        modeProgress.game.station.toUpperCase(),
                                        style: outpostLabel(11, color: tint),
                                      ),
                                      Text(
                                        modeProgress.game.name,
                                        style: GameType.text(20, weight: 830),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 14,
                                runSpacing: 8,
                                children: [
                                  _MiniStat(
                                    'LEVELS',
                                    '${data.levelsCleared}/${data.totalLevels}',
                                  ),
                                  _MiniStat(
                                    'STARS',
                                    '★ ${data.starsEarned}/${data.maxStars}',
                                  ),
                                  _MiniStat(
                                    'BEST',
                                    data.personalBestScore == null
                                        ? '—'
                                        : compactNumber(
                                            data.personalBestScore!,
                                          ),
                                  ),
                                  _MiniStat(
                                    'ACCURACY',
                                    data.accuracy == null
                                        ? '—'
                                        : '${data.accuracy!.round()}%',
                                  ),
                                  if (data.highestCombo != null)
                                    _MiniStat(
                                      'BEST COMBO',
                                      '${data.highestCombo}×',
                                    ),
                                ],
                              ),
                              if (data.categoryBreakdown.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Text(
                                  'CLASSIFICATIONS',
                                  style: outpostLabel(10.5, color: tint),
                                ),
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  children: [
                                    for (final entry
                                        in data.categoryBreakdown.entries)
                                      Text(
                                        '${entry.key.label}: ${entry.value.correct}/${entry.value.attempts}',
                                        style: GameType.text(
                                          12.5,
                                          color: GameColors.muted,
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                              if (data.materialBreakdown.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Text(
                                  'MATERIALS',
                                  style: outpostLabel(10.5, color: tint),
                                ),
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  children: [
                                    for (final entry
                                        in data.materialBreakdown.entries)
                                      Text(
                                        '${entry.key.label}: ${entry.value.correct}/${entry.value.attempts}',
                                        style: GameType.text(
                                          12.5,
                                          color: GameColors.muted,
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                              if (data.quizKindBreakdown.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Text(
                                  'QUESTION TYPES',
                                  style: outpostLabel(10.5, color: tint),
                                ),
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  children: [
                                    for (final entry
                                        in data.quizKindBreakdown.entries)
                                      Text(
                                        '${entry.key.label}: ${entry.value.correct}/${entry.value.attempts}',
                                        style: GameType.text(
                                          12.5,
                                          color: GameColors.muted,
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: GameAction(
                                      'Open Campaign',
                                      tint: tint,
                                      onPressed: () =>
                                          onOpenCampaign(modeProgress),
                                      branded: true,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  OutlinedButton(
                                    onPressed: () => onOpenModeHistory(mode),
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(48, 48),
                                      side: const BorderSide(
                                        color: GameColors.edge,
                                      ),
                                      foregroundColor: GameColors.ink,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: const Text('History'),
                                  ),
                                ],
                              ),
                            ],
                          ),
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

class _MiniStat extends StatelessWidget {
  const _MiniStat(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: outpostLabel(9.5)),
      const SizedBox(height: 2),
      Text(value, style: GameType.text(14.5, weight: 780)),
    ],
  );
}

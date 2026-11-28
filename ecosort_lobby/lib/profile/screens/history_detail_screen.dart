import 'package:flutter/material.dart';

import '../../models/lobby_data.dart';
import '../../theme/game_theme.dart';
import '../../ui/outpost_style.dart';
import '../../ui/game_controls.dart';
import '../models/profile_models.dart';
import '../widgets/profile_widgets.dart';

class HistoryDetailScreen extends StatelessWidget {
  const HistoryDetailScreen({
    required this.entry,
    required this.lobby,
    required this.onReplayLevel,
    super.key,
  });

  final GameHistoryEntry entry;
  final LobbyData lobby;
  final ValueChanged<PlayRecommendation> onReplayLevel;

  @override
  Widget build(BuildContext context) {
    final tint = GameColors.forMode(entry.mode);
    final modeProgress = lobby.mode(entry.mode);
    final levelProgress = modeProgress.levels
        .where((l) => l.selectionId == entry.levelId)
        .firstOrNull;
    final replayLaunch = levelProgress == null
        ? null
        : modeProgress.launchLevel(levelProgress);
    final payload = entry.receipt.result;

    return Scaffold(
      backgroundColor: OutpostColors.ink,
      appBar: outpostAppBar(context, title: 'Mission Report (Read-Only)'),
      body: OutpostBackdrop(
        child: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Container(
                decoration: profileCardDecoration(
                  edge: tint.withValues(alpha: 0.5),
                ),
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${modeLabel(entry.mode).toUpperCase()} · LEVEL ${entry.levelNumber}',
                      style: outpostLabel(11, color: tint),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      entry.levelTitle,
                      style: GameType.text(22, weight: 840),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${entry.stageName} · ${formatProfileDate(entry.playedAt)}',
                      style: GameType.text(12.5, color: GameColors.muted),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 16,
                      runSpacing: 8,
                      children: [
                        _Metric(
                          'STATUS',
                          entry.completed ? 'Cleared' : 'Incomplete',
                        ),
                        _Metric('SCORE', compactNumber(entry.score)),
                        _Metric(
                          'ACCURACY',
                          entry.accuracy == null
                              ? '—'
                              : '${entry.accuracy!.round()}%',
                        ),
                        _Metric('STARS', '★ ${entry.stars}'),
                        if (entry.bestCombo != null)
                          _Metric('BEST COMBO', '${entry.bestCombo}×'),
                        if (entry.duration != null)
                          _Metric('DURATION', '${entry.duration!.inSeconds}s'),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              if (entry.correct != null || entry.incorrect != null) ...[
                Container(
                  decoration: profileCardDecoration(),
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'RECORDED OUTCOMES',
                        style: outpostLabel(11, color: GameColors.gold),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Correct: ${entry.correct ?? 0} · Incorrect: ${entry.incorrect ?? 0}'
                        '${entry.missed != null ? ' · Missed: ${entry.missed}' : ''}',
                        style: GameType.text(14),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              if (!entry.hasDetailedEvidence)
                Container(
                  decoration: profileCardDecoration(),
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    'Detailed item-by-item review evidence is unavailable for this older historical receipt.',
                    style: GameType.text(
                      13.5,
                      color: GameColors.muted,
                      height: 1.3,
                    ),
                  ),
                )
              else ...[
                Text(
                  'ITEM / QUESTION EVIDENCE',
                  style: outpostLabel(11.5, color: tint),
                ),
                const SizedBox(height: 8),
                ..._buildEvidenceRows(payload),
              ],

              if (replayLaunch != null) ...[
                const SizedBox(height: 16),
                GameAction(
                  'Replay Mission',
                  key: const ValueKey('history-replay-btn'),
                  tint: tint,
                  onPressed: () => onReplayLevel(replayLaunch),
                  branded: true,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildEvidenceRows(Map<String, Object?> payload) {
    final rows = <Widget>[];
    final items =
        (payload['events'] as List?) ??
        (payload['deliveries'] as List?) ??
        (payload['outcomes'] as List?) ??
        const [];
    for (final raw in items.take(20)) {
      if (raw is! Map) continue;
      final name =
          (raw['itemName'] as String?) ??
          (raw['prompt'] as String?) ??
          (raw['itemId'] as String?) ??
          'Recorded item';
      final outcome =
          (raw['outcome'] as String?) ?? (raw['mark'] as String?) ?? 'logged';
      final isOk = outcome == 'correct';
      rows.add(
        Container(
          margin: const EdgeInsets.only(bottom: 8),
          decoration: profileCardDecoration(
            edge: (isOk ? GameColors.mint : const Color(0xFFF8ADA3)).withValues(
              alpha: 0.4,
            ),
          ),
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Icon(
                isOk ? Icons.check_circle_outline : Icons.info_outline,
                color: isOk ? GameColors.mint : const Color(0xFFF8ADA3),
                size: 18,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: GameType.text(14, weight: 740)),
                    if (raw['explanation'] is String)
                      Text(
                        raw['explanation'] as String,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GameType.text(12.5, color: GameColors.muted),
                      ),
                  ],
                ),
              ),
              Text(
                outcome.toUpperCase(),
                style: outpostLabel(
                  10,
                  color: isOk ? GameColors.mint : const Color(0xFFF8ADA3),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return rows;
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: outpostLabel(9.5)),
      const SizedBox(height: 2),
      Text(value, style: GameType.text(15, weight: 780)),
    ],
  );
}

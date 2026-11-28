import 'package:flutter/material.dart';

import '../../theme/game_theme.dart';
import '../../ui/outpost_style.dart';
import '../../ui/waste_bin_badge.dart';
import '../models/profile_models.dart';
import '../widgets/profile_widgets.dart';

class LearningInsightsScreen extends StatelessWidget {
  const LearningInsightsScreen({
    required this.snapshot,
    required this.onOpenEcoArchive,
    super.key,
  });

  final ProfileSnapshot snapshot;
  final VoidCallback onOpenEcoArchive;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: OutpostColors.ink,
      appBar: outpostAppBar(context, title: 'Learning Insights'),
      body: OutpostBackdrop(
        child: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Text(
                'WASTE CLASSIFICATION INSIGHTS',
                style: outpostLabel(11.5, color: GameColors.mint),
              ),
              const SizedBox(height: 8),
              for (final insight in snapshot.classificationInsights) ...[
                _InsightCard(
                  insight: insight,
                  tint: insight.category != null
                      ? wasteBinColor(insight.category!)
                      : GameColors.mint,
                ),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 12),

              Text(
                'LIVING MAZE MATERIAL INSIGHTS',
                style: outpostLabel(11.5, color: GameColors.gold),
              ),
              const SizedBox(height: 8),
              for (final insight in snapshot.materialInsights) ...[
                _InsightCard(insight: insight, tint: GameColors.mint),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 12),

              Text(
                'RECOMMENDED NEXT STEPS',
                style: outpostLabel(11.5, color: GameColors.lavender),
              ),
              const SizedBox(height: 8),
              for (final rec in snapshot.recommendations)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: profileCardDecoration(
                    edge: GameColors.lavender.withValues(alpha: 0.4),
                  ),
                  child: ListTile(
                    leading: const Icon(
                      Icons.lightbulb_outline_rounded,
                      color: GameColors.gold,
                    ),
                    title: Text(
                      rec.title,
                      style: GameType.text(14.5, weight: 760),
                    ),
                    subtitle: Text(
                      rec.description,
                      style: GameType.text(12.5, color: GameColors.muted),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: GameColors.muted,
                    ),
                    onTap: onOpenEcoArchive,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({required this.insight, required this.tint});
  final CategoryInsight insight;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: profileCardDecoration(edge: tint.withValues(alpha: 0.36)),
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  insight.label,
                  style: GameType.text(15, weight: 770, color: tint),
                ),
              ),
              Text(
                insight.accuracy == null
                    ? '—'
                    : '${insight.accuracy!.round()}%',
                style: GameType.text(15, weight: 820, color: GameColors.gold),
              ),
            ],
          ),
          const SizedBox(height: 4),
          if (!insight.hasEnoughEvidence)
            Text(
              'More gameplay is needed to assess this skill (${insight.attempts}/5 recorded attempts).',
              style: GameType.text(12.5, color: GameColors.muted),
            )
          else
            Text(
              '${insight.correct} correct · ${insight.incorrect} incorrect (${insight.attempts} attempts)',
              style: GameType.text(12.5, color: GameColors.muted),
            ),
        ],
      ),
    );
  }
}

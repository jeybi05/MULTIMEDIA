import 'package:flutter/material.dart';

import '../../profile/widgets/profile_widgets.dart';
import '../../theme/game_theme.dart';
import '../../ui/outpost_style.dart';
import '../../ui/game_controls.dart';
import '../models/achievement_models.dart';
import '../widgets/honors_widgets.dart';

class RewardCollectionScreen extends StatefulWidget {
  const RewardCollectionScreen({
    required this.snapshot,
    required this.onClaimReward,
    required this.onInspectAchievement,
    super.key,
  });

  final AchievementSnapshot snapshot;
  final Future<void> Function(String achievementId) onClaimReward;
  final ValueChanged<AchievementItemState> onInspectAchievement;

  @override
  State<RewardCollectionScreen> createState() => _RewardCollectionScreenState();
}

class _RewardCollectionScreenState extends State<RewardCollectionScreen> {
  final Set<String> _claiming = {};
  String? _error;

  Future<void> _claim(AchievementItemState item) async {
    final id = item.definition.id;
    if (_claiming.contains(id)) return;
    setState(() {
      _claiming.add(id);
      _error = null;
    });
    try {
      await widget.onClaimReward(id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Claimed ${item.definition.reward?.title ?? 'reward'}!',
            ),
            backgroundColor: GameColors.surface,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Failed to save reward claim. Please retry.');
      }
    } finally {
      if (mounted) setState(() => _claiming.remove(id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final rewarded =
        widget.snapshot.items.where((i) => i.definition.reward != null).toList()
          ..sort((a, b) {
            int rank(AchievementItemState s) {
              if (s.hasClaimableReward) return 0;
              if (s.hasClaimedReward) return 1;
              return 2;
            }

            return rank(a).compareTo(rank(b));
          });

    return Scaffold(
      backgroundColor: OutpostColors.ink,
      appBar: outpostAppBar(context, title: 'Reward Collection'),
      body: OutpostBackdrop(
        child: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
            children: [
              if (_error != null) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: profileCardDecoration(
                    edge: const Color(0xFFF8ADA3),
                  ),
                  child: Text(
                    _error!,
                    style: GameType.text(13, color: const Color(0xFFF8ADA3)),
                  ),
                ),
              ],
              Text(
                'Cosmetic titles, honor seals, and station trophies earned through real gameplay.',
                style: GameType.text(13, color: GameColors.muted),
              ),
              const SizedBox(height: 12),
              for (final item in rewarded) ...[
                _RewardRow(
                  item: item,
                  claiming: _claiming.contains(item.definition.id),
                  onClaim: () => _claim(item),
                  onInspect: () => widget.onInspectAchievement(item),
                ),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _RewardRow extends StatelessWidget {
  const _RewardRow({
    required this.item,
    required this.claiming,
    required this.onClaim,
    required this.onInspect,
  });

  final AchievementItemState item;
  final bool claiming;
  final VoidCallback onClaim;
  final VoidCallback onInspect;

  @override
  Widget build(BuildContext context) {
    final reward = item.definition.reward!;
    return InkWell(
      borderRadius: BorderRadius.circular(15),
      onTap: onInspect,
      child: Ink(
        decoration: profileCardDecoration(
          edge: item.hasClaimableReward
              ? GameColors.gold.withValues(alpha: 0.55)
              : GameColors.edge,
        ),
        padding: const EdgeInsets.all(13),
        child: Row(
          children: [
            AchievementMedallion(
              definition: item.definition,
              unlocked: item.isUnlocked,
              size: 50,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    reward.type.label.toUpperCase(),
                    style: outpostLabel(9.5, color: GameColors.gold),
                  ),
                  Text(reward.title, style: GameType.text(15, weight: 780)),
                  Text(
                    'From: ${item.definition.title}',
                    style: GameType.text(12, color: GameColors.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (item.hasClaimableReward)
              GameAction(
                claiming ? 'Saving…' : 'Claim',
                key: ValueKey('reward-claim-${item.definition.id}'),
                tint: GameColors.gold,
                onPressed: claiming ? null : onClaim,
                branded: true,
              )
            else if (item.hasClaimedReward)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: GameColors.mint.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Claimed',
                  style: GameType.text(
                    12.5,
                    weight: 760,
                    color: GameColors.mint,
                  ),
                ),
              )
            else
              Text(
                'Locked',
                style: GameType.text(12.5, color: GameColors.muted),
              ),
          ],
        ),
      ),
    );
  }
}

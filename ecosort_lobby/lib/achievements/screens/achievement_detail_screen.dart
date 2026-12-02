import 'package:flutter/material.dart';

import '../../economy/cosmetic_catalog.dart';
import '../../economy/honor_entitlements.dart';
import '../../expedition/expedition_ui.dart' show ExplorerMascot;
import '../../profile/widgets/profile_widgets.dart';
import '../../theme/game_theme.dart';
import '../../ui/outpost_style.dart';
import '../../ui/game_controls.dart';
import '../models/achievement_models.dart';
import '../widgets/honors_widgets.dart';

class AchievementDetailScreen extends StatefulWidget {
  const AchievementDetailScreen({
    required this.item,
    required this.isFeatured,
    required this.onClaimReward,
    required this.onToggleFeatured,
    required this.onContinueAction,
    this.onOpenCollection,
    this.mascotOutfit,
    super.key,
  });

  final AchievementItemState item;
  final bool isFeatured;
  final Future<void> Function(String achievementId) onClaimReward;
  final Future<void> Function(String? achievementId) onToggleFeatured;
  final VoidCallback onContinueAction;
  final VoidCallback? onOpenCollection;
  final CosmeticItem? mascotOutfit;

  @override
  State<AchievementDetailScreen> createState() =>
      _AchievementDetailScreenState();
}

class _AchievementDetailScreenState extends State<AchievementDetailScreen> {
  final _transform = TransformationController();
  bool _busyClaim = false;
  bool _busyFeature = false;
  String? _error;
  bool _recentClaim = false;

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  Future<void> _handleClaim() async {
    if (_busyClaim) return;
    setState(() {
      _busyClaim = true;
      _error = null;
    });
    try {
      await widget.onClaimReward(widget.item.definition.id);
      if (mounted) setState(() => _recentClaim = true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Could not persist reward claim. Please retry.';
        });
      }
    } finally {
      if (mounted) setState(() => _busyClaim = false);
    }
  }

  Future<void> _handleToggleFeatured() async {
    if (_busyFeature) return;
    setState(() {
      _busyFeature = true;
      _error = null;
    });
    try {
      await widget.onToggleFeatured(
        widget.isFeatured ? null : widget.item.definition.id,
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Could not update featured honor.';
        });
      }
    } finally {
      if (mounted) setState(() => _busyFeature = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final def = item.definition;
    final rarityTint = rarityColor(def.rarity);
    final reward = def.reward;

    return Scaffold(
      backgroundColor: OutpostColors.ink,
      appBar: outpostAppBar(context, title: def.title),
      body: OutpostBackdrop(
        child: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
            children: [
              // Collectible Inspection Pedestal (Pinch-to-Zoom & Pan)
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Stack(
                  children: [
                    const Positioned.fill(
                      child: ProfileArtBackdrop(
                        'assets/art/guide/specimen_pedestal.jpg',
                        shade: 0.88,
                      ),
                    ),
                    Container(
                      height: 220,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: rarityTint.withValues(alpha: 0.5),
                        ),
                      ),
                      child: InteractiveViewer(
                        transformationController: _transform,
                        minScale: 1,
                        maxScale: 3,
                        child: Center(
                          child: AchievementMedallion(
                            definition: def,
                            unlocked: item.isUnlocked,
                            size: 120,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 8,
                      top: 8,
                      child: IconButton(
                        key: const ValueKey('honors-zoom-reset'),
                        tooltip: 'Reset inspection zoom',
                        style: IconButton.styleFrom(
                          backgroundColor: GameColors.deep.withValues(
                            alpha: 0.72,
                          ),
                        ),
                        onPressed: () => _transform.value = Matrix4.identity(),
                        icon: const Icon(
                          Icons.center_focus_strong_rounded,
                          color: GameColors.ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  RarityPill(def.rarity),
                  LifecyclePill(item.lifecycle),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: GameColors.surface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: GameColors.edge),
                    ),
                    child: Text(
                      def.category.title.toUpperCase(),
                      style: outpostLabel(9.5, color: GameColors.muted),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(def.title, style: GameType.text(22, weight: 840)),
              const SizedBox(height: 4),
              Text(
                def.description,
                style: GameType.text(14, color: GameColors.muted, height: 1.35),
              ),
              const SizedBox(height: 14),

              // Requirement & Conditions
              Container(
                decoration: profileCardDecoration(
                  edge: rarityTint.withValues(alpha: 0.4),
                ),
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'REQUIREMENT',
                      style: outpostLabel(10.5, color: rarityTint),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      def.requirementText,
                      style: GameType.text(14.5, weight: 760),
                    ),
                    const SizedBox(height: 12),
                    for (final cond in item.conditions) ...[
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              cond.label,
                              style: GameType.text(13, color: GameColors.ink),
                            ),
                          ),
                          Text(
                            '${cond.current} / ${cond.target}',
                            style: GameType.text(
                              13,
                              weight: 780,
                              color: cond.satisfied
                                  ? GameColors.mint
                                  : GameColors.muted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: cond.target <= 0
                              ? 0
                              : (cond.current / cond.target).clamp(0.0, 1.0),
                          minHeight: 6,
                          backgroundColor: GameColors.deep,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            cond.satisfied ? GameColors.mint : rarityTint,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (item.unlockRecord != null) ...[
                      const Divider(color: GameColors.edge),
                      const SizedBox(height: 6),
                      Text(
                        item.unlockRecord!.recognizedFromHistory
                            ? 'Recognized from prior progress · ${formatProfileDate(item.unlockRecord!.unlockedAt)}'
                            : 'Unlocked ${formatProfileDate(item.unlockRecord!.unlockedAt)}',
                        style: GameType.text(12.5, color: GameColors.mint),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Associated Reward
              if (reward != null) ...[
                Container(
                  decoration: profileCardDecoration(
                    edge: GameColors.gold.withValues(alpha: 0.42),
                  ),
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'REWARD · ${reward.type.label.toUpperCase()}',
                        style: outpostLabel(10.5, color: GameColors.gold),
                      ),
                      const SizedBox(height: 4),
                      Text(reward.title, style: GameType.text(16, weight: 800)),
                      Text(
                        reward.description,
                        style: GameType.text(13, color: GameColors.muted),
                      ),
                      if (widget.onOpenCollection != null)
                        Text(
                          '+${def.rewardCoins ?? honorCoins(def.rarity)} EcoCoins',
                          style: GameType.text(
                            14,
                            color: GameColors.gold,
                            weight: 760,
                          ),
                        ),
                      const SizedBox(height: 12),
                      if (item.hasClaimedReward)
                        Row(
                          children: [
                            const Icon(
                              Icons.verified_rounded,
                              color: GameColors.mint,
                              size: 18,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Reward Claimed',
                              style: GameType.text(
                                13.5,
                                weight: 780,
                                color: GameColors.mint,
                              ),
                            ),
                          ],
                        )
                      else if (item.hasClaimableReward)
                        GameAction(
                          _busyClaim ? 'Claiming…' : 'Claim Reward',
                          key: const ValueKey('honors-claim-btn'),
                          tint: GameColors.gold,
                          onPressed: _busyClaim ? null : _handleClaim,
                          branded: true,
                        )
                      else
                        Text(
                          'Unlock this achievement to claim its reward.',
                          style: GameType.text(12.5, color: GameColors.muted),
                        ),
                      if (_recentClaim && widget.onOpenCollection != null) ...[
                        Center(
                          child: ExplorerMascot(
                            height: 92,
                            cosmetic: widget.mascotOutfit,
                          ),
                        ),
                        TextButton(
                          onPressed: widget.onOpenCollection,
                          child: const Text('View Collection'),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              if (_error != null) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    _error!,
                    style: GameType.text(13, color: const Color(0xFFF8ADA3)),
                  ),
                ),
              ],

              // Feature Honor on Profile / HQ
              if (item.isUnlocked) ...[
                OutlinedButton.icon(
                  key: const ValueKey('honors-feature-btn'),
                  onPressed: _busyFeature ? null : _handleToggleFeatured,
                  icon: Icon(
                    widget.isFeatured
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    color: GameColors.gold,
                  ),
                  label: Text(
                    widget.isFeatured
                        ? 'Remove Featured Honor'
                        : 'Feature on Profile',
                    style: GameType.text(14, weight: 740),
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    side: const BorderSide(color: GameColors.gold),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],

              GameAction(
                'Continue in ${def.category.title}',
                key: const ValueKey('honors-detail-continue'),
                onPressed: widget.onContinueAction,
                branded: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

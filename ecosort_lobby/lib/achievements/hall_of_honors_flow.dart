import 'dart:async';

import 'package:flutter/material.dart';
import '../economy/cosmetic_catalog.dart';

import '../../models/lobby_data.dart';
import '../../theme/game_theme.dart';
import '../../ui/game_controls.dart';
import '../../waste_catcher/gameplay/sorting_audio.dart';
import 'data/achievement_repository.dart';
import 'models/achievement_models.dart';
import 'screens/achievement_category_screen.dart';
import 'screens/achievement_collection_screen.dart';
import 'screens/achievement_detail_screen.dart';
import 'screens/hall_of_honors_screen.dart';
import 'screens/reward_collection_screen.dart';
import 'screens/trophy_gallery_screen.dart';

class HallOfHonorsFlow extends StatefulWidget {
  const HallOfHonorsFlow({
    required this.repository,
    required this.player,
    required this.modes,
    required this.onOpenStation,
    required this.onOpenGames,
    required this.onOpenGuide,
    required this.onChanged,
    this.onOpenCollection,
    this.mascotOutfit,
    super.key,
  });

  final AchievementRepository repository;
  final PlayerSummary player;
  final List<ModeProgress> modes;
  final ValueChanged<ModeProgress> onOpenStation;
  final VoidCallback onOpenGames;
  final VoidCallback onOpenGuide;
  final VoidCallback onChanged;
  final VoidCallback? onOpenCollection;
  final CosmeticItem? mascotOutfit;

  @override
  State<HallOfHonorsFlow> createState() => _HallOfHonorsFlowState();
}

class _HallOfHonorsFlowState extends State<HallOfHonorsFlow> {
  final ValueNotifier<AchievementSnapshot?> _snapshot = ValueNotifier(null);
  final _audio = SortingAudio();
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_audio.prepare());
    unawaited(_refresh());
  }

  @override
  void dispose() {
    _snapshot.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      final loaded = await widget.repository.loadAchievements();
      if (!mounted) return;
      _error = null;
      _snapshot.value = loaded;
    } catch (_) {
      if (!mounted) return;
      _error = 'Hall of Honors could not load.';
      setState(() {});
    }
  }

  Future<void> _claimReward(String achievementId) async {
    final updated = await widget.repository.claimReward(achievementId);
    _audio.cue('win', tactile: true);
    if (!mounted) return;
    _snapshot.value = updated;
    widget.onChanged();
  }

  Future<void> _setFeatured(String? achievementId) async {
    final updated = await widget.repository.setFeaturedHonor(achievementId);
    _audio.cue('drop', tactile: true);
    if (!mounted) return;
    _snapshot.value = updated;
    widget.onChanged();
  }

  Future<void> _acknowledgeAll(List<String> ids) async {
    final updated = await widget.repository.acknowledgeNotifications(ids);
    if (!mounted) return;
    _snapshot.value = updated;
    widget.onChanged();
  }

  void _continueForCategory(AchievementCategory category) {
    // HallOfHonorsFlow and its sub-screens (e.g. AchievementCategoryScreen,
    // AchievementDetailScreen) are pushed onto the root Navigator on top of
    // LobbyScreen (the first route). The prior defect called
    // `popUntil((r) => r.isFirst)` (which already dismissed HallOfHonorsFlow
    // back to LobbyScreen) followed by an extra `Navigator.of(context).pop()`,
    // popping LobbyScreen itself off the root Navigator and leaving an empty
    // route stack (black screen).
    Navigator.of(context).popUntil((r) => r.isFirst);
    if (category.mode != null) {
      final match = widget.modes.cast<ModeProgress?>().firstWhere(
        (m) => m?.game.mode == category.mode,
        orElse: () => null,
      );
      if (match != null) {
        widget.onOpenStation(match);
        return;
      }
    }
    if (category == AchievementCategory.archive ||
        category == AchievementCategory.mastery) {
      widget.onOpenGuide();
      return;
    }
    widget.onOpenGames();
  }

  void _openDetail(AchievementItemState item) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ValueListenableBuilder<AchievementSnapshot?>(
          valueListenable: _snapshot,
          builder: (context, snap, _) {
            final current =
                snap?.items.firstWhere(
                  (i) => i.definition.id == item.definition.id,
                  orElse: () => item,
                ) ??
                item;
            return AchievementDetailScreen(
              item: current,
              isFeatured: snap?.featuredHonorId == current.definition.id,
              onClaimReward: _claimReward,
              onOpenCollection: widget.onOpenCollection,
              mascotOutfit: widget.mascotOutfit,
              onToggleFeatured: _setFeatured,
              onContinueAction: () =>
                  _continueForCategory(current.definition.category),
            );
          },
        ),
      ),
    );
  }

  void _openCollection() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ValueListenableBuilder<AchievementSnapshot?>(
          valueListenable: _snapshot,
          builder: (context, snap, _) => AchievementCollectionScreen(
            snapshot: snap!,
            onInspectAchievement: _openDetail,
          ),
        ),
      ),
    );
  }

  void _openCategory(AchievementCategory category) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ValueListenableBuilder<AchievementSnapshot?>(
          valueListenable: _snapshot,
          builder: (context, snap, _) => AchievementCategoryScreen(
            category: category,
            snapshot: snap!,
            onInspectAchievement: _openDetail,
            onContinueCategory: () => _continueForCategory(category),
          ),
        ),
      ),
    );
  }

  void _openTrophies() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ValueListenableBuilder<AchievementSnapshot?>(
          valueListenable: _snapshot,
          builder: (context, snap, _) => TrophyGalleryScreen(
            snapshot: snap!,
            onInspectTrophy: _openDetail,
          ),
        ),
      ),
    );
  }

  void _openRewards() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ValueListenableBuilder<AchievementSnapshot?>(
          valueListenable: _snapshot,
          builder: (context, snap, _) => RewardCollectionScreen(
            snapshot: snap!,
            onClaimReward: _claimReward,
            onInspectAchievement: _openDetail,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AchievementSnapshot?>(
      valueListenable: _snapshot,
      builder: (context, snap, _) {
        if (snap == null) {
          return Scaffold(
            backgroundColor: GameColors.deep,
            appBar: AppBar(backgroundColor: GameColors.deep),
            body: Center(
              child: _error != null
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, style: GameType.text(15)),
                        const SizedBox(height: 10),
                        GameAction('Try Again', onPressed: _refresh),
                      ],
                    )
                  : const CircularProgressIndicator(),
            ),
          );
        }

        return HallOfHonorsScreen(
          snapshot: snap,
          player: widget.player,
          onOpenCollection: _openCollection,
          onOpenCategory: _openCategory,
          onInspectAchievement: _openDetail,
          onOpenTrophies: _openTrophies,
          onOpenRewards: _openRewards,
          onAcknowledgeNew: () => _acknowledgeAll(snap.newlyUnlockedIds),
        );
      },
    );
  }
}

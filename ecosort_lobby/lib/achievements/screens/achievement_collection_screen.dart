import 'package:flutter/material.dart';

import '../../theme/game_theme.dart';
import '../../ui/outpost_style.dart';
import '../../ui/game_controls.dart';
import '../models/achievement_models.dart';
import '../widgets/honors_widgets.dart';

class AchievementCollectionScreen extends StatefulWidget {
  const AchievementCollectionScreen({
    required this.snapshot,
    required this.onInspectAchievement,
    super.key,
  });

  final AchievementSnapshot snapshot;
  final ValueChanged<AchievementItemState> onInspectAchievement;

  @override
  State<AchievementCollectionScreen> createState() =>
      _AchievementCollectionScreenState();
}

class _AchievementCollectionScreenState
    extends State<AchievementCollectionScreen> {
  final _search = TextEditingController();
  String _query = '';
  AchievementStateFilter _stateFilter = AchievementStateFilter.all;
  AchievementCategory? _categoryFilter;
  AchievementRarity? _rarityFilter;
  AchievementSort _sort = AchievementSort.recommended;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<AchievementItemState> _filtered() {
    final q = _query.trim().toLowerCase();
    final list = <AchievementItemState>[
      for (final item in widget.snapshot.items)
        if (_matches(item, q)) item,
    ];

    list.sort((a, b) {
      switch (_sort) {
        case AchievementSort.recommended:
          int score(AchievementItemState s) {
            if (s.hasClaimableReward) return 0;
            if (s.isNewlyUnlocked) return 1;
            if (s.lifecycle == AchievementLifecycle.inProgress) return 2;
            if (s.isUnlocked) return 3;
            return 4;
          }
          final c = score(a).compareTo(score(b));
          if (c != 0) return c;
          return b.fraction.compareTo(a.fraction);
        case AchievementSort.closest:
          if (a.isUnlocked != b.isUnlocked) return a.isUnlocked ? 1 : -1;
          return b.fraction.compareTo(a.fraction);
        case AchievementSort.recent:
          final ad = a.unlockRecord?.unlockedAt;
          final bd = b.unlockRecord?.unlockedAt;
          if (ad == null && bd == null) {
            return a.definition.id.compareTo(b.definition.id);
          }
          if (ad == null) return 1;
          if (bd == null) return -1;
          return bd.compareTo(ad);
        case AchievementSort.rarity:
          final c = b.definition.rarity.rank.compareTo(
            a.definition.rarity.rank,
          );
          return c != 0 ? c : a.definition.id.compareTo(b.definition.id);
        case AchievementSort.alphabetical:
          return a.definition.title.compareTo(b.definition.title);
      }
    });
    return list;
  }

  bool _matches(AchievementItemState item, String q) {
    if (_categoryFilter != null &&
        item.definition.category != _categoryFilter) {
      return false;
    }
    if (_rarityFilter != null && item.definition.rarity != _rarityFilter) {
      return false;
    }
    switch (_stateFilter) {
      case AchievementStateFilter.all:
        break;
      case AchievementStateFilter.inProgress:
        if (item.lifecycle != AchievementLifecycle.inProgress) return false;
      case AchievementStateFilter.unlocked:
        if (!item.isUnlocked) return false;
      case AchievementStateFilter.claimable:
        if (!item.hasClaimableReward) return false;
      case AchievementStateFilter.claimed:
        if (!item.hasClaimedReward) return false;
    }
    if (q.isNotEmpty) {
      final hay =
          '${item.definition.title} ${item.definition.description} ${item.definition.requirementText}'
              .toLowerCase();
      if (!hay.contains(q)) return false;
    }
    return true;
  }

  void _resetFilters() {
    _search.clear();
    setState(() {
      _query = '';
      _stateFilter = AchievementStateFilter.all;
      _categoryFilter = null;
      _rarityFilter = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final results = _filtered();

    return Scaffold(
      backgroundColor: OutpostColors.ink,
      appBar: outpostAppBar(context, title: 'Achievement Collection'),
      body: OutpostBackdrop(
        child: SafeArea(
          top: false,
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        key: const ValueKey('honors-search-input'),
                        controller: _search,
                        onChanged: (v) => setState(() => _query = v),
                        style: GameType.text(14.5),
                        decoration: InputDecoration(
                          hintText: 'Search achievements or requirements…',
                          hintStyle: GameType.text(14, color: GameColors.muted),
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            color: GameColors.mint,
                          ),
                          suffixIcon: _query.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Clear search',
                                  onPressed: () {
                                    _search.clear();
                                    setState(() => _query = '');
                                  },
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    color: GameColors.muted,
                                  ),
                                ),
                          filled: true,
                          fillColor: GameColors.surface,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(13),
                            borderSide: const BorderSide(
                              color: GameColors.edge,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(13),
                            borderSide: const BorderSide(
                              color: GameColors.edge,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final f in AchievementStateFilter.values)
                            ChoiceChip(
                              key: ValueKey('honors-state-${f.name}'),
                              label: Text(f.label),
                              selected: _stateFilter == f,
                              selectedColor: GameColors.mint.withValues(
                                alpha: 0.22,
                              ),
                              backgroundColor: GameColors.surface,
                              onSelected: (_) =>
                                  setState(() => _stateFilter = f),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          ChoiceChip(
                            key: const ValueKey('honors-rarity-all'),
                            label: const Text('All Rarities'),
                            selected: _rarityFilter == null,
                            selectedColor: GameColors.edge,
                            backgroundColor: GameColors.surface,
                            onSelected: (_) =>
                                setState(() => _rarityFilter = null),
                          ),
                          for (final r in AchievementRarity.values)
                            ChoiceChip(
                              key: ValueKey('honors-rarity-${r.id}'),
                              label: Text(r.label),
                              selected: _rarityFilter == r,
                              selectedColor: rarityColor(r)
                                  .withValues(alpha: 0.22),
                              backgroundColor: GameColors.surface,
                              onSelected: (_) =>
                                  setState(() => _rarityFilter = r),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButton<AchievementCategory?>(
                              isExpanded: true,
                              value: _categoryFilter,
                              dropdownColor: GameColors.surface,
                              underline: const SizedBox.shrink(),
                              style: GameType.text(13, color: GameColors.ink),
                              items: [
                                const DropdownMenuItem<AchievementCategory?>(
                                  value: null,
                                  child: Text('All Categories'),
                                ),
                                for (final c in AchievementCategory.values)
                                  DropdownMenuItem<AchievementCategory?>(
                                    value: c,
                                    child: Text(c.title),
                                  ),
                              ],
                              onChanged: (v) =>
                                  setState(() => _categoryFilter = v),
                            ),
                          ),
                          const SizedBox(width: 8),
                          DropdownButton<AchievementSort>(
                            value: _sort,
                            dropdownColor: GameColors.surface,
                            underline: const SizedBox.shrink(),
                            style: GameType.text(
                              13,
                              color: GameColors.gold,
                              weight: 700,
                            ),
                            items: [
                              for (final s in AchievementSort.values)
                                DropdownMenuItem(
                                  value: s,
                                  child: Text(s.label),
                                ),
                            ],
                            onChanged: (v) {
                              if (v != null) setState(() => _sort = v);
                            },
                          ),
                        ],
                      ),
                      Text(
                        '${results.length} achievement${results.length == 1 ? '' : 's'}',
                        style: GameType.text(
                          12.5,
                          color: GameColors.muted,
                          weight: 650,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (results.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.military_tech_outlined,
                            size: 40,
                            color: GameColors.muted,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'No matching achievements',
                            style: GameType.text(16, weight: 780),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Try clearing your search or resetting filters.',
                            style: GameType.text(13, color: GameColors.muted),
                          ),
                          const SizedBox(height: 12),
                          GameAction(
                            'Reset Filters',
                            key: const ValueKey('honors-reset-filters'),
                            onPressed: _resetFilters,
                            branded: true,
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  sliver: SliverList.separated(
                    itemCount: results.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, index) {
                      final item = results[index];
                      return AchievementProgressCard(
                        item: item,
                        isFeatured:
                            item.definition.id ==
                            widget.snapshot.featuredHonorId,
                        onTap: () => widget.onInspectAchievement(item),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

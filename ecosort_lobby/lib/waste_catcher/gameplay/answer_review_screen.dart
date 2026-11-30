import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../ui/waste_artwork.dart';

import '../../data/mock_waste_catalog.dart';
import '../../data/waste_item_repository.dart';
import '../../models/level_definition.dart';
import '../../models/lobby_data.dart';
import '../../models/sorting_result.dart';
import '../../models/waste_item.dart';
import '../../theme/game_theme.dart';
import '../../ui/outpost_style.dart';
import '../../ui/game_controls.dart';
import '../../ui/game_glyph.dart';
import '../../ui/waste_bin_badge.dart';
import 'review_analysis.dart';
import 'sorting_audio.dart';
import 'sorting_overlays.dart';

enum ReviewAction { back, retry, nextLevel, campaign }

class AnswerReviewScreen extends StatefulWidget {
  const AnswerReviewScreen({
    required this.launch,
    required this.result,
    required this.saved,
    required this.audio,
    this.catalog = defaultWasteItemRepository,
    super.key,
  });

  final PlayRecommendation launch;
  final SortingResult result;
  final SavedSortingRun? saved;
  final SortingAudio audio;
  final WasteItemRepository catalog;

  @override
  State<AnswerReviewScreen> createState() => _AnswerReviewScreenState();
}

class _AnswerReviewScreenState extends State<AnswerReviewScreen> {
  late final ReviewAnalysis _analysis = ReviewAnalysis.fromResult(
    widget.result,
  );
  late final Map<String, WasteItemDefinition> _itemsById = {
    for (final item in widget.catalog.resolve(
      widget.result.events.map((e) => e.itemId).toSet().toList(),
    ))
      item.id: item,
  };
  late final Map<ReviewFilter, List<SortingEvent>> _eventsByFilter = {
    ReviewFilter.all: widget.result.events,
    for (final outcome in SortOutcome.values)
      ReviewFilter.values.byName(outcome.name): List.unmodifiable(
        widget.result.events.where((event) => event.outcome == outcome),
      ),
  };
  late ReviewFilter _filter = _initialFilter();
  bool _showCoaching = false;
  bool _acting = false;
  bool _inspecting = false;

  ReviewFilter _initialFilter() {
    if (!widget.result.completed) {
      if (_analysis.filterCounts[ReviewFilter.incorrect]! > 0) {
        return ReviewFilter.incorrect;
      }
      if (_analysis.filterCounts[ReviewFilter.missed]! > 0) {
        return ReviewFilter.missed;
      }
    }
    return ReviewFilter.all;
  }

  void _finish(ReviewAction action) {
    if (_acting || _inspecting) return;
    _acting = true;
    widget.audio.cue('button', tactile: true);
    Navigator.of(context).pop(action);
  }

  Future<void> _inspect(List<SortingEvent> events, int index) async {
    if (_inspecting || _acting) return;
    _inspecting = true;
    widget.audio.cue('button', tactile: true);
    final reducedMotion =
        widget.audio.reducedMotion || MediaQuery.disableAnimationsOf(context);
    try {
      await Navigator.of(context).push<void>(
        PageRouteBuilder(
          settings: const RouteSettings(name: '/waste-catcher/review/item'),
          transitionDuration: reducedMotion
              ? Duration.zero
              : const Duration(milliseconds: 200),
          reverseTransitionDuration: reducedMotion
              ? Duration.zero
              : const Duration(milliseconds: 150),
          pageBuilder: (_, _, _) => _InspectionRoute(
            events: events,
            initialIndex: index,
            items: _itemsById,
            audio: widget.audio,
          ),
          transitionsBuilder: (_, animation, _, child) =>
              FadeTransition(opacity: animation, child: child),
        ),
      );
    } finally {
      _inspecting = false;
    }
  }

  void _selectTab(bool showCoaching) {
    if (showCoaching == _showCoaching) return;
    widget.audio.cue('button', tactile: true);
    setState(() => _showCoaching = showCoaching);
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _eventsByFilter[_filter]!;
    final next = widget.result.completed ? widget.saved?.nextLevel : null;

    return PopScope<ReviewAction>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _finish(ReviewAction.back);
      },
      child: Scaffold(
        backgroundColor: _labDeep,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 580),
              child: Column(
                children: [
                  _LabToolbar(
                    title:
                        'Answer Review · Level ${widget.launch.level.number}',
                    backKey: const ValueKey('review-back-to-results'),
                    backLabel: 'Back to Results',
                    onBack: () => _finish(ReviewAction.back),
                  ),
                  Expanded(
                    child: CustomScrollView(
                      key: const ValueKey('review-scroll'),
                      slivers: [
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
                          sliver: SliverList.list(
                            children: [
                              _DebriefHero(
                                launch: widget.launch,
                                result: widget.result,
                              ),
                              const SizedBox(height: 12),
                              _PerformanceDistributionCard(
                                result: widget.result,
                                analysis: _analysis,
                              ),
                              const SizedBox(height: 12),
                              _ReviewTabs(
                                coaching: _showCoaching,
                                onSelect: _selectTab,
                              ),
                              const SizedBox(height: 12),
                              if (!_showCoaching)
                                _FilterStrip(
                                  active: _filter,
                                  counts: _analysis.filterCounts,
                                  reduceMotion:
                                      widget.audio.reducedMotion ||
                                      MediaQuery.disableAnimationsOf(context),
                                  onSelect: (next) {
                                    if (_filter == next) return;
                                    widget.audio.cue('button', tactile: true);
                                    setState(() => _filter = next);
                                  },
                                ),
                            ],
                          ),
                        ),
                        if (_showCoaching)
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
                            sliver: SliverList.list(
                              children: [
                                if (_analysis.recommendations.isNotEmpty) ...[
                                  _RecommendationsCard(
                                    recommendations: _analysis.recommendations,
                                  ),
                                  const SizedBox(height: 12),
                                ],
                                _CategoryBreakdownCard(analysis: _analysis),
                              ],
                            ),
                          )
                        else if (filtered.isEmpty)
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
                            sliver: SliverToBoxAdapter(
                              child: _EmptyFilterCard(
                                filter: _filter,
                                total: _analysis.totalOutcomes,
                              ),
                            ),
                          )
                        else
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
                            sliver: SliverList.separated(
                              itemCount: filtered.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (_, index) {
                                final event = filtered[index];
                                return _OutcomeEntryCard(
                                  key: ValueKey(
                                    'review-item-${event.runtimeId}-$index',
                                  ),
                                  event: event,
                                  item: _itemsById[event.itemId],
                                  onTap: () => _inspect(filtered, index),
                                );
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                  _ReviewActionFooter(
                    nextLabel: next == null
                        ? null
                        : 'Next Level · ${next.level.number}',
                    onRetry: () => _finish(ReviewAction.retry),
                    onNext: next == null
                        ? null
                        : () => _finish(ReviewAction.nextLevel),
                    onCampaign: () => _finish(ReviewAction.campaign),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const _labDeep = Color(0xFF07181D);
const _labSurface = Color(0xFF102931);
const _labEdge = Color(0xFF315057);
const _coral = Color(0xFFFFAA96);
const _labAsset = 'assets/art/arena/inspection_lab.jpg';

class _LabToolbar extends StatelessWidget {
  const _LabToolbar({
    required this.title,
    required this.backKey,
    required this.backLabel,
    required this.onBack,
  });

  final String title;
  final Key backKey;
  final String backLabel;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 2, 14, 2),
    child: Row(
      children: [
        IconButton(
          key: backKey,
          tooltip: backLabel,
          onPressed: onBack,
          style: IconButton.styleFrom(foregroundColor: GameColors.ink),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        const SizedBox(width: 3),
        Expanded(child: Text(title, style: GameType.text(15, weight: 700))),
        const Icon(Icons.biotech_rounded, size: 23, color: GameColors.gold),
      ],
    ),
  );
}

class _DebriefHero extends StatelessWidget {
  const _DebriefHero({required this.launch, required this.result});

  final PlayRecommendation launch;
  final SortingResult result;

  @override
  Widget build(BuildContext context) {
    final stage = launch.level.definition?.stage?.name ?? 'Sorting Depot';
    final status = result.completed ? 'Mission cleared' : 'Mission incomplete';
    final tint = result.completed ? GameColors.mint : GameColors.gold;
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          const Positioned.fill(child: _LabBackdrop()),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0x77FFCB79)),
              ),
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 166),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 17),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    '${launch.mode.game.name.toUpperCase()} / ${stage.toUpperCase()}',
                    style: outpostLabel(12, color: GameColors.gold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Mission\nDebrief',
                    style: GameType.text(
                      34,
                      weight: 850,
                      height: .96,
                      spacing: -1,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    launch.level.title,
                    style: GameType.text(14, weight: 650),
                  ),
                  const SizedBox(height: 8),
                  _StatusTag(
                    label: status,
                    tint: tint,
                    icon: result.completed
                        ? Icons.flag_rounded
                        : Icons.info_outline_rounded,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LabBackdrop extends StatelessWidget {
  const _LabBackdrop();

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const ColoredBox(color: _labSurface),
      Image.asset(
        _labAsset,
        fit: BoxFit.cover,
        alignment: Alignment.centerRight,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      ),
      const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xF006141A), Color(0xB206141A), Color(0x1806141A)],
            stops: [0, .47, 1],
          ),
        ),
      ),
      const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x2906141A), Color(0x0006141A), Color(0xDF06141A)],
            stops: [0, .42, 1],
          ),
        ),
      ),
    ],
  );
}

class _ReviewTabs extends StatelessWidget {
  const _ReviewTabs({required this.coaching, required this.onSelect});

  final bool coaching;
  final ValueChanged<bool> onSelect;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: const Color(0xFF0C2329),
      border: Border.all(color: _labEdge),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Padding(
      padding: const EdgeInsets.all(3),
      child: Row(
        children: [
          for (final (label, icon, tab) in [
            ('Sorting Log', Icons.fact_check_outlined, false),
            ('Coach Notes', Icons.lightbulb_outline_rounded, true),
          ])
            Expanded(
              child: Semantics(
                selected: coaching == tab,
                child: TextButton(
                  key: ValueKey(tab ? 'review-coaching' : 'review-sorting-log'),
                  style: TextButton.styleFrom(
                    foregroundColor: coaching == tab
                        ? _labDeep
                        : GameColors.muted,
                    backgroundColor: coaching == tab
                        ? GameColors.mint
                        : Colors.transparent,
                    minimumSize: const Size(48, 44),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () => onSelect(tab),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, size: 17),
                      const SizedBox(width: 6),
                      Flexible(child: Text(label, textAlign: TextAlign.center)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class _StatusTag extends StatelessWidget {
  const _StatusTag({
    required this.label,
    required this.tint,
    required this.icon,
  });

  final String label;
  final Color tint;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    decoration: BoxDecoration(
      color: const Color(0xEF102429),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: tint.withValues(alpha: .45)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: tint),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            style: GameType.text(12, weight: 700, color: tint),
          ),
        ),
      ],
    ),
  );
}

class _PerformanceDistributionCard extends StatelessWidget {
  const _PerformanceDistributionCard({
    required this.result,
    required this.analysis,
  });

  final SortingResult result;
  final ReviewAnalysis analysis;

  @override
  Widget build(BuildContext context) {
    final total = analysis.totalOutcomes;
    final accText = total == 0 ? '—' : '${result.accuracy.round()}%';
    final counts = [
      (
        'Correct',
        analysis.filterCounts[ReviewFilter.correct]!,
        GameColors.mint,
        Icons.check_circle_outline_rounded,
      ),
      (
        'Incorrect',
        analysis.filterCounts[ReviewFilter.incorrect]!,
        _coral,
        Icons.error_outline_rounded,
      ),
      (
        'Missed',
        analysis.filterCounts[ReviewFilter.missed]!,
        GameColors.gold,
        Icons.timer_off_outlined,
      ),
    ];
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: _labSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _labEdge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 14,
            runSpacing: 8,
            children: [
              _Readout(compactNumber(result.score), 'SCORE', GameColors.ink),
              _Readout(accText, 'ACCURACY', GameColors.mint),
              _Readout('$total', 'ITEMS', GameColors.ink),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 6,
              child: total == 0
                  ? const ColoredBox(color: Color(0xFF17363E))
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (_, count, tint, _) in counts)
                          if (count > 0)
                            Expanded(
                              flex: count,
                              child: ColoredBox(color: tint),
                            ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.spaceAround,
            spacing: 12,
            runSpacing: 4,
            children: [
              for (final (label, count, tint, icon) in counts)
                _LegendCount(label, count, tint, icon),
            ],
          ),
        ],
      ),
    );
  }
}

class _Readout extends StatelessWidget {
  const _Readout(this.value, this.label, this.tint);

  final String value;
  final String label;
  final Color tint;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        value,
        style: GameType.text(25, weight: 820, color: tint, height: 1),
      ),
      const SizedBox(height: 5),
      Text(label, style: outpostLabel(11)),
    ],
  );
}

class _LegendCount extends StatelessWidget {
  const _LegendCount(this.label, this.count, this.color, this.icon);
  final String label;
  final int count;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Wrap(
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 5,
    children: [
      Icon(icon, size: 13, color: color),
      Text(
        '$count $label',
        style: GameType.text(12, weight: 680, color: GameColors.muted),
      ),
    ],
  );
}

class _CategoryBreakdownCard extends StatelessWidget {
  const _CategoryBreakdownCard({required this.analysis});
  final ReviewAnalysis analysis;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: gamePanel(radius: 16, edge: _labEdge),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Bin performance', style: GameType.text(20, weight: 790)),
        const SizedBox(height: 12),
        for (final perf in analysis.categories) ...[
          _CategoryRow(
            perf: perf,
            isStrongest: analysis.strongestCategory == perf.category,
            isWeakest: analysis.weakestCategory == perf.category,
          ),
          if (perf != analysis.categories.last)
            const Divider(height: 22, color: _labEdge),
        ],
      ],
    ),
  );
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.perf,
    required this.isStrongest,
    required this.isWeakest,
  });

  final CategoryPerformance perf;
  final bool isStrongest;
  final bool isWeakest;

  @override
  Widget build(BuildContext context) {
    final tint = wasteBinColor(perf.category);
    final summary = perf.encountered == 0
        ? 'Not encountered'
        : '${perf.correct} of ${perf.encountered} correct'
              '${perf.incorrect > 0 ? " · ${perf.incorrect} wrong" : ""}'
              '${perf.missed > 0 ? " · ${perf.missed} missed" : ""}';

    return Row(
      children: [
        WasteBinMark(perf.category, size: 34),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    perf.category.label,
                    style: GameType.text(14, weight: 760, color: tint),
                  ),
                  if (isStrongest)
                    _MiniBadge('Best this shift', GameColors.mint),
                  if (isWeakest && !isStrongest)
                    _MiniBadge('Practice', GameColors.orange),
                ],
              ),
              const SizedBox(height: 4),
              Text(summary, style: GameType.text(13, color: GameColors.muted)),
              if (perf.accuracyPercent case final percent?) ...[
                const SizedBox(height: 6),
                ExcludeSemantics(
                  child: LinearProgressIndicator(
                    value: percent / 100,
                    minHeight: 3,
                    borderRadius: BorderRadius.circular(4),
                    backgroundColor: _labEdge,
                    color: tint,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (perf.accuracyPercent case final pct?) ...[
          const SizedBox(width: 8),
          Text(
            '${pct.round()}%',
            style: GameType.text(12.5, weight: 800, color: tint),
          ),
        ],
      ],
    );
  }
}

class _MiniBadge extends StatelessWidget {
  const _MiniBadge(this.text, this.tint);
  final String text;
  final Color tint;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
    decoration: BoxDecoration(
      color: tint.withValues(alpha: .16),
      borderRadius: BorderRadius.circular(5),
      border: Border.all(color: tint.withValues(alpha: .50)),
    ),
    child: Text(text, style: outpostLabel(8.5, color: tint)),
  );
}

class _RecommendationsCard extends StatelessWidget {
  const _RecommendationsCard({required this.recommendations});
  final List<ReviewRecommendation> recommendations;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: gamePanel(
      radius: 15,
      edge: GameColors.mint.withValues(alpha: .32),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const GameGlyph(Glyph.guide, size: 15, color: GameColors.mint),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'NEXT SHIFT BRIEFING',
                style: outpostLabel(13, color: GameColors.mint),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        for (final rec in recommendations)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  rec.title,
                  style: GameType.text(15, weight: 780, color: GameColors.gold),
                ),
                Text(
                  rec.message,
                  style: GameType.text(
                    14,
                    color: GameColors.muted,
                    height: 1.28,
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

class _FilterStrip extends StatelessWidget {
  const _FilterStrip({
    required this.active,
    required this.counts,
    required this.onSelect,
    required this.reduceMotion,
  });

  final ReviewFilter active;
  final Map<ReviewFilter, int> counts;
  final ValueChanged<ReviewFilter> onSelect;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    runSpacing: 6,
    children: [
      for (final filter in ReviewFilter.values)
        _FilterChipButton(
          key: ValueKey('review-filter-${filter.name}'),
          label: switch (filter) {
            ReviewFilter.all => 'All (${counts[filter] ?? 0})',
            ReviewFilter.correct => 'Correct (${counts[filter] ?? 0})',
            ReviewFilter.incorrect => 'Incorrect (${counts[filter] ?? 0})',
            ReviewFilter.missed => 'Missed (${counts[filter] ?? 0})',
          },
          selected: active == filter,
          reduceMotion: reduceMotion,
          tint: switch (filter) {
            ReviewFilter.all => GameColors.ink,
            ReviewFilter.correct => GameColors.mint,
            ReviewFilter.incorrect => _coral,
            ReviewFilter.missed => GameColors.gold,
          },
          onTap: () => onSelect(filter),
        ),
    ],
  );
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
    required this.label,
    required this.selected,
    required this.tint,
    required this.onTap,
    required this.reduceMotion,
    super.key,
  });

  final String label;
  final bool selected;
  final Color tint;
  final VoidCallback onTap;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    child: AnimatedContainer(
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 150),
      decoration: BoxDecoration(
        color: selected ? tint.withValues(alpha: .15) : _labSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: selected ? tint : _labEdge,
          width: selected ? 1.4 : 1,
        ),
      ),
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 42),
          foregroundColor: selected ? tint : GameColors.muted,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          textStyle: GameType.text(12, weight: selected ? 800 : 640),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: Text(label),
      ),
    ),
  );
}

class _EmptyFilterCard extends StatelessWidget {
  const _EmptyFilterCard({required this.filter, required this.total});
  final ReviewFilter filter;
  final int total;

  @override
  Widget build(BuildContext context) {
    final msg = total == 0
        ? 'No sorting outcomes were recorded in this attempt.'
        : switch (filter) {
            ReviewFilter.all => 'No sorting outcomes to display.',
            ReviewFilter.correct =>
              'No correct classifications in this attempt.',
            ReviewFilter.incorrect =>
              'No incorrect classifications in this attempt.',
            ReviewFilter.missed => 'No missed items in this attempt.',
          };
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: gamePanel(radius: 14, edge: const Color(0x337EC2CD)),
      child: Text(
        msg,
        textAlign: TextAlign.center,
        style: GameType.text(13, color: GameColors.muted),
      ),
    );
  }
}

class _OutcomeEntryCard extends StatelessWidget {
  const _OutcomeEntryCard({
    required this.event,
    required this.item,
    required this.onTap,
    super.key,
  });

  final SortingEvent event;
  final WasteItemDefinition? item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (label, icon, tint) = switch (event.outcome) {
      SortOutcome.correct => (
        'Correct',
        Icons.check_circle_outline_rounded,
        GameColors.mint,
      ),
      SortOutcome.incorrect => (
        'Incorrect',
        Icons.error_outline_rounded,
        _coral,
      ),
      SortOutcome.missed => (
        'Missed',
        Icons.timer_off_outlined,
        GameColors.gold,
      ),
    };
    final explanation = _itemExplanation(event, item);
    return Material(
      color: _labSurface,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            border: Border(left: BorderSide(color: tint, width: 3)),
          ),
          padding: const EdgeInsets.fromLTRB(10, 12, 8, 13),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _WasteArtworkThumb(
                asset: event.artworkAsset ?? item?.asset,
                size: 66,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _StatusTag(label: label, icon: icon, tint: tint),
                    const SizedBox(height: 7),
                    Text(event.itemName, style: GameType.text(16, weight: 760)),
                    const SizedBox(height: 7),
                    if (event.selectedBin case final picked?)
                      Text(
                        'Your bin: ${picked.label}',
                        style: GameType.text(13, color: GameColors.muted),
                      ),
                    Text(
                      'Correct bin: ${event.correctBin.label}',
                      style: GameType.text(
                        13,
                        weight: 700,
                        color: wasteBinColor(event.correctBin),
                      ),
                    ),
                    if (explanation != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        explanation,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GameType.text(
                          13,
                          color: GameColors.muted,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right_rounded, color: GameColors.gold),
            ],
          ),
        ),
      ),
    );
  }
}

String? _itemExplanation(SortingEvent event, WasteItemDefinition? item) {
  if (event.explanation.trim().isNotEmpty) return event.explanation;
  final explanation = item?.explanation;
  return explanation == null || explanation.trim().isEmpty ? null : explanation;
}

class _InspectionRoute extends StatefulWidget {
  const _InspectionRoute({
    required this.events,
    required this.initialIndex,
    required this.items,
    required this.audio,
  });

  final List<SortingEvent> events;
  final int initialIndex;
  final Map<String, WasteItemDefinition> items;
  final SortingAudio audio;

  @override
  State<_InspectionRoute> createState() => _InspectionRouteState();
}

class _InspectionRouteState extends State<_InspectionRoute> {
  late int _index = widget.initialIndex;

  void _move(int offset) {
    final next = _index + offset;
    if (next < 0 || next >= widget.events.length) return;
    widget.audio.cue('button', tactile: true);
    setState(() => _index = next);
  }

  @override
  Widget build(BuildContext context) {
    final event = widget.events[_index];
    return Scaffold(
      backgroundColor: _labDeep,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: _ItemInspectionView(
              event: event,
              item: widget.items[event.itemId],
              index: _index,
              total: widget.events.length,
              onBack: () {
                if (ModalRoute.of(context)?.isCurrent != true) return;
                widget.audio.cue('button', tactile: true);
                Navigator.of(context).pop();
              },
              onPrevious: _index > 0 ? () => _move(-1) : null,
              onNext: _index + 1 < widget.events.length ? () => _move(1) : null,
            ),
          ),
        ),
      ),
    );
  }
}

class _ItemInspectionView extends StatelessWidget {
  const _ItemInspectionView({
    required this.event,
    required this.item,
    required this.index,
    required this.total,
    required this.onBack,
    required this.onPrevious,
    required this.onNext,
  });

  final SortingEvent event;
  final WasteItemDefinition? item;
  final int index;
  final int total;
  final VoidCallback onBack;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final (statusLabel, tint, icon) = switch (event.outcome) {
      SortOutcome.correct => (
        'Sorted Correctly',
        GameColors.mint,
        Icons.check_circle_outline_rounded,
      ),
      SortOutcome.incorrect => (
        'Incorrect Classification',
        _coral,
        Icons.error_outline_rounded,
      ),
      SortOutcome.missed => (
        'Missed Item',
        GameColors.gold,
        Icons.timer_off_outlined,
      ),
    };
    final disposal =
        item?.disposalMethod ?? fallbackDisposalMethod(event.correctBin);
    final impact =
        item?.environmentalImpact ??
        fallbackEnvironmentalImpact(event.correctBin);
    final tip = item != null
        ? fallbackRecognitionTip(item!)
        : 'Match the material and condition to ${event.correctBin.label}.';
    final precaution = item?.handlingPrecaution;
    final explanation =
        _itemExplanation(event, item) ??
        'The depot sorts this item as ${event.correctBin.label}. Use the recognition tip and disposal guidance below.';

    return Column(
      children: [
        _LabToolbar(
          title: 'Item Inspection (${index + 1} of $total)',
          backKey: const ValueKey('inspect-back-button'),
          backLabel: 'Back to Sorting Log',
          onBack: onBack,
        ),
        Expanded(
          child: SingleChildScrollView(
            key: ValueKey('inspect-body-$index'),
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Stack(
                        children: [
                          const Positioned.fill(child: _LabBackdrop()),
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Center(
                                  child: CustomPaint(
                                    size: const Size.square(147),
                                    painter: _InspectionDial(tint),
                                    child: SizedBox.square(
                                      dimension: 147,
                                      child: Center(
                                        child: _WasteArtworkThumb(
                                          asset:
                                              event.artworkAsset ?? item?.asset,
                                          size: 110,
                                          framed: false,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  event.itemName,
                                  textAlign: TextAlign.center,
                                  style: GameType.text(24, weight: 830),
                                ),
                                const SizedBox(height: 8),
                                Center(
                                  child: _StatusTag(
                                    label: statusLabel,
                                    tint: tint,
                                    icon: icon,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: gamePanel(
                        radius: 14,
                        edge: tint.withValues(alpha: .42),
                      ),
                      child: Column(
                        children: [
                          if (event.selectedBin case final picked?) ...[
                            _BinComparisonRow(
                              label: 'Your Classification',
                              category: picked,
                              tint: tint,
                            ),
                            const Divider(color: Color(0x287EC2CD), height: 14),
                          ],
                          _BinComparisonRow(
                            label: 'Correct Classification',
                            category: event.correctBin,
                            tint: wasteBinColor(event.correctBin),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _DetailBlock(
                      'WHY IT BELONGS HERE',
                      explanation,
                      GameColors.mint,
                    ),
                    const SizedBox(height: 8),
                    _DetailBlock('RECOGNITION TIP', tip, GameColors.gold),
                    const SizedBox(height: 8),
                    _DetailBlock(
                      'RECOMMENDED DISPOSAL',
                      disposal,
                      wasteBinColor(event.correctBin),
                    ),
                    const SizedBox(height: 8),
                    _DetailBlock(
                      'ENVIRONMENTAL SIGNIFICANCE',
                      impact,
                      GameColors.mint,
                    ),
                    if (precaution != null) ...[
                      const SizedBox(height: 8),
                      _DetailBlock(
                        'HANDLING PRECAUTION',
                        precaution,
                        const Color(0xFFF6A192),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
          decoration: const BoxDecoration(
            color: Color(0xE6081D24),
            border: Border(top: BorderSide(color: Color(0x3D7EC2CD))),
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const ValueKey('inspect-prev'),
                  onPressed: onPrevious,
                  icon: const Icon(Icons.chevron_left_rounded),
                  label: const Text('Previous'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  key: const ValueKey('inspect-next'),
                  onPressed: onNext,
                  icon: const Icon(Icons.chevron_right_rounded),
                  label: const Text('Next'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BinComparisonRow extends StatelessWidget {
  const _BinComparisonRow({
    required this.label,
    required this.category,
    required this.tint,
  });

  final String label;
  final WasteClassification category;
  final Color tint;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      WasteBinMark(category, size: 37),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: GameType.text(11, color: GameColors.muted)),
            Text(
              category.label,
              style: GameType.text(15, weight: 800, color: tint),
            ),
          ],
        ),
      ),
    ],
  );
}

class _InspectionDial extends CustomPainter {
  const _InspectionDial(this.tint);

  final Color tint;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    canvas.drawCircle(
      center,
      radius,
      Paint()..color = _labDeep.withValues(alpha: .78),
    );
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..color = tint.withValues(alpha: .65);
    canvas.drawCircle(center, radius - 5, ring);
    ring.color = tint.withValues(alpha: .28);
    canvas.drawCircle(center, radius - 15, ring);
    for (var index = 0; index < 24; index++) {
      final angle = index * math.pi / 12;
      final direction = Offset(math.cos(angle), math.sin(angle));
      ring.color = tint.withValues(alpha: index.isEven ? .8 : .35);
      canvas.drawLine(
        center + direction * (radius - 6),
        center + direction * (radius - (index.isEven ? 12 : 9)),
        ring,
      );
    }
  }

  @override
  bool shouldRepaint(_InspectionDial oldDelegate) => oldDelegate.tint != tint;
}

class _DetailBlock extends StatelessWidget {
  const _DetailBlock(this.heading, this.body, this.tint);
  final String heading;
  final String body;
  final Color tint;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(13, 12, 13, 14),
    decoration: BoxDecoration(
      color: _labSurface,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: _labEdge),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(heading, style: outpostLabel(12, color: tint)),
        const SizedBox(height: 6),
        Text(
          body,
          style: GameType.text(15, color: GameColors.ink, height: 1.4),
        ),
      ],
    ),
  );
}

class _WasteArtworkThumb extends StatelessWidget {
  const _WasteArtworkThumb({
    required this.asset,
    required this.size,
    this.framed = true,
  });
  final String? asset;
  final double size;
  final bool framed;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    padding: EdgeInsets.all(size * (framed ? .10 : .02)),
    decoration: framed
        ? BoxDecoration(
            gradient: const RadialGradient(
              colors: [Color(0xFF315458), Color(0xFF0A242B)],
            ),
            borderRadius: BorderRadius.circular(size * .24),
            border: Border.all(color: const Color(0x557EC2CD)),
          )
        : null,
    child: asset == null
        ? Icon(Icons.recycling_rounded, color: GameColors.mint, size: size * .5)
        : Image(
            image: wasteArtworkProvider(asset!),
            fit: BoxFit.contain,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) => Icon(
              Icons.recycling_rounded,
              color: GameColors.mint,
              size: size * .5,
            ),
          ),
  );
}

class _ReviewActionFooter extends StatelessWidget {
  const _ReviewActionFooter({
    required this.nextLabel,
    required this.onRetry,
    required this.onNext,
    required this.onCampaign,
  });

  final String? nextLabel;
  final VoidCallback onRetry;
  final VoidCallback? onNext;
  final VoidCallback onCampaign;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(14, 7, 14, 8),
    decoration: const BoxDecoration(
      color: _labDeep,
      border: Border(top: BorderSide(color: _labEdge)),
    ),
    child: Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 4,
      children: [
        FilledButton(
          key: ValueKey(
            onNext == null ? 'review-retry-level' : 'review-next-level',
          ),
          style: FilledButton.styleFrom(
            backgroundColor: onNext == null ? GameColors.gold : GameColors.mint,
            foregroundColor: _labDeep,
            minimumSize: const Size(48, 44),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          ),
          onPressed: onNext ?? onRetry,
          child: Text(nextLabel ?? 'Retry Level', textAlign: TextAlign.center),
        ),
        if (onNext != null)
          _footerLink('Retry Level', 'review-retry-level', onRetry),
        _footerLink('Return to Campaign', 'review-return-campaign', onCampaign),
      ],
    ),
  );

  Widget _footerLink(String label, String key, VoidCallback onTap) =>
      TextButton(
        key: ValueKey(key),
        style: TextButton.styleFrom(
          foregroundColor: GameColors.muted,
          minimumSize: const Size(48, 44),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        ),
        onPressed: onTap,
        child: Text(label, textAlign: TextAlign.center),
      );
}

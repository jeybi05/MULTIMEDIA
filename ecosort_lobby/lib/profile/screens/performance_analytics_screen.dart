import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../guide/models/archive_models.dart';
import '../../models/lobby_data.dart';
import '../../theme/game_theme.dart';
import '../../ui/outpost_style.dart';
import '../../ui/game_controls.dart';
import '../models/profile_models.dart';
import '../services/profile_analytics.dart';
import '../widgets/profile_widgets.dart';

class PerformanceAnalyticsScreen extends StatefulWidget {
  const PerformanceAnalyticsScreen({
    required this.history,
    this.recommendations = const [],
    this.onOpenEcoArchive,
    this.nowUtc,
    super.key,
  });

  final List<GameHistoryEntry> history;
  final List<LearningRecommendation> recommendations;
  final VoidCallback? onOpenEcoArchive;
  final DateTime Function()? nowUtc;

  @override
  State<PerformanceAnalyticsScreen> createState() =>
      _PerformanceAnalyticsScreenState();
}

class _PerformanceAnalyticsScreenState
    extends State<PerformanceAnalyticsScreen> {
  GameMode? _mode;
  PerformancePeriod _period = PerformancePeriod.allTime;
  int? _selectedScoreIndex;
  int? _selectedAccuracyIndex;
  final _analytics = const ProfileAnalyticsService();

  String _heroAssetForMode(GameMode? mode) => switch (mode) {
    GameMode.catcher => 'assets/art/stations/catcher.webp',
    GameMode.maze => 'assets/art/maze/living-maze.jpg',
    GameMode.quiz => 'assets/art/quiz/laboratory.jpg',
    null => hqHeroAsset,
  };

  @override
  Widget build(BuildContext context) {
    final now = (widget.nowUtc ?? () => DateTime.now().toUtc())();
    final filtered = _analytics.filterPerformance(
      widget.history,
      mode: _mode,
      period: _period,
      nowUtc: now,
    );
    final perf = _analytics.computePerformance(filtered);
    final byMode = _analytics.computeModeComparisons(
      widget.history,
      period: _period,
      nowUtc: now,
    );
    final insights = _analytics.computePerformanceInsights(perf, byMode);
    final accent = _mode == null ? GameColors.mint : GameColors.forMode(_mode!);

    final trends = perf.trends;
    final activeScoreIdx = trends.isEmpty
        ? null
        : (_selectedScoreIndex != null && _selectedScoreIndex! < trends.length
              ? _selectedScoreIndex!
              : trends.length - 1);
    final accuracyIndices = [
      for (var i = 0; i < trends.length; i++)
        if (trends[i].accuracy != null) i,
    ];
    final activeAccIdx = accuracyIndices.isEmpty
        ? null
        : (_selectedAccuracyIndex != null &&
                  accuracyIndices.contains(_selectedAccuracyIndex)
              ? _selectedAccuracyIndex!
              : accuracyIndices.last);

    return Scaffold(
      backgroundColor: OutpostColors.ink,
      appBar: outpostAppBar(context, title: 'Performance Analytics'),
      body: OutpostBackdrop(
        child: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
            children: [
              // Cinematic Tideglass Telemetry Hero
              _TelemetryHeroBanner(
                asset: _heroAssetForMode(_mode),
                modeLabelText: _mode == null
                    ? 'All Stations'
                    : modeLabel(_mode!),
                periodLabel: _period.label,
                accent: accent,
                perf: perf,
              ),
              const SizedBox(height: 14),

              // Non-Cropped Discoverable Filters
              _FilterPanel(
                selectedMode: _mode,
                selectedPeriod: _period,
                accent: accent,
                onModeChanged: (m) => setState(() {
                  _mode = m;
                  _selectedScoreIndex = null;
                  _selectedAccuracyIndex = null;
                }),
                onPeriodChanged: (p) => setState(() {
                  _period = p;
                  _selectedScoreIndex = null;
                  _selectedAccuracyIndex = null;
                }),
              ),
              const SizedBox(height: 14),

              // Performance Overview & Supporting Telemetry
              _OverviewSection(perf: perf, accent: accent, period: _period),
              const SizedBox(height: 14),

              // Interactive Score Trend Chart
              _ScoreTrendCard(
                trends: trends,
                selectedIndex: activeScoreIdx,
                accent: accent,
                onSelectIndex: (idx) =>
                    setState(() => _selectedScoreIndex = idx),
              ),
              const SizedBox(height: 14),

              // Interactive Accuracy Trend Chart
              _AccuracyTrendCard(
                trends: trends,
                accuracyIndices: accuracyIndices,
                selectedIndex: activeAccIdx,
                accent: accent,
                onSelectIndex: (idx) =>
                    setState(() => _selectedAccuracyIndex = idx),
              ),
              const SizedBox(height: 14),

              // Session Completion Breakdown
              _CompletionBreakdownCard(perf: perf, accent: accent),
              const SizedBox(height: 14),

              // Game Mode Comparison (Comparable Metrics Only)
              _ModeComparisonCard(byMode: byMode, period: _period),
              const SizedBox(height: 14),

              // Evidence-Based Performance Insights
              _PerformanceInsightsCard(
                insights: insights,
                recommendations: widget.recommendations,
                onOpenEcoArchive: widget.onOpenEcoArchive,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TelemetryHeroBanner extends StatelessWidget {
  const _TelemetryHeroBanner({
    required this.asset,
    required this.modeLabelText,
    required this.periodLabel,
    required this.accent,
    required this.perf,
  });

  final String asset;
  final String modeLabelText;
  final String periodLabel;
  final Color accent;
  final PerformanceSnapshot perf;

  @override
  Widget build(BuildContext context) {
    final accText = perf.overallAccuracy == null
        ? '—'
        : '${perf.overallAccuracy!.round()}%';
    final winText = perf.completionRate == null
        ? '—'
        : '${perf.completionRate!.round()}%';

    return OutpostFrame(
      accent: false,
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          Positioned.fill(child: ProfileArtBackdrop(asset, shade: 0.90)),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: accent.withValues(alpha: 0.5)),
            ),
            padding: const EdgeInsets.all(16),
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
                            'TIDEGLASS TELEMETRY',
                            style: outpostLabel(11, color: accent),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            modeLabelText,
                            style: GameType.text(21, weight: 830, height: 1.1),
                          ),
                          Text(
                            '$periodLabel · ${perf.totalSessions} mission${perf.totalSessions == 1 ? '' : 's'}',
                            style: GameType.text(12.5, color: GameColors.muted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    _HeroGauge(
                      label: 'ACCURACY',
                      valueText: accText,
                      fraction: (perf.overallAccuracy ?? 0) / 100.0,
                      color: GameColors.mint,
                    ),
                    const SizedBox(width: 10),
                    _HeroGauge(
                      label: 'CLEAR RATE',
                      valueText: winText,
                      fraction: (perf.completionRate ?? 0) / 100.0,
                      color: GameColors.gold,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroGauge extends StatelessWidget {
  const _HeroGauge({
    required this.label,
    required this.valueText,
    required this.fraction,
    required this.color,
  });

  final String label;
  final String valueText;
  final double fraction;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 54,
          height: 54,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CircularProgressIndicator(
                value: fraction.clamp(0.0, 1.0),
                strokeWidth: 5,
                backgroundColor: GameColors.deep.withValues(alpha: 0.75),
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
              Text(
                valueText,
                style: GameType.text(12.5, weight: 820, color: GameColors.ink),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: outpostLabel(9, color: color)),
      ],
    );
  }
}

class _FilterPanel extends StatelessWidget {
  const _FilterPanel({
    required this.selectedMode,
    required this.selectedPeriod,
    required this.accent,
    required this.onModeChanged,
    required this.onPeriodChanged,
  });

  final GameMode? selectedMode;
  final PerformancePeriod selectedPeriod;
  final Color accent;
  final ValueChanged<GameMode?> onModeChanged;
  final ValueChanged<PerformancePeriod> onPeriodChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: profileCardDecoration(edge: accent.withValues(alpha: 0.35)),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('STATION FILTER', style: outpostLabel(10.5, color: accent)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _HudFilterChip(
                key: const ValueKey('analytics-mode-all'),
                label: 'Overall',
                selected: selectedMode == null,
                tint: GameColors.mint,
                onTap: () => onModeChanged(null),
              ),
              for (final mode in GameMode.values)
                _HudFilterChip(
                  key: ValueKey('analytics-mode-${mode.name}'),
                  label: modeLabel(mode),
                  selected: selectedMode == mode,
                  tint: GameColors.forMode(mode),
                  onTap: () => onModeChanged(mode),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'TIME WINDOW',
            style: outpostLabel(10.5, color: GameColors.gold),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final period in PerformancePeriod.values)
                _HudFilterChip(
                  key: ValueKey('analytics-period-${period.name}'),
                  label: period.label,
                  selected: selectedPeriod == period,
                  tint: GameColors.gold,
                  onTap: () => onPeriodChanged(period),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HudFilterChip extends StatelessWidget {
  const _HudFilterChip({
    required this.label,
    required this.selected,
    required this.tint,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final Color tint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          constraints: const BoxConstraints(minHeight: 38),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? tint.withValues(alpha: 0.22)
                : GameColors.deep.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: selected ? tint : GameColors.edge,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                Icon(Icons.check_circle_rounded, size: 14, color: tint),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: GameType.text(
                  13,
                  weight: selected ? 760 : 620,
                  color: selected ? GameColors.ink : GameColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OverviewSection extends StatelessWidget {
  const _OverviewSection({
    required this.perf,
    required this.accent,
    required this.period,
  });

  final PerformanceSnapshot perf;
  final Color accent;
  final PerformancePeriod period;

  @override
  Widget build(BuildContext context) {
    final totalActions =
        perf.totalCorrect + perf.totalIncorrect + perf.totalMissed;
    final playTimeText = perf.totalDuration == Duration.zero
        ? '—'
        : '${perf.totalDuration.inMinutes}m ${perf.totalDuration.inSeconds % 60}s';

    return Container(
      decoration: profileCardDecoration(edge: accent.withValues(alpha: 0.42)),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PERFORMANCE OVERVIEW · ${period.label.toUpperCase()}',
            style: outpostLabel(11, color: accent),
          ),
          const SizedBox(height: 10),
          // Primary Highlight Cards
          LayoutBuilder(
            builder: (context, constraints) {
              final tileWidth = (constraints.maxWidth - 16) / 3;
              final compact = tileWidth < 96;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _PrimaryStatBox(
                    width: compact ? (constraints.maxWidth - 8) / 2 : tileWidth,
                    label: 'TOTAL SCORE',
                    value: compactNumber(perf.totalScore),
                    tint: GameColors.mint,
                  ),
                  _PrimaryStatBox(
                    width: compact ? (constraints.maxWidth - 8) / 2 : tileWidth,
                    label: 'BEST SCORE',
                    value: perf.bestScore == null
                        ? '—'
                        : compactNumber(perf.bestScore!),
                    tint: GameColors.gold,
                  ),
                  _PrimaryStatBox(
                    width: compact ? constraints.maxWidth : tileWidth,
                    label: 'AVG SCORE',
                    value: perf.averageScore == null
                        ? '—'
                        : compactNumber(perf.averageScore!.round()),
                    tint: const Color(0xFFA2DFFD),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          // Supporting Readouts
          Wrap(
            spacing: 16,
            runSpacing: 10,
            children: [
              _SubMetric('SESSIONS', '${perf.totalSessions}'),
              _SubMetric(
                'CLEARED',
                '${perf.completedSessions}',
                color: GameColors.mint,
              ),
              _SubMetric(
                'FAILED',
                '${perf.failedSessions}',
                color: const Color(0xFFF8ADA3),
              ),
              _SubMetric('PLAY TIME', playTimeText),
              _SubMetric(
                'CORRECT',
                '${perf.totalCorrect}',
                color: GameColors.mint,
              ),
              _SubMetric(
                'INCORRECT',
                '${perf.totalIncorrect}',
                color: const Color(0xFFF8ADA3),
              ),
              _SubMetric(
                'MISSED',
                '${perf.totalMissed}',
                color: GameColors.orange,
              ),
            ],
          ),
          if (totalActions > 0) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: SizedBox(
                height: 8,
                child: Row(
                  children: [
                    if (perf.totalCorrect > 0)
                      Expanded(
                        flex: perf.totalCorrect,
                        child: Container(color: GameColors.mint),
                      ),
                    if (perf.totalIncorrect > 0)
                      Expanded(
                        flex: perf.totalIncorrect,
                        child: Container(color: const Color(0xFFF8ADA3)),
                      ),
                    if (perf.totalMissed > 0)
                      Expanded(
                        flex: perf.totalMissed,
                        child: Container(color: GameColors.orange),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PrimaryStatBox extends StatelessWidget {
  const _PrimaryStatBox({
    required this.width,
    required this.label,
    required this.value,
    required this.tint,
  });

  final double width;
  final String label;
  final String value;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: GameColors.deep.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tint.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: outpostLabel(9.5, color: tint)),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: GameType.text(19, weight: 830)),
          ),
        ],
      ),
    );
  }
}

class _SubMetric extends StatelessWidget {
  const _SubMetric(this.label, this.value, {this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 86,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: outpostLabel(9.5)),
          const SizedBox(height: 2),
          Text(
            value,
            style: GameType.text(
              15,
              weight: 780,
              color: color ?? GameColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScoreTrendCard extends StatelessWidget {
  const _ScoreTrendCard({
    required this.trends,
    required this.selectedIndex,
    required this.accent,
    required this.onSelectIndex,
  });

  final List<PerformanceTrendPoint> trends;
  final int? selectedIndex;
  final Color accent;
  final ValueChanged<int> onSelectIndex;

  @override
  Widget build(BuildContext context) {
    final maxScore = trends.isEmpty
        ? 100
        : math.max(trends.map((p) => p.score).reduce(math.max), 100);
    final selected = selectedIndex != null && selectedIndex! < trends.length
        ? trends[selectedIndex!]
        : null;

    return Container(
      decoration: profileCardDecoration(
        edge: GameColors.gold.withValues(alpha: 0.35),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'SCORE TREND (RECENT MISSIONS)',
                  style: outpostLabel(11, color: GameColors.gold),
                ),
              ),
              if (trends.isNotEmpty)
                Text(
                  'Tap node to inspect',
                  style: GameType.text(11, color: GameColors.muted),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (trends.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Center(
                child: Text(
                  'No recorded sessions in this filter yet.',
                  style: GameType.text(13.5, color: GameColors.muted),
                ),
              ),
            )
          else ...[
            if (trends.length == 1)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Single recorded mission shown. Complete more missions to trace progression.',
                  style: GameType.text(12, color: GameColors.muted),
                ),
              ),
            SizedBox(
              height: 170,
              width: double.infinity,
              child: LayoutBuilder(
                builder: (context, constraints) => GestureDetector(
                  key: const ValueKey('score-trend-canvas'),
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (details) {
                    final idx = _hitTestPointIndex(
                      details.localPosition.dx,
                      constraints.maxWidth,
                      trends.length,
                      padLeft: 42,
                      padRight: 16,
                    );
                    if (idx != null) onSelectIndex(idx);
                  },
                  child: CustomPaint(
                    painter: _TrendChartPainter(
                      points: trends,
                      values: [for (final p in trends) p.score.toDouble()],
                      maxValue: maxScore.toDouble(),
                      selectedIndex: selectedIndex,
                      lineColor: accent,
                      yAxisLabels: [
                        compactNumber(maxScore),
                        compactNumber((maxScore / 2).round()),
                        '0',
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            // Accessible Point Selector Row
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var i = 0; i < trends.length; i++)
                  InkWell(
                    key: ValueKey('score-node-$i'),
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => onSelectIndex(i),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: selectedIndex == i
                            ? accent.withValues(alpha: 0.25)
                            : GameColors.deep.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: selectedIndex == i ? accent : GameColors.edge,
                        ),
                      ),
                      child: Text(
                        trends[i].label,
                        style: outpostLabel(
                          10,
                          color: selectedIndex == i
                              ? GameColors.ink
                              : GameColors.muted,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            if (selected != null) ...[
              const SizedBox(height: 10),
              _SelectedPointCallout(
                point: selected,
                accent: GameColors.forMode(selected.mode),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _AccuracyTrendCard extends StatelessWidget {
  const _AccuracyTrendCard({
    required this.trends,
    required this.accuracyIndices,
    required this.selectedIndex,
    required this.accent,
    required this.onSelectIndex,
  });

  final List<PerformanceTrendPoint> trends;
  final List<int> accuracyIndices;
  final int? selectedIndex;
  final Color accent;
  final ValueChanged<int> onSelectIndex;

  @override
  Widget build(BuildContext context) {
    final selected = selectedIndex != null && selectedIndex! < trends.length
        ? trends[selectedIndex!]
        : null;
    final hasOmitted = accuracyIndices.length < trends.length;

    return Container(
      decoration: profileCardDecoration(
        edge: const Color(0xFFA2DFFD).withValues(alpha: 0.35),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ACCURACY TREND',
            style: outpostLabel(11, color: const Color(0xFFA2DFFD)),
          ),
          const SizedBox(height: 10),
          if (accuracyIndices.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(
                trends.isEmpty ? 'No recorded sessions in this filter yet.' : 'Accuracy data is unavailable for the recorded sessions in this filter.',
                style: GameType.text(13.5, color: GameColors.muted),
              ),
            )
          else ...[
            if (hasOmitted)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Sessions without item-level accuracy counts are omitted.',
                  style: GameType.text(12, color: GameColors.muted),
                ),
              ),
            SizedBox(
              height: 164,
              width: double.infinity,
              child: LayoutBuilder(
                builder: (context, constraints) => GestureDetector(
                  key: const ValueKey('accuracy-trend-canvas'),
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (details) {
                    final idx = _hitTestPointIndex(
                      details.localPosition.dx,
                      constraints.maxWidth,
                      trends.length,
                      padLeft: 42,
                      padRight: 16,
                    );
                    if (idx != null && trends[idx].accuracy != null) {
                      onSelectIndex(idx);
                    }
                  },
                  child: CustomPaint(
                    painter: _TrendChartPainter(
                      points: trends,
                      values: [for (final p in trends) p.accuracy],
                      maxValue: 100.0,
                      selectedIndex: selectedIndex,
                      lineColor: const Color(0xFFA2DFFD),
                      referenceValue: 80.0,
                      yAxisLabels: const ['100%', '50%', '0%'],
                    ),
                  ),
                ),
              ),
            ),
            if (selected != null) ...[
              const SizedBox(height: 10),
              _SelectedPointCallout(
                point: selected,
                accent: const Color(0xFFA2DFFD),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _SelectedPointCallout extends StatelessWidget {
  const _SelectedPointCallout({required this.point, required this.accent});

  final PerformanceTrendPoint point;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final accLabel = point.accuracy == null
        ? 'Accuracy unavailable'
        : '${point.accuracy!.round()}% accuracy';
    return Container(
      key: const ValueKey('trend-selected-callout'),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: GameColors.deep.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${point.label} · ${modeLabel(point.mode)} · L${point.levelNumber}',
                  style: outpostLabel(10, color: accent),
                ),
                Text(
                  point.levelTitle.isEmpty
                      ? 'Mission ${point.levelNumber}'
                      : point.levelTitle,
                  style: GameType.text(14, weight: 760),
                ),
                Text(
                  '${point.completed ? 'Cleared' : 'Incomplete'} · $accLabel · ${formatProfileDate(point.at)}',
                  style: GameType.text(12, color: GameColors.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${compactNumber(point.score)} pts',
            style: GameType.text(16, weight: 820, color: GameColors.gold),
          ),
        ],
      ),
    );
  }
}

class _CompletionBreakdownCard extends StatelessWidget {
  const _CompletionBreakdownCard({required this.perf, required this.accent});

  final PerformanceSnapshot perf;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final total = perf.totalSessions;
    final rate = perf.completionRate;
    final clearedFrac = total == 0 ? 0.0 : perf.completedSessions / total;

    return Container(
      decoration: profileCardDecoration(edge: accent.withValues(alpha: 0.35)),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'SESSION COMPLETION BREAKDOWN',
            style: outpostLabel(11, color: accent),
          ),
          const SizedBox(height: 12),
          if (total == 0)
            Text(
              'No recorded sessions to break down in this filter.',
              style: GameType.text(13.5, color: GameColors.muted),
            )
          else
            Row(
              children: [
                SizedBox(
                  width: 68,
                  height: 68,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CircularProgressIndicator(
                        value: clearedFrac,
                        strokeWidth: 7,
                        backgroundColor: const Color(0xFFF8ADA3)
                            .withValues(alpha: 0.3),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          GameColors.mint,
                        ),
                      ),
                      Text(
                        rate == null ? '—' : '${rate.round()}%',
                        style: GameType.text(15, weight: 830),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _BreakdownRow(
                        label: 'Cleared Missions',
                        count: perf.completedSessions,
                        color: GameColors.mint,
                      ),
                      const SizedBox(height: 6),
                      _BreakdownRow(
                        label: 'Failed / Incomplete',
                        count: perf.failedSessions,
                        color: const Color(0xFFF8ADA3),
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: SizedBox(
                          height: 8,
                          child: Row(
                            children: [
                              if (perf.completedSessions > 0)
                                Expanded(
                                  flex: perf.completedSessions,
                                  child: Container(color: GameColors.mint),
                                ),
                              if (perf.failedSessions > 0)
                                Expanded(
                                  flex: perf.failedSessions,
                                  child: Container(
                                    color: const Color(0xFFF8ADA3),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(label, style: GameType.text(13.5))),
        Text('$count', style: GameType.text(14, weight: 800, color: color)),
      ],
    );
  }
}

class _ModeComparisonCard extends StatelessWidget {
  const _ModeComparisonCard({required this.byMode, required this.period});

  final Map<GameMode, PerformanceSnapshot> byMode;
  final PerformancePeriod period;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: profileCardDecoration(
        edge: GameColors.mint.withValues(alpha: 0.35),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'GAME MODE COMPARISON · ${period.label.toUpperCase()}',
            style: outpostLabel(11, color: GameColors.mint),
          ),
          const SizedBox(height: 4),
          Text(
            'Compared using accuracy and completion rate (each station has its own scoring scale).',
            style: GameType.text(12, color: GameColors.muted),
          ),
          const SizedBox(height: 12),
          for (final mode in GameMode.values) ...[
            _ModeComparisonRow(mode: mode, stats: byMode[mode]!),
            if (mode != GameMode.values.last) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _ModeComparisonRow extends StatelessWidget {
  const _ModeComparisonRow({required this.mode, required this.stats});

  final GameMode mode;
  final PerformanceSnapshot stats;

  @override
  Widget build(BuildContext context) {
    final tint = GameColors.forMode(mode);
    final acc = stats.overallAccuracy;
    final comp = stats.completionRate;

    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: GameColors.deep.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tint.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  modeLabel(mode),
                  style: GameType.text(14.5, weight: 780, color: tint),
                ),
              ),
              Text(
                '${stats.totalSessions} run${stats.totalSessions == 1 ? '' : 's'}',
                style: GameType.text(12.5, color: GameColors.muted),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (stats.totalSessions == 0)
            Text(
              'No recorded missions in this period.',
              style: GameType.text(12.5, color: GameColors.muted),
            )
          else ...[
            _ProgressMetricBar(
              label: 'Accuracy',
              valueText: acc == null ? '—' : '${acc.round()}%',
              fraction: (acc ?? 0) / 100.0,
              color: tint,
            ),
            const SizedBox(height: 6),
            _ProgressMetricBar(
              label: 'Clear Rate',
              valueText: comp == null ? '—' : '${comp.round()}%',
              fraction: (comp ?? 0) / 100.0,
              color: GameColors.gold,
            ),
          ],
        ],
      ),
    );
  }
}

class _ProgressMetricBar extends StatelessWidget {
  const _ProgressMetricBar({
    required this.label,
    required this.valueText,
    required this.fraction,
    required this.color,
  });

  final String label;
  final String valueText;
  final double fraction;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 72,
          child: Text(label, style: GameType.text(12, color: GameColors.muted)),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: fraction.clamp(0.0, 1.0),
              minHeight: 7,
              backgroundColor: GameColors.surface,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 38,
          child: Text(
            valueText,
            textAlign: TextAlign.right,
            style: GameType.text(12.5, weight: 780),
          ),
        ),
      ],
    );
  }
}

class _PerformanceInsightsCard extends StatelessWidget {
  const _PerformanceInsightsCard({
    required this.insights,
    required this.recommendations,
    this.onOpenEcoArchive,
  });

  final PerformanceInsightReport insights;
  final List<LearningRecommendation> recommendations;
  final VoidCallback? onOpenEcoArchive;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: profileCardDecoration(
        edge: GameColors.lavender.withValues(alpha: 0.4),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PERFORMANCE INSIGHTS',
            style: outpostLabel(11, color: GameColors.lavender),
          ),
          const SizedBox(height: 10),
          if (insights.strongestMode != null) ...[
            _InsightHighlight(
              title: 'STRONGEST STATION',
              value: modeLabel(insights.strongestMode!),
              color: GameColors.mint,
              icon: Icons.workspace_premium_rounded,
            ),
            const SizedBox(height: 8),
          ],
          if (insights.practiceMode != null) ...[
            _InsightHighlight(
              title: 'NEEDS ADDITIONAL PRACTICE',
              value: modeLabel(insights.practiceMode!),
              color: GameColors.orange,
              icon: Icons.trending_up_rounded,
            ),
            const SizedBox(height: 8),
          ],
          for (final note in insights.observations) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.auto_graph_rounded,
                    size: 16,
                    color: GameColors.lavender,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      note,
                      style: GameType.text(
                        13,
                        color: GameColors.ink,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (recommendations.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'RECOMMENDED ARCHIVE REVIEW',
              style: outpostLabel(10, color: GameColors.gold),
            ),
            const SizedBox(height: 6),
            for (final rec in recommendations.take(2))
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '• ${rec.title}: ${rec.description}',
                  style: GameType.text(12.5, color: GameColors.muted),
                ),
              ),
          ],
          if (onOpenEcoArchive != null) ...[
            const SizedBox(height: 10),
            GameAction(
              'Study in Eco Archive',
              key: const ValueKey('analytics-open-archive'),
              tint: GameColors.lavender,
              onPressed: onOpenEcoArchive!,
              branded: true,
            ),
          ],
        ],
      ),
    );
  }
}

class _InsightHighlight extends StatelessWidget {
  const _InsightHighlight({
    required this.title,
    required this.value,
    required this.color,
    required this.icon,
  });

  final String title;
  final String value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: outpostLabel(9.5, color: color)),
                Text(value, style: GameType.text(14.5, weight: 780)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

int? _hitTestPointIndex(
  double dx,
  double width,
  int count, {
  required double padLeft,
  required double padRight,
}) {
  if (count <= 0) return null;
  if (count == 1) return 0;
  final plotW = math.max(1.0, width - padLeft - padRight);
  var bestIdx = 0;
  var bestDist = double.infinity;
  for (var i = 0; i < count; i++) {
    final x = padLeft + (plotW * i / (count - 1));
    final d = (dx - x).abs();
    if (d < bestDist) {
      bestDist = d;
      bestIdx = i;
    }
  }
  return bestIdx;
}

class _TrendChartPainter extends CustomPainter {
  const _TrendChartPainter({
    required this.points,
    required this.values,
    required this.maxValue,
    required this.selectedIndex,
    required this.lineColor,
    required this.yAxisLabels,
    this.referenceValue,
  });

  final List<PerformanceTrendPoint> points;
  final List<double?> values;
  final double maxValue;
  final int? selectedIndex;
  final Color lineColor;
  final List<String> yAxisLabels;
  final double? referenceValue;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    const padLeft = 42.0;
    const padRight = 16.0;
    const padTop = 14.0;
    const padBottom = 26.0;

    final plotW = math.max(1.0, size.width - padLeft - padRight);
    final plotH = math.max(1.0, size.height - padTop - padBottom);
    final ceiling = math.max(1.0, maxValue);

    final gridPaint = Paint()
      ..color = GameColors.edge.withValues(alpha: 0.45)
      ..strokeWidth = 1;

    for (var i = 0; i <= 2; i++) {
      final y = padTop + (plotH * i / 2);
      canvas.drawLine(
        Offset(padLeft, y),
        Offset(size.width - padRight, y),
        gridPaint,
      );
      if (i < yAxisLabels.length) {
        _drawText(
          canvas,
          yAxisLabels[i],
          Offset(0, y - 6),
          maxWidth: padLeft - 6,
          align: TextAlign.right,
          color: GameColors.muted,
          fontSize: 10,
        );
      }
    }

    if (referenceValue != null) {
      final refY =
          padTop + plotH * (1 - (referenceValue! / ceiling).clamp(0.0, 1.0));
      final refPaint = Paint()
        ..color = GameColors.mint.withValues(alpha: 0.45)
        ..strokeWidth = 1.2;
      for (double x = padLeft; x < size.width - padRight; x += 8) {
        canvas.drawLine(
          Offset(x, refY),
          Offset(math.min(x + 4, size.width - padRight), refY),
          refPaint,
        );
      }
    }

    final offsets = <Offset?>[];
    for (var i = 0; i < points.length; i++) {
      final v = values[i];
      if (v == null) {
        offsets.add(null);
        continue;
      }
      final x = points.length == 1
          ? padLeft + plotW / 2
          : padLeft + (plotW * i / (points.length - 1));
      final y = padTop + plotH * (1 - (v / ceiling).clamp(0.0, 1.0));
      offsets.add(Offset(x, y));
    }

    // Draw line segments & subtle area fill across consecutive non-null points
    final segments = <List<Offset>>[];
    var current = <Offset>[];
    for (final pt in offsets) {
      if (pt != null) {
        current.add(pt);
      } else if (current.isNotEmpty) {
        segments.add(current);
        current = <Offset>[];
      }
    }
    if (current.isNotEmpty) segments.add(current);

    for (final seg in segments) {
      if (seg.length > 1) {
        final fillPath = Path()..moveTo(seg.first.dx, padTop + plotH);
        for (final pt in seg) {
          fillPath.lineTo(pt.dx, pt.dy);
        }
        fillPath.lineTo(seg.last.dx, padTop + plotH);
        fillPath.close();

        final fillPaint = Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              lineColor.withValues(alpha: 0.28),
              lineColor.withValues(alpha: 0.02),
            ],
          ).createShader(Rect.fromLTWH(padLeft, padTop, plotW, plotH));
        canvas.drawPath(fillPath, fillPaint);

        final linePaint = Paint()
          ..color = lineColor
          ..strokeWidth = 2.6
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round;
        final path = Path()..moveTo(seg.first.dx, seg.first.dy);
        for (var i = 1; i < seg.length; i++) {
          path.lineTo(seg[i].dx, seg[i].dy);
        }
        canvas.drawPath(path, linePaint);
      }
    }

    // X-axis labels (thin automatically when > 5 points)
    final step = points.length <= 5 ? 1 : 2;
    for (var i = 0; i < points.length; i++) {
      final showLabel = i == 0 || i == points.length - 1 || i % step == 0;
      if (!showLabel) continue;
      final x = points.length == 1
          ? padLeft + plotW / 2
          : padLeft + (plotW * i / (points.length - 1));
      _drawText(
        canvas,
        points[i].label,
        Offset(x - 16, padTop + plotH + 7),
        maxWidth: 32,
        align: TextAlign.center,
        color: selectedIndex == i ? GameColors.ink : GameColors.muted,
        fontSize: 10,
      );
    }

    // Nodes
    for (var i = 0; i < offsets.length; i++) {
      final pt = offsets[i];
      if (pt == null) continue;
      final isSel = selectedIndex == i;
      if (isSel) {
        canvas.drawCircle(
          pt,
          9,
          Paint()..color = lineColor.withValues(alpha: 0.25),
        );
      }
      canvas.drawCircle(
        pt,
        isSel ? 5.5 : 4.2,
        Paint()..color = isSel ? GameColors.gold : lineColor,
      );
      canvas.drawCircle(
        pt,
        isSel ? 2.2 : 1.6,
        Paint()..color = GameColors.deep,
      );
    }
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset offset, {
    required double maxWidth,
    required TextAlign align,
    required Color color,
    required double fontSize,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
        ),
      ),
      textAlign: align,
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout(minWidth: maxWidth, maxWidth: maxWidth);
    painter.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(_TrendChartPainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.lineColor != lineColor ||
      oldDelegate.maxValue != maxValue;
}

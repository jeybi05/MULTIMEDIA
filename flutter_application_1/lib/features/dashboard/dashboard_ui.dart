part of '../../main.dart';

extension _DashboardUi on _AdminDashboardState {
  Widget _overview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        _dashboardHeader(),
        _dashboardDataView(
          (snapshot) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              _dashboardQuickActions(snapshot),
              const Text(
                'Dashboard summary',
                style: TextStyle(
                  color: _adminRail,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              _dashboardMetrics(snapshot),
              _dashboardCharts(snapshot),
              _dashboardActivity(snapshot),
            ],
          ),
        ),
      ],
    );
  }

  Widget _dashboardDetails() => _dashboardDataView(_dashboardActivity);

  Widget _dashboardDataView(Widget Function(_DashboardSnapshot?) content) {
    return FutureBuilder<_DashboardSnapshot?>(
      future: _dashboardRequest,
      builder: (context, result) {
        final pending = result.connectionState == ConnectionState.waiting;
        final snapshot = result.connectionState == ConnectionState.done
            ? result.data
            : null;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            _dashboardFilters(),
            if (_usesSupabaseDashboard && snapshot != null)
              const Text(
                'Supabase · Player registrations, latest sign-ins, and online quiz submissions · UTC',
                style: TextStyle(color: _adminRailSelected),
              ),
            if (pending)
              const LinearProgressIndicator(
                semanticsLabel: 'Loading dashboard records',
              )
            else if (snapshot == null)
              _dashboardDataNotice(
                _dashboardRequest == null
                    ? 'Connect a dashboard backend to see records here.'
                    : 'Dashboard records could not be loaded. Check the connection and try again.',
              ),
            content(snapshot),
          ],
        );
      },
    );
  }

  Widget _dashboardDataNotice(String message) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _expeditionMint,
        border: Border.all(color: _expeditionLine),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: _adminRailSelected,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message, style: const TextStyle(color: _adminRail)),
          ),
        ],
      ),
    );
  }

  Widget _dashboardFilters() {
    final range = _dashboardDateRange;
    final labels = MaterialLocalizations.of(context);

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: 6,
      spacing: 16,
      children: [
        SizedBox(
          width: 230,
          child: _dashboardSelector(
            key: const ValueKey('dashboard-period'),
            label: 'Date range',
            value: _dashboardPeriod,
            values: _DashboardPeriod.values,
            text: (option) => option.label,
            onChanged: _changeDashboardPeriod,
          ),
        ),
        Text(
          '${labels.formatShortDate(range.start)} – ${labels.formatShortDate(range.end)}',
          style: const TextStyle(color: _muted, fontWeight: FontWeight.w600),
        ),
        if (_dashboardRequest != null)
          TextButton.icon(
            onPressed: () => _update(_loadDashboard),
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Refresh data'),
          ),
      ],
    );
  }

  Widget _dashboardHeader() {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: _adminRail,
        borderRadius: BorderRadius.all(Radius.circular(16)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            Positioned.fill(
              child: FractionallySizedBox(
                alignment: Alignment.centerRight,
                widthFactor: .55,
                child: Image.asset(
                  'assets/expedition/lagoon.jpg',
                  fit: BoxFit.cover,
                  alignment: const Alignment(0, -.45),
                  excludeFromSemantics: true,
                ),
              ),
            ),
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [_adminRail, Color(0xF6092E32), Color(0x73092E32)],
                    stops: [0, .58, 1],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(22),
              child: Align(
                alignment: Alignment.centerLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 510),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'System Overview',
                        style: TextStyle(
                          color: _adminEmerald,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 7),
                      const Text(
                        'Keep the learning loop moving.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Monitor player activity, game results, progression, and rewards across EcoSort.',
                        style: TextStyle(
                          color: _adminRailText,
                          fontSize: 14,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: () =>
                            _openAdminSection(_AdminModule.reports),
                        icon: const Icon(Icons.description_outlined, size: 15),
                        label: const Text('View Reports'),
                        style: FilledButton.styleFrom(
                          backgroundColor: _adminEmerald,
                          foregroundColor: _adminRail,
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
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

  Widget _dashboardQuickActions(_DashboardSnapshot? snapshot) {
    final actions = [
      (
        'Add Waste Item',
        Icons.recycling_rounded,
        () {
          _openAdminSection(_AdminModule.waste);
          _addWasteFromDashboard();
        },
      ),
      (
        'Create Quiz Question',
        Icons.quiz_outlined,
        () {
          _openAdminSection(_AdminModule.quiz, 'Question Bank');
          _editQuizQuestion();
        },
      ),
      (
        'Configure Level',
        Icons.layers_outlined,
        () => _openAdminSection(_AdminModule.levels, 'Levels'),
      ),
      (
        'Add Shop Item',
        Icons.storefront_outlined,
        () => _openAdminSection(_AdminModule.shop, 'Cosmetic Catalog'),
      ),
      (
        'Create Daily Challenge',
        Icons.event_outlined,
        () => _openAdminSection(_AdminModule.dailyChallenges, 'Templates'),
      ),
      (
        'Publish Announcement',
        Icons.campaign_outlined,
        () => _openAdminSection(_AdminModule.announcements, 'In-App Notices'),
      ),
    ];
    return _dashboardPanel(
      title: 'Quick actions',
      subtitle: 'Open a management workspace or export the dashboard summary.',
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (label, icon, open) in actions)
            OutlinedButton.icon(
              onPressed: open,
              icon: Icon(icon, size: 16),
              label: Text(label),
            ),
          FilledButton.icon(
            onPressed: snapshot == null || snapshot.summary.isEmpty
                ? null
                : () => _generateDashboardReport(snapshot),
            icon: const Icon(Icons.download_outlined, size: 16),
            label: const Text('Generate Report'),
          ),
        ],
      ),
    );
  }

  Future<void> _generateDashboardReport(_DashboardSnapshot snapshot) async {
    final range = _dashboardDateRange;
    final csv = [
      'From,To,Metric,Value',
      for (final metric in _DashboardSummary.values)
        if (snapshot.summary[metric] case final value?)
          '${_dashboardDate(range.start)},${_dashboardDate(range.end)},${metric.label},$value',
    ].join('\r\n');
    await Clipboard.setData(ClipboardData(text: csv));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Dashboard summary CSV copied to clipboard.'),
      ),
    );
  }

  Widget _dashboardMetrics(_DashboardSnapshot? snapshot) {
    const supabaseMetrics = {
      _DashboardSummary.totalRegisteredPlayers,
      _DashboardSummary.activePlayers,
      _DashboardSummary.newPlayers,
      _DashboardSummary.onlineQuizAttempts,
      _DashboardSummary.onlineQuizAccuracy,
    };
    final metrics = _DashboardSummary.values.where(
      (metric) => _usesSupabaseDashboard
          ? supabaseMetrics.contains(metric)
          : (metric != _DashboardSummary.onlineQuizAttempts &&
                    metric != _DashboardSummary.onlineQuizAccuracy) ||
                snapshot?.summary.containsKey(metric) == true,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = switch (constraints.maxWidth) {
          >= 820 => 4,
          >= 560 => 3,
          >= 300 => 2,
          _ => 1,
        };
        const gap = 10.0;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final metric in metrics)
              SizedBox(
                width: width,
                child: _DashboardSummaryCard(
                  key: ValueKey('dashboard-summary-${metric.name}'),
                  metric: metric,
                  value: snapshot?.summary[metric],
                  formatNumber: _formatReportNumber,
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _dashboardCharts(_DashboardSnapshot? snapshot) {
    final chart = _selectedDashboardChart;
    final points = snapshot?.charts[chart];
    return _dashboardPanel(
      title: 'Interactive charts',
      subtitle: 'Select a chart, then select a bar to inspect its value.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          _dashboardSelector(
            key: const ValueKey('dashboard-chart'),
            label: 'Chart',
            value: chart,
            values: _DashboardChart.values,
            text: (option) => option.label,
            onChanged: (option) {
              if (option != null) {
                _update(() => _selectedDashboardChart = option);
              }
            },
          ),
          if (points == null || points.isEmpty)
            _dashboardEmpty(
              points == null
                  ? '${chart.label} data is unavailable.'
                  : 'No records for ${chart.label.toLowerCase()} in this period.',
            )
          else
            _DashboardPlot(
              key: ValueKey((chart, points)),
              chart: chart,
              points: points,
            ),
        ],
      ),
    );
  }

  Widget _dashboardActivity(_DashboardSnapshot? snapshot) {
    final category = _selectedDashboardActivity;
    final events = snapshot?.activity[category];
    final labels = MaterialLocalizations.of(context);
    return _dashboardPanel(
      title: 'Recent activity',
      subtitle: 'Browse events by category for the selected period.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          _dashboardSelector(
            key: const ValueKey('dashboard-activity'),
            label: 'Activity category',
            value: category,
            values: _DashboardActivity.values,
            text: (option) => option.label,
            onChanged: (option) {
              if (option != null) {
                _update(() => _selectedDashboardActivity = option);
              }
            },
          ),
          if (events == null || events.isEmpty)
            _dashboardEmpty(
              events == null
                  ? '${category.label} data is unavailable.'
                  : category.emptyMessage,
            )
          else
            for (final event in events)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                tileColor: _background,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                title: Text(
                  event.title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  [
                    labels.formatShortDate(
                      _usesSupabaseDashboard
                          ? event.occurredAt.toUtc()
                          : event.occurredAt.toLocal(),
                    ),
                    if (event.detail case final detail? when detail.isNotEmpty)
                      detail,
                  ].join(' · '),
                ),
              ),
        ],
      ),
    );
  }

  Widget _dashboardPanel({
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return Material(
      color: _surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(11),
        side: const BorderSide(color: _border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            _PanelTitle(title: title, subtitle: subtitle),
            child,
          ],
        ),
      ),
    );
  }

  Widget _dashboardEmpty(String message) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Text(message, style: const TextStyle(color: _muted)),
    );
  }

  Widget _dashboardSelector<T>({
    required Key key,
    required String label,
    required T value,
    required List<T> values,
    required String Function(T) text,
    required ValueChanged<T?> onChanged,
  }) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(9)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          key: key,
          value: value,
          isExpanded: true,
          onChanged: onChanged,
          items: [
            for (final option in values)
              DropdownMenuItem(
                value: option,
                child: Text(text(option), overflow: TextOverflow.ellipsis),
              ),
          ],
        ),
      ),
    );
  }
}

class _DashboardSummaryCard extends StatelessWidget {
  const _DashboardSummaryCard({
    super.key,
    required this.metric,
    required this.value,
    required this.formatNumber,
  });

  final _DashboardSummary metric;
  final num? value;
  final String Function(int) formatNumber;

  @override
  Widget build(BuildContext context) {
    final total = value;
    return Container(
      constraints: const BoxConstraints(minHeight: 114),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            metric.icon,
            color: metric.reward ? const Color(0xFF9D6118) : _adminRailSelected,
            size: 20,
          ),
          const SizedBox(height: 6),
          Text(
            total == null ? '—' : metric.display(total, formatNumber),
            semanticsLabel: total == null ? 'Unavailable' : null,
            style: const TextStyle(
              color: _adminRail,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            metric.label,
            style: const TextStyle(
              color: _adminRail,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardPlot extends StatefulWidget {
  const _DashboardPlot({super.key, required this.chart, required this.points});

  final _DashboardChart chart;
  final List<_DashboardPoint> points;

  @override
  State<_DashboardPlot> createState() => _DashboardPlotState();
}

class _DashboardPlotState extends State<_DashboardPlot> {
  static const _spentColor = Color(0xFFB87826);
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    final chart = widget.chart;
    final points = widget.points;
    final maximum = points.fold<num>(chart.percentage ? 100 : 1, (max, point) {
      final higher = point.value > (point.comparison ?? 0)
          ? point.value
          : (point.comparison ?? 0);
      return higher > max ? higher : max;
    });
    final current = points[_selected];
    final comparative = chart == _DashboardChart.ecoCoins;
    final summary = comparative
        ? '${current.label} · Earned ${chart.display(current.value)} · Spent ${current.comparison == null ? 'unavailable' : chart.display(current.comparison!)}'
        : '${current.label} · ${chart.display(current.value)}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          summary,
          style: const TextStyle(
            color: _adminRail,
            fontWeight: FontWeight.w800,
          ),
        ),
        if (comparative) ...[
          const SizedBox(height: 6),
          const Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              Text('● Earned', style: TextStyle(color: _adminRailSelected)),
              Text('● Spent', style: TextStyle(color: _spentColor)),
            ],
          ),
        ],
        const SizedBox(height: 10),
        SizedBox(
          height: 146,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final minimum = points.length * 76.0;
              final width = constraints.maxWidth > minimum
                  ? constraints.maxWidth
                  : minimum;
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: width,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (index, point) in points.indexed)
                        Expanded(
                          child: Tooltip(
                            message:
                                '${point.label} · ${chart.display(point.value)}',
                            child: Semantics(
                              selected: index == _selected,
                              child: Material(
                                color: index == _selected
                                    ? _expeditionMint
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(8),
                                child: InkWell(
                                  onTap: () =>
                                      setState(() => _selected = index),
                                  borderRadius: BorderRadius.circular(8),
                                  child: Padding(
                                    padding: const EdgeInsets.all(5),
                                    child: Column(
                                      children: [
                                        Expanded(
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              _bar(
                                                point.value,
                                                maximum,
                                                _adminRailSelected,
                                              ),
                                              if (point.comparison
                                                  case final spent?
                                                  when comparative) ...[
                                                const SizedBox(width: 4),
                                                _bar(
                                                  spent,
                                                  maximum,
                                                  _spentColor,
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          point.label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: _muted,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _bar(num value, num maximum, Color color) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: FractionallySizedBox(
        heightFactor: value / maximum,
        child: Container(
          width: 18,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ),
    );
  }
}

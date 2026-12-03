part of '../../main.dart';

extension _DashboardUi on _AdminDashboardState {
  Widget _overview() => _dashboardDataView(
    (snapshot, state) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 24,
      children: [
        const _DashboardSectionTitle('Dashboard summary'),
        _dashboardMetrics(snapshot, primary: true, state: state),
        _dashboardStations(),
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 880) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: _adminGap,
                children: [
                  _dashboardCharts(snapshot),
                  _dashboardQuickActions(snapshot),
                ],
              );
            }
            return Stack(
              children: [
                const Positioned.fill(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: _adminGap,
                    children: [
                      Expanded(
                        flex: 3,
                        child: _AdminSurface(
                          raised: true,
                          child: SizedBox.expand(
                            key: ValueKey('dashboard-analytics-frame'),
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: _AdminSurface(
                          raised: true,
                          child: SizedBox.expand(
                            key: ValueKey('dashboard-actions-frame'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: _adminGap,
                  children: [
                    Expanded(
                      flex: 3,
                      child: _dashboardCharts(snapshot, framed: false),
                    ),
                    Expanded(
                      flex: 2,
                      child: _dashboardQuickActions(snapshot, framed: false),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
        _dashboardActivity(snapshot),
        _dashboardMetrics(snapshot, primary: false, state: state),
      ],
    ),
  );

  Widget _dashboardDataView(
    Widget Function(_DashboardSnapshot?, _DashboardMetricState) content,
  ) {
    return FutureBuilder<_DashboardSnapshot?>(
      future: _dashboardRequest,
      builder: (context, result) {
        final pending = result.connectionState == ConnectionState.waiting;
        final snapshot = result.connectionState == ConnectionState.done
            ? result.data
            : null;
        final metricState = pending
            ? _DashboardMetricState.loading
            : _dashboardRequest != null && snapshot == null
            ? _DashboardMetricState.error
            : _DashboardMetricState.unavailable;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: _adminGap,
          children: [
            _dashboardFilters(snapshot),
            _dashboardHeader(),
            if (_usesSupabaseDashboard && snapshot != null)
              const Text(
                'Supabase · Player, campaign, learning, and economy records · UTC',
                style: TextStyle(color: _muted, fontSize: 12),
              ),
            if (pending)
              const LinearProgressIndicator(
                semanticsLabel: 'Loading dashboard records',
              )
            else if (snapshot == null)
              _AdminNotice(
                _dashboardRequest == null
                    ? 'Connect a dashboard backend to see records here.'
                    : 'Dashboard records could not be loaded. Check the connection and try again.',
              ),
            content(snapshot, metricState),
          ],
        );
      },
    );
  }

  Widget _dashboardFilters(_DashboardSnapshot? snapshot) {
    final range = _dashboardDateRange;
    final labels = MaterialLocalizations.of(context);
    final updated = snapshot?.fetchedAt;
    final statsDate =
        '${labels.formatShortDate(range.start)} – ${labels.formatShortDate(range.end)}';
    final controls = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 176,
              child: _dashboardSelector(
                key: const ValueKey('dashboard-period'),
                label: 'Date range',
                value: _dashboardPeriod,
                values: _DashboardPeriod.values,
                text: (option) => option.label,
                onChanged: _changeDashboardPeriod,
              ),
            ),
            if (_dashboardRequest != null)
              OutlinedButton.icon(
                onPressed: () => _update(_loadDashboard),
                icon: const Icon(Icons.refresh_rounded, size: 17),
                label: const Text('Refresh data'),
              ),
          ],
        ),
        Text(
          updated == null
              ? statsDate
              : '$statsDate · Updated ${labels.formatTimeOfDay(TimeOfDay.fromDateTime(updated.toLocal()))} local',
          style: const TextStyle(color: _muted, fontSize: 12),
        ),
      ],
    );
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        if (MediaQuery.sizeOf(context).width >= _adminCompactWidth)
          const Text(
            'Dashboard',
            style: TextStyle(
              color: _ink,
              fontFamily: 'Outfit',
              fontSize: 34,
              fontWeight: FontWeight.w700,
              letterSpacing: -.9,
              height: 1.08,
            ),
          ),
        const Text(
          'Track player activity and manage the EcoSort campaign.',
          style: TextStyle(color: _muted, fontSize: 14),
        ),
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 680) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [heading, controls],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          spacing: _adminGap,
          children: [
            Expanded(child: heading),
            controls,
          ],
        );
      },
    );
  }

  Widget _dashboardHeader() => LayoutBuilder(
    builder: (context, constraints) {
      final wide = constraints.maxWidth >= 635;
      return DecoratedBox(
        decoration: const BoxDecoration(
          borderRadius: BorderRadius.all(Radius.circular(19)),
          boxShadow: _adminShadow,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(19),
          child: ColoredBox(
            color: _adminRail,
            child: Stack(
              children: [
                Positioned.fill(
                  left: wide ? constraints.maxWidth * .27 : 0,
                  child: Image.asset(
                    'assets/expedition/lagoon.jpg',
                    fit: BoxFit.cover,
                    alignment: const Alignment(0, -.18),
                    excludeFromSemantics: true,
                  ),
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: wide
                            ? const [
                                Color(0xFF0D3328),
                                Color(0xFF123C2E),
                                Color(0xB5144538),
                                Color(0x080C3029),
                              ]
                            : const [
                                Color(0xFA103B30),
                                Color(0xEC123D33),
                                Color(0xAE123D33),
                              ],
                        stops: wide ? const [0, .34, .56, 1] : const [0, .5, 1],
                      ),
                    ),
                  ),
                ),
                if (wide) ...[
                  Positioned(
                    right: constraints.maxWidth * .067 + 16,
                    bottom: 0,
                    height: 22,
                    width: 175,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          colors: [Color(0xB009251E), Colors.transparent],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: constraints.maxWidth * .067,
                    bottom: 3,
                    height: 169,
                    width: 208,
                    child: Image.asset(
                      'assets/expedition/shelly.png',
                      fit: BoxFit.contain,
                      alignment: Alignment.bottomCenter,
                      excludeFromSemantics: true,
                    ),
                  ),
                ],
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 180),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: wide ? 30 : 20,
                      vertical: 17,
                    ),
                    child: SizedBox(
                      width: wide
                          ? constraints.maxWidth * .50
                          : double.infinity,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        spacing: 8,
                        children: [
                          const Text(
                            'Tideglass Outpost',
                            style: TextStyle(
                              color: _adminEmerald,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              letterSpacing: .25,
                            ),
                          ),
                          Text(
                            'Keep the learning loop moving.',
                            style: TextStyle(
                              color: _adminRailText,
                              fontFamily: 'Outfit',
                              fontSize: wide ? 32 : 26,
                              height: 1.1,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -.55,
                            ),
                          ),
                          const Text(
                            'Review mission activity, learning progress, and quiz performance.',
                            style: TextStyle(
                              color: _adminRailText,
                              fontSize: 14,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 2),
                          FilledButton.icon(
                            onPressed: () =>
                                _openAdminSection(_AdminModule.reports),
                            icon: const Icon(Icons.insights_outlined, size: 16),
                            label: const Text('View Reports'),
                            style: FilledButton.styleFrom(
                              backgroundColor: _adminEmerald,
                              foregroundColor: _adminRail,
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
        ),
      );
    },
  );

  Widget _dashboardStations() => FutureBuilder<_GameCatalog?>(
    future: _gameCatalog,
    builder: (context, result) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          children: [
            const _DashboardSectionTitle('Game stations'),
            TextButton.icon(
              onPressed: () => _openAdminSection(_AdminModule.games),
              icon: const Icon(Icons.tune_rounded, size: 17),
              label: const Text('Game settings overview'),
            ),
          ],
        ),
        if (result.connectionState == ConnectionState.waiting)
          const LinearProgressIndicator(semanticsLabel: 'Loading game stations')
        else if (result.data case final catalog?)
          LayoutBuilder(
            builder: (context, constraints) {
              const gap = 14.0;
              final columns = constraints.maxWidth >= 760
                  ? 3
                  : constraints.maxWidth >= 495
                  ? 2
                  : 1;
              final width =
                  (constraints.maxWidth - (columns - 1) * gap) / columns;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final game in _ManagedGame.values)
                    SizedBox(
                      width: width,
                      child: _DashboardStationCard(
                        game: game,
                        levels: catalog.levels(game),
                        available: _gameService == null
                            ? _general(catalog, game)['available'] as bool?
                            : null,
                        open: () => _openAdminSection(
                          _AdminModule.games,
                          game.nameOnMenu,
                        ),
                      ),
                    ),
                ],
              );
            },
          )
        else
          const _AdminNotice('Game station information is unavailable.'),
      ],
    ),
  );
  Widget _dashboardQuickActions(
    _DashboardSnapshot? snapshot, {
    bool framed = true,
  }) {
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
      subtitle: 'Manage content, campaign settings, and reporting.',
      framed: framed,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 330 ? 2 : 1;
              const gap = 9.0;
              final width =
                  (constraints.maxWidth - (columns - 1) * gap) / columns;
              final connected = widget.supabase != null;
              final details = [
                'Specimen library',
                'Question bank',
                'Campaign rules',
                connected ? 'Cosmetic catalog' : 'Requires Supabase',
                connected ? 'Challenge templates' : 'Requires Supabase',
                connected ? 'Content management' : 'Requires Supabase',
              ];
              const accents = [
                Color(0xFF287956),
                Color(0xFF6541A2),
                Color(0xFF9B551B),
              ];
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final (index, (label, icon, open)) in actions.indexed)
                    SizedBox(
                      width: width,
                      child: _DashboardActionCard(
                        label: label,
                        detail: details[index],
                        icon: icon,
                        color: index < 3
                            ? accents[index]
                            : connected
                            ? _accent
                            : _muted,
                        planned: index >= 3 && !connected,
                        onPressed: open,
                      ),
                    ),
                ],
              );
            },
          ),
          const Divider(),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(46),
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),
            onPressed: snapshot == null || snapshot.summary.isEmpty
                ? null
                : () => _generateDashboardReport(snapshot),
            icon: const Icon(Icons.file_download_outlined, size: 19),
            label: const Row(
              children: [
                Expanded(child: Text('Generate Report')),
                Text('Excel / CSV'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _generateDashboardReport(_DashboardSnapshot snapshot) {
    final range = _dashboardDateRange;
    final zone = _usesSupabaseDashboard ? 'UTC' : 'Local time';
    final start = _dashboardDate(range.start);
    final end = _dashboardDate(range.end);
    final period = '$start to $end ($zone)';
    return _showAdminExportDialog(
      context,
      title: 'Export Dashboard Report',
      summary: period,
      description:
          'Exports the dashboard summary. Live and lifetime metrics are labeled separately. Choose Excel for a formatted report or CSV for raw data.',
      export: ({required workbook}) => unawaited(
        _downloadDashboardReport(
          snapshot,
          start: start,
          end: end,
          zone: zone,
          workbook: workbook,
        ),
      ),
    );
  }

  Future<void> _downloadDashboardReport(
    _DashboardSnapshot snapshot, {
    required String start,
    required String end,
    required String zone,
    required bool workbook,
  }) async {
    return _AdminReportExport(
      name: 'dashboard-$start-to-$end',
      title: 'Dashboard Summary',
      worksheet: 'Dashboard Summary',
      period: '$start to $end ($zone)',
      filters: '',
      headers: const ['Metric', 'Value', 'Scope'],
      rows: [
        for (final metric in _dashboardVisibleMetrics(snapshot))
          [
            metric.label,
            metric.reportValue(
              metric == _DashboardSummary.onlineNow
                  ? _dashboardOnlineCard.currentState?._count
                  : snapshot.summary[metric],
            ),
            metric.reportScope,
          ],
      ],
    ).download(context, workbook: workbook);
  }

  Iterable<_DashboardSummary> _dashboardVisibleMetrics(
    _DashboardSnapshot? snapshot,
  ) {
    const liveMetrics = {
      _DashboardSummary.onlineQuizAttempts,
      _DashboardSummary.onlineQuizAccuracy,
      _DashboardSummary.completedLevels,
      _DashboardSummary.campaignFinishers,
      _DashboardSummary.archiveDiscoveries,
      _DashboardSummary.masteredSpecimens,
      _DashboardSummary.confirmedRewards,
    };
    return _DashboardSummary.values.where(
      (metric) => metric == _DashboardSummary.onlineNow
          ? _usesSupabaseDashboard
          : _usesSupabaseDashboard ||
                !liveMetrics.contains(metric) ||
                snapshot?.summary.containsKey(metric) == true,
    );
  }

  Widget _dashboardMetrics(
    _DashboardSnapshot? snapshot, {
    required bool primary,
    required _DashboardMetricState state,
  }) {
    final visible = _dashboardVisibleMetrics(snapshot);
    final primaryCount = _usesSupabaseDashboard ? 6 : 4;
    final metrics = primary
        ? visible.take(primaryCount)
        : visible.skip(primaryCount);
    if (metrics.isEmpty) return const SizedBox.shrink();
    final grid = LayoutBuilder(
      builder: (context, constraints) {
        final columns = switch (constraints.maxWidth) {
          >= 1460 when primary && _usesSupabaseDashboard => 6,
          >= 880 when primary && _usesSupabaseDashboard => 3,
          >= 880 => 4,
          >= 380 => 2,
          _ => 1,
        };
        return _AdminMetricRows(
          columns: columns,
          cards: [
            for (final metric in metrics)
              if (metric == _DashboardSummary.onlineNow)
                _DashboardOnlineNow(
                  key: _dashboardOnlineCard,
                  database: widget.supabase!,
                  formatNumber: _formatReportNumber,
                )
              else
                _DashboardSummaryCard(
                  key: ValueKey('dashboard-summary-${metric.name}'),
                  metric: metric,
                  value: snapshot?.summary[metric],
                  state: state,
                  formatNumber: _formatReportNumber,
                ),
          ],
        );
      },
    );
    return primary
        ? grid
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              const _DashboardSectionTitle('Supporting metrics'),
              grid,
            ],
          );
  }

  Widget _dashboardCharts(_DashboardSnapshot? snapshot, {bool framed = true}) {
    final chart = _selectedDashboardChart;
    final points = snapshot?.charts[chart];
    final range = _dashboardDateRange;
    final labels = MaterialLocalizations.of(context);
    final series = points == null
        ? null
        : _usesSupabaseDashboard &&
              (chart == _DashboardChart.registrations ||
                  chart == _DashboardChart.onlineQuizAttempts ||
                  chart == _DashboardChart.dailyActivePlayers ||
                  chart == _DashboardChart.gamesPlayed ||
                  chart == _DashboardChart.cosmeticPurchases)
        ? _dailyDashboardPoints(points, range)
        : points;
    final rangeLabel =
        '${labels.formatShortDate(range.start)} – ${labels.formatShortDate(range.end)}';
    final countTotal =
        chart == _DashboardChart.registrations ||
        chart == _DashboardChart.onlineQuizAttempts;
    final total = series?.fold<num>(0, (sum, point) => sum + point.value);
    return _dashboardPanel(
      title: 'Analytics',
      subtitle: _usesSupabaseDashboard ? '$rangeLabel · UTC' : rangeLabel,
      framed: framed,
      headerControl: _dashboardMetricMenu(
        key: const ValueKey('dashboard-chart'),
        label: 'Chart metric',
        value: chart,
        values: _DashboardChart.values,
        text: (option) => option.label,
        onChanged: (option) {
          if (option != null) _update(() => _selectedDashboardChart = option);
        },
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          if (countTotal && total != null)
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 9,
              children: [
                Text(
                  _dashboardNumber(total),
                  style: _adminNumber.copyWith(fontSize: 30, color: _ink),
                ),
                Text(
                  chart == _DashboardChart.registrations
                      ? 'Registrations in this period'
                      : 'Quiz submissions in this period',
                  style: const TextStyle(color: _muted, fontSize: 13),
                ),
              ],
            ),
          if (points == null || points.isEmpty)
            _dashboardEmpty(
              points == null
                  ? '${chart.label} data is unavailable.'
                  : 'No records for ${chart.label.toLowerCase()} in this period.',
            ),
          if (series != null && series.isNotEmpty)
            _DashboardPlot(
              key: ValueKey((chart, snapshot)),
              chart: chart,
              points: series,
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
      subtitle: [
        if (events != null)
          '${events.length} ${events.length == 1 ? 'event shown' : 'events shown'}',
        if (_usesSupabaseDashboard) 'UTC' else 'Local time',
      ].join(' · '),
      headerControl: _dashboardMetricMenu(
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          if (events == null || events.isEmpty)
            _dashboardEmpty(
              events == null
                  ? '${category.label} data is unavailable.'
                  : category.emptyMessage,
            )
          else
            for (final (index, event) in events.indexed) ...[
              if (index > 0) const Divider(),
              _DashboardActivityRow(
                event: event,
                category: category,
                time: _usesSupabaseDashboard
                    ? event.occurredAt.toUtc()
                    : event.occurredAt.toLocal(),
                utc: _usesSupabaseDashboard,
                labels: labels,
              ),
            ],
        ],
      ),
    );
  }

  Widget _dashboardPanel({
    required String title,
    required String subtitle,
    required Widget child,
    Widget? headerControl,
    bool framed = true,
  }) {
    final content = Padding(
      padding: const EdgeInsets.all(_adminInset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          if (headerControl == null)
            _PanelTitle(title: title, subtitle: subtitle)
          else
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 10,
              children: [
                _PanelTitle(title: title, subtitle: subtitle),
                headerControl,
              ],
            ),
          child,
        ],
      ),
    );
    return framed ? _AdminSurface(raised: true, child: content) : content;
  }

  Widget _dashboardMetricMenu<T>({
    required Key key,
    required String label,
    required T value,
    required List<T> values,
    required String Function(T) text,
    required ValueChanged<T?> onChanged,
  }) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 280),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFFEEF5EF),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _border),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Semantics(
          label: label,
          child: DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              key: key,
              isExpanded: true,
              value: value,
              onChanged: onChanged,
              focusColor: const Color(0xFFD9EEE1),
              borderRadius: BorderRadius.circular(12),
              items: [
                for (final option in values)
                  DropdownMenuItem(
                    value: option,
                    child: Text(text(option), overflow: TextOverflow.ellipsis),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _dashboardEmpty(String message) {
    return _AdminNotice(message, icon: Icons.timeline_rounded, inline: true);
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
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 1),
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

class _DashboardSectionTitle extends StatelessWidget {
  const _DashboardSectionTitle(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(title, style: Theme.of(context).textTheme.titleLarge),
  );
}

enum _DashboardMetricState {
  loading('Loading'),
  unavailable('Unavailable'),
  error('Load failed');

  const _DashboardMetricState(this.label);
  final String label;
}

class _DashboardActionCard extends StatelessWidget {
  const _DashboardActionCard({
    required this.label,
    required this.detail,
    required this.icon,
    required this.color,
    required this.planned,
    required this.onPressed,
  });

  final String label, detail;
  final IconData icon;
  final Color color;
  final bool planned;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: detail,
      child: TextButton(
        style:
            TextButton.styleFrom(
              minimumSize: const Size(0, 74),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              alignment: Alignment.centerLeft,
              foregroundColor: _ink,
              backgroundColor: planned
                  ? const Color(0xFFF7F8F5)
                  : const Color(0xFFF9FBF8),
              overlayColor: color.withValues(alpha: .13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
                side: BorderSide(
                  color: planned ? _border : color.withValues(alpha: .25),
                ),
              ),
            ).copyWith(
              side: WidgetStateProperty.resolveWith(
                (states) => BorderSide(
                  color: states.contains(WidgetState.focused)
                      ? color
                      : planned
                      ? _border
                      : color.withValues(alpha: .25),
                  width: states.contains(WidgetState.focused) ? 2 : 1,
                ),
              ),
            ),
        onPressed: onPressed,
        child: Row(
          spacing: 8,
          children: [
            _DashboardBadge(icon: icon, color: color, size: 32),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    detail,
                    style: TextStyle(
                      color: planned ? _muted : color,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              planned ? Icons.arrow_forward_rounded : Icons.north_east_rounded,
              size: 13,
              color: color,
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardBadge extends StatelessWidget {
  const _DashboardBadge({
    required this.icon,
    required this.color,
    this.size = 32,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          _surface,
          Color.alphaBlend(color.withValues(alpha: .19), _surface),
        ],
      ),
      border: Border.all(color: color.withValues(alpha: .22)),
      borderRadius: BorderRadius.circular(size * .29),
      boxShadow: [
        BoxShadow(
          color: color.withValues(alpha: .16),
          blurRadius: 7,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: Icon(icon, color: color, size: size * .53),
  );
}

class _DashboardStationCard extends StatelessWidget {
  const _DashboardStationCard({
    required this.game,
    required this.levels,
    required this.available,
    required this.open,
  });
  final _ManagedGame game;
  final List<_GameLevelRecord> levels;
  final bool? available;
  final VoidCallback open;

  @override
  Widget build(BuildContext context) {
    final (station, icon) = switch (game) {
      _ManagedGame.catcher => ('Sorting Depot', Icons.recycling_rounded),
      _ManagedGame.maze => ('Living Maze', Icons.route_outlined),
      _ManagedGame.quiz => ('Field Laboratory', Icons.auto_stories_outlined),
    };
    return _AdminSurface(
      raised: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 2,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(
                  color: game.color,
                  child: Image.asset(
                    'assets/expedition/games/${game.name}.jpg',
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                    errorBuilder: (_, _, _) => Center(
                      child: Icon(icon, color: Colors.white, size: 32),
                    ),
                  ),
                ),
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x00000000),
                          Color(0x00000000),
                          Color(0xD910221D),
                        ],
                        stops: [0, .55, 1],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 13,
                  right: 13,
                  bottom: 10,
                  child: Text(
                    station,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          ColoredBox(color: game.color, child: const SizedBox(height: 3)),
          Padding(
            padding: const EdgeInsets.fromLTRB(13, 11, 9, 11),
            child: Row(
              spacing: 9,
              children: [
                _DashboardBadge(icon: icon, color: game.color, size: 35),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 3,
                    children: [
                      Text(
                        game.nameOnMenu,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        '${levels.map((level) => level.stage).toSet().length} stages · ${levels.length} levels',
                        style: const TextStyle(color: _muted, fontSize: 12),
                      ),
                      if (available case final enabled?)
                        Text(
                          enabled
                              ? 'Enabled in catalog'
                              : 'Disabled in catalog',
                          style: const TextStyle(color: _muted, fontSize: 12),
                        ),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: 'Manage ${game.nameOnMenu}',
                  onPressed: open,
                  style: IconButton.styleFrom(
                    foregroundColor: game.color,
                    backgroundColor: game.color.withValues(alpha: .10),
                  ),
                  icon: const Icon(Icons.arrow_outward_rounded, size: 18),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardOnlineNow extends StatefulWidget {
  const _DashboardOnlineNow({
    super.key,
    required this.database,
    required this.formatNumber,
  });

  final SupabaseClient database;
  final String Function(int) formatNumber;

  @override
  State<_DashboardOnlineNow> createState() => _DashboardOnlineNowState();
}

class _DashboardOnlineNowState extends State<_DashboardOnlineNow> {
  late final Timer _poll;
  late final AppLifecycleListener _lifecycle;
  bool _loading = false;
  int? _count;
  _DashboardMetricState _status = _DashboardMetricState.loading;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _refresh);
    unawaited(_refresh());
    _poll = Timer.periodic(
      const Duration(seconds: 20),
      (_) => unawaited(_refresh()),
    );
  }

  @override
  void didUpdateWidget(covariant _DashboardOnlineNow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (identical(oldWidget.database, widget.database)) return;
    _count = null;
    _status = _DashboardMetricState.loading;
    unawaited(_refresh());
  }

  Future<void> _refresh() async {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (_loading ||
        lifecycle == AppLifecycleState.hidden ||
        lifecycle == AppLifecycleState.paused ||
        lifecycle == AppLifecycleState.detached) {
      return;
    }
    _loading = true;
    final database = widget.database;
    final roster = await _PlayerService.supabase(database).roster();
    _loading = false;
    if (!mounted) return;
    if (!identical(database, widget.database)) {
      unawaited(_refresh());
      return;
    }
    final players = roster?.players;
    setState(() {
      _count = players == null || players.any((player) => player.online == null)
          ? null
          : {
              for (final player in players)
                if (player.online == true) player.id,
            }.length;
      _status = players == null
          ? _DashboardMetricState.error
          : _DashboardMetricState.unavailable;
    });
  }

  @override
  void dispose() {
    _poll.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _DashboardSummaryCard(
    key: const ValueKey('dashboard-summary-onlineNow'),
    metric: _DashboardSummary.onlineNow,
    value: _count,
    state: _status,
    formatNumber: widget.formatNumber,
  );
}

class _DashboardSummaryCard extends StatelessWidget {
  const _DashboardSummaryCard({
    super.key,
    required this.metric,
    required this.value,
    required this.state,
    required this.formatNumber,
  });

  final _DashboardSummary metric;
  final num? value;
  final _DashboardMetricState state;
  final String Function(int) formatNumber;

  @override
  Widget build(BuildContext context) {
    final total = value;
    final tint = switch (metric) {
      _DashboardSummary.activePlayers => _playerLime,
      _DashboardSummary.newPlayers => _playerGold,
      _DashboardSummary.onlineQuizAttempts ||
      _DashboardSummary.onlineQuizAccuracy => _playerViolet,
      _ when metric.reward => _playerGold,
      _ => _playerTeal,
    };
    final icon = switch (metric) {
      _DashboardSummary.totalRegisteredPlayers => Icons.groups_2_outlined,
      _DashboardSummary.activePlayers => Icons.schedule_rounded,
      _DashboardSummary.newPlayers => Icons.person_add_alt_1_outlined,
      _ => metric.icon,
    };
    final caption = total == null
        ? state.label
        : switch (metric) {
            _DashboardSummary.totalRegisteredPlayers =>
              'All registered accounts',
            _DashboardSummary.activePlayers => 'Recorded activity in period',
            _DashboardSummary.onlineNow => 'Refreshes every 20 seconds',
            _DashboardSummary.campaignFinishers ||
            _DashboardSummary.archiveDiscoveries ||
            _DashboardSummary.masteredSpecimens => 'Lifetime records',
            _DashboardSummary.activeGameModes ||
            _DashboardSummary.publishedLevels ||
            _DashboardSummary.activeDailyChallenges => 'Current configuration',
            _DashboardSummary.onlineQuizAccuracy => 'Correct submitted answers',
            _DashboardSummary.onlineQuizAttempts => 'Graded pilot answers in period',
            _DashboardSummary.averageAccuracy => 'Average of eligible session accuracies',
            _DashboardSummary.confirmedRewards => 'Positive rewards excluding adjustments',
            _DashboardSummary.totalEcoCoinsIssued => 'All positive ledger entries in period',
            _ => 'Selected reporting period',
          };
    return _AdminMetricCard(
      label: metric.label,
      value: total == null ? '—' : metric.display(total, formatNumber),
      detail: caption,
      icon: icon,
      tint: tint,
      excludeValueSemantics: total == null,
    );
  }
}

class _DashboardActivityRow extends StatelessWidget {
  const _DashboardActivityRow({
    required this.event,
    required this.category,
    required this.time,
    required this.utc,
    required this.labels,
  });
  final _DashboardEvent event;
  final _DashboardActivity category;
  final DateTime time;
  final bool utc;
  final MaterialLocalizations labels;

  @override
  Widget build(BuildContext context) {
    final icon = switch (category) {
      _DashboardActivity.registrations => Icons.person_add_alt_1_outlined,
      _DashboardActivity.onlineQuizAttempts => Icons.quiz_outlined,
      _DashboardActivity.cosmeticPurchases => Icons.shopping_bag_outlined,
      _DashboardActivity.achievementUnlocks => Icons.emoji_events_outlined,
      _ => Icons.history_rounded,
    };
    final timestamp =
        '${labels.formatShortDate(time)} · ${labels.formatTimeOfDay(TimeOfDay.fromDateTime(time))}${utc ? ' UTC' : ''}';
    final timeLabel = Text(
      timestamp,
      style: const TextStyle(color: _muted, fontSize: 12),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final inlineTime = constraints.maxWidth >= 560;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              _DashboardBadge(icon: icon, color: _accent, size: 34),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      event.title,
                      style: const TextStyle(
                        color: _ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (event.detail case final detail? when detail.isNotEmpty)
                      Text(
                        detail,
                        style: const TextStyle(color: _muted, fontSize: 13),
                      ),
                    if (!inlineTime) timeLabel,
                  ],
                ),
              ),
              if (inlineTime) timeLabel,
            ],
          );
        },
      ),
    );
  }
}

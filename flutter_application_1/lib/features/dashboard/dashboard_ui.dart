part of '../../main.dart';

extension _DashboardUi on _AdminDashboardState {
  Widget _overview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _dashboardHeader(),
        const SizedBox(height: 16),
        _dashboardMetrics(),
        const SizedBox(height: 16),
        _dashboardCharts(),
        const SizedBox(height: 16),
        _dashboardDetails(),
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
                        'Explore player activity, game results, and content readiness using illustrative records.',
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

  Widget _dashboardMetrics() {
    const sessions = _AdminDashboardState._recentSessions;
    final totalScore = sessions.fold(
      0,
      (total, session) => total + int.parse(session.score.replaceAll(',', '')),
    );
    final metrics = [
      _DashboardMetric(
        '${_players.length}',
        'Registered Players',
        '+ Active',
        Icons.groups_rounded,
        Color(0xFFE7F4E9),
        Color(0xFF21894F),
      ),
      _DashboardMetric(
        '${sessions.map((session) => session.player).toSet().length}',
        'Active Learners',
        'Sample sessions',
        Icons.local_fire_department_rounded,
        Color(0xFFEAF1FF),
        Color(0xFF4382E8),
      ),
      _DashboardMetric(
        '${sessions.length}',
        'Games Played',
        'Sample sessions',
        Icons.track_changes_rounded,
        Color(0xFFFFF2E3),
        Color(0xFFF39A20),
      ),
      _DashboardMetric(
        '${_gameModes.where((mode) => mode.enabled).length}/${_gameModes.length}',
        'Modes Available',
        'Configured',
        Icons.videogame_asset_rounded,
        Color(0xFFF2EAFE),
        Color(0xFF9A62CF),
      ),
      _DashboardMetric(
        '${_wasteItemCatalog.items.length}',
        'Waste Items',
        'Database',
        Icons.recycling_rounded,
        Color(0xFFE7F4E9),
        Color(0xFF21894F),
      ),
      _DashboardMetric(
        _formatReportNumber((totalScore / sessions.length).round()),
        'Avg. Player Score',
        'Average',
        Icons.emoji_events_rounded,
        Color(0xFFFFF2D6),
        Color(0xFF9D6118),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 820
            ? 6
            : constraints.maxWidth >= 570
            ? 3
            : 2;
        const spacing = 12.0;
        final width =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final metric in metrics)
              SizedBox(
                width: width,
                height: 88,
                child: _DashboardMetricCard(metric: metric),
              ),
          ],
        );
      },
    );
  }

  Widget _dashboardCharts() {
    const sessions = _AdminDashboardState._recentSessions;
    final sessionsByDate = <DateTime, int>{};
    final sessionsByMode = <String, int>{};
    for (final session in sessions) {
      final date = _parseReportDate(session.submitted);
      if (date != null) {
        sessionsByDate.update(date, (count) => count + 1, ifAbsent: () => 1);
      }
      sessionsByMode.update(
        session.mode,
        (count) => count + 1,
        ifAbsent: () => 1,
      );
    }
    final recordedDates = sessionsByDate.keys.toList()..sort();
    final days = [
      if (recordedDates.isNotEmpty)
        for (var offset = 6; offset >= 0; offset--)
          recordedDates.last.subtract(Duration(days: offset)),
    ];
    final activityCounts = [
      for (final day in days) (day, sessionsByDate[day] ?? 0),
    ];
    final modeCounts = [
      for (final mode in _gameModes)
        (mode.name, sessionsByMode[mode.name] ?? 0, mode.color),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final activity = _dashboardPanel(
          title: 'Player Activity & Completed Games',
          subtitle: 'Select a day to see its completed rounds.',
          trailing: _StatusPill(
            label: 'Sample Data',
            color: const Color(0xFF53665B),
            background: const Color(0xFFF0F4F1),
            icon: Icons.circle,
          ),
          child: activityCounts.isEmpty
              ? const Text('No sample sessions recorded yet.')
              : SizedBox(
                  height: 168,
                  child: _SessionActivityChart(days: activityCounts),
                ),
        );
        final modes = _dashboardPanel(
          title: 'Game Mode Popularity',
          subtitle: 'Select a game to inspect its share of demo sessions.',
          child: _GameModeChart(counts: modeCounts),
        );
        if (constraints.maxWidth < 760) {
          return Column(
            children: [activity, const SizedBox(height: 14), modes],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 2, child: activity),
            const SizedBox(width: 14),
            Expanded(flex: 1, child: modes),
          ],
        );
      },
    );
  }

  Widget _dashboardDetails() {
    return Column(
      children: [
        _recentSessionsPanel(),
        const SizedBox(height: 14),
        _workspacePulsePanel(),
      ],
    );
  }

  Widget _dashboardPanel({
    required String title,
    required String subtitle,
    required Widget child,
    Widget? trailing,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: _border),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            child: Row(
              children: [
                Expanded(
                  child: _PanelTitle(title: title, subtitle: subtitle),
                ),
                ?trailing,
              ],
            ),
          ),
          const Divider(height: 1, color: _border),
          Padding(padding: const EdgeInsets.all(12), child: child),
        ],
      ),
    );
  }

  Widget _recentSessionsPanel() {
    return _dashboardPanel(
      title: 'Recent Game Sessions',
      subtitle: 'Illustrative game results for the demo workspace',
      trailing: TextButton.icon(
        onPressed: () => _openAdminSection(_AdminModule.players),
        icon: const Icon(Icons.arrow_forward_rounded, size: 12),
        label: const Text('All Players'),
        style: TextButton.styleFrom(
          backgroundColor: const Color(0xFFEAF5EC),
          foregroundColor: _accent,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tableWidth = constraints.maxWidth < 840
              ? 840.0
              : constraints.maxWidth;
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: tableWidth,
              child: Column(
                children: [
                  const _SessionTableHeader(),
                  const Divider(height: 1, color: _border),
                  for (
                    var index = 0;
                    index < _AdminDashboardState._recentSessions.length;
                    index++
                  )
                    _SessionTableRow(
                      session: _AdminDashboardState._recentSessions[index],
                      isAlternate: index.isOdd,
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _workspacePulsePanel() {
    return _dashboardPanel(
      title: 'Workspace Pulse',
      subtitle: 'Items requiring administrative attention',
      child: Column(
        children: [
          _WorkspaceLink(
            icon: Icons.videogame_asset_rounded,
            color: const Color(0xFF21894F),
            background: const Color(0xFFE7F4E9),
            title: 'Active Game Modes',
            subtitle: '3 of 3 available to Flutter',
            onTap: () => _openAdminSection(_AdminModule.games),
          ),
          _WorkspaceLink(
            icon: Icons.layers_rounded,
            color: const Color(0xFFF39A20),
            background: const Color(0xFFFFF2E3),
            title: 'Draft Levels',
            subtitle: '0 level(s) awaiting publication',
            onTap: () => _openAdminSection(_AdminModule.levels),
          ),
          _WorkspaceLink(
            icon: Icons.recycling_rounded,
            color: const Color(0xFF4382E8),
            background: const Color(0xFFEAF1FF),
            title: 'Waste Item Catalog',
            subtitle: '10 items mapped in database',
            onTap: () => _openAdminSection(_AdminModule.waste),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF6F8F9),
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: _border),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.phone_iphone_rounded, color: _accent, size: 14),
                SizedBox(width: 7),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Flutter API Status',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Ready to sync with the mobile app when a backend is connected.',
                        style: TextStyle(
                          color: _muted,
                          fontSize: 11,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

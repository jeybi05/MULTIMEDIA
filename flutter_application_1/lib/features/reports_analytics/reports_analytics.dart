part of '../../main.dart';

class _ReportsAnalyticsData {
  String rangeSelection = 'All Time';
  String appliedRange = 'All Time';
}

class _MissedWasteItem {
  const _MissedWasteItem({
    required this.id,
    required this.name,
    required this.attempts,
    required this.mistakes,
  });

  final String id;
  final String name;
  final int attempts;
  final int mistakes;

  int get errorRate => attempts == 0 ? 0 : (mistakes * 100 / attempts).round();
}

extension _ReportsAnalyticsPage on _AdminDashboardState {
  Widget _reportsAnalyticsModule() {
    final sessions = _reportSessions;
    final distinctPlayers = sessions.map((session) => session.player).toSet();
    final averageScore = sessions.isEmpty
        ? 0
        : (sessions
                      .map(
                        (session) =>
                            int.parse(session.score.replaceAll(',', '')),
                      )
                      .reduce((a, b) => a + b) /
                  sessions.length)
              .round();
    final averageAccuracy = sessions.isEmpty
        ? 0
        : (sessions.map((session) => session.accuracy).reduce((a, b) => a + b) /
                  sessions.length)
              .round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _reportsHeader(),
        const SizedBox(height: 16),
        _reportsDateFilter(),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 900
                ? 4
                : constraints.maxWidth >= 500
                ? 2
                : 1;
            const gap = 10.0;
            final width =
                (constraints.maxWidth - gap * (columns - 1)) / columns;
            final metrics = [
              _AnalyticsMetric(
                label: 'Total Game Sessions',
                value: '${sessions.length}',
                detail: 'Recorded rounds',
                icon: Icons.sports_esports_outlined,
                color: _accent,
              ),
              _AnalyticsMetric(
                label: 'Active Players',
                value: '${distinctPlayers.length}',
                detail: 'Unique learners',
                icon: Icons.groups_outlined,
                color: const Color(0xFF4382E8),
              ),
              _AnalyticsMetric(
                label: 'Average Score',
                value: _formatReportNumber(averageScore),
                detail: 'Points per session',
                icon: Icons.stars_outlined,
                color: const Color(0xFFE59B24),
              ),
              _AnalyticsMetric(
                label: 'Average Accuracy',
                value: '$averageAccuracy%',
                detail: 'Correct responses',
                icon: Icons.track_changes_outlined,
                color: const Color(0xFF8463C7),
              ),
            ];
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final metric in metrics)
                  SizedBox(width: width, child: metric),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final performance = _gameModePerformance(sessions);
            final categoryCoverage = FutureBuilder<_WasteLibrary?>(
              future: _wasteLibrary,
              builder: (context, snapshot) => snapshot.data != null
                  ? _categoryCoveragePanel(_categoryCoverage(snapshot.data!))
                  : snapshot.connectionState == ConnectionState.waiting
                  ? const LinearProgressIndicator()
                  : const Text('Category coverage is unavailable.'),
            );
            if (constraints.maxWidth < 760) {
              return Column(
                children: [
                  _gameModePerformancePanel(performance),
                  const SizedBox(height: 14),
                  categoryCoverage,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _gameModePerformancePanel(performance)),
                const SizedBox(width: 14),
                Expanded(child: categoryCoverage),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        _frequentlyMissedPanel(),
      ],
    );
  }

  List<_GameSession> get _reportSessions {
    final data = _reportsAnalyticsData;
    final sessions = _AdminDashboardState._recentSessions;
    if (data.appliedRange == 'All Time') return sessions;
    final now = DateTime.now();
    final dayLimit = data.appliedRange == 'Last 7 Days' ? 7 : 30;
    final start = now.subtract(Duration(days: dayLimit));
    return sessions.where((session) {
      final date = _parseReportDate(session.submitted);
      return date != null && !date.isBefore(start) && !date.isAfter(now);
    }).toList();
  }

  DateTime? _parseReportDate(String value) {
    final parts = value.replaceAll(',', '').split(' ');
    if (parts.length != 3) return null;
    const months = {
      'Jan': 1,
      'Feb': 2,
      'Mar': 3,
      'Apr': 4,
      'May': 5,
      'Jun': 6,
      'Jul': 7,
      'Aug': 8,
      'Sep': 9,
      'Oct': 10,
      'Nov': 11,
      'Dec': 12,
    };
    final month = months[parts[0]];
    final day = int.tryParse(parts[1]);
    final year = int.tryParse(parts[2]);
    if (month == null || day == null || year == null) return null;
    return DateTime(year, month, day);
  }

  String _formatReportNumber(int number) {
    final digits = number.toString();
    final buffer = StringBuffer();
    for (var index = 0; index < digits.length; index++) {
      if (index > 0 && (digits.length - index) % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(digits[index]);
    }
    return buffer.toString();
  }

  Widget _reportsHeader() => LayoutBuilder(
    builder: (context, constraints) {
      const heading = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Understand how players are learning.',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
          SizedBox(height: 4),
          Text(
            'Review game performance, content coverage, and the concepts players find most challenging.',
            style: TextStyle(color: _muted, fontSize: 10),
          ),
        ],
      );
      final actions = Wrap(
        spacing: 7,
        children: [
          OutlinedButton.icon(
            onPressed: _exportReportCsv,
            icon: const Icon(Icons.file_download_outlined, size: 14),
            label: const Text('Export CSV'),
            style: _reportActionStyle(),
          ),
          OutlinedButton.icon(
            onPressed: _printReport,
            icon: const Icon(Icons.print_outlined, size: 14),
            label: const Text('Print'),
            style: _reportActionStyle(),
          ),
        ],
      );
      return constraints.maxWidth < 660
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [heading, const SizedBox(height: 10), actions],
            )
          : Row(
              children: [
                Expanded(child: heading),
                actions,
              ],
            );
    },
  );

  ButtonStyle _reportActionStyle() => OutlinedButton.styleFrom(
    foregroundColor: const Color(0xFF526159),
    side: const BorderSide(color: _border),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
    textStyle: const TextStyle(fontSize: 9),
  );

  Widget _reportsDateFilter() {
    final data = _reportsAnalyticsData;
    return _featureFilterPanel(
      LayoutBuilder(
        builder: (context, constraints) {
          final range = _FeatureFilterDropdown(
            key: const ValueKey('reports-date-range'),
            value: data.rangeSelection,
            items: const ['All Time', 'Last 30 Days', 'Last 7 Days'],
            onChanged: (value) => _update(() => data.rangeSelection = value),
          );
          final apply = FilledButton.icon(
            onPressed: () => _update(() {
              data.appliedRange = data.rangeSelection;
            }),
            icon: const Icon(Icons.filter_list_rounded, size: 14),
            label: const Text(
              'Apply Date Range',
              style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: _accent,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
          );
          if (constraints.maxWidth < 470) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'REPORTING PERIOD',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 8,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .5,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(child: range),
                    const SizedBox(width: 8),
                    apply,
                  ],
                ),
              ],
            );
          }
          return Row(
            children: [
              const Text(
                'REPORTING PERIOD',
                style: TextStyle(
                  color: _muted,
                  fontSize: 8,
                  fontWeight: FontWeight.w700,
                  letterSpacing: .5,
                ),
              ),
              const SizedBox(width: 14),
              SizedBox(width: 190, child: range),
              const SizedBox(width: 8),
              apply,
              const Spacer(),
              Text(
                'Showing ${data.appliedRange.toLowerCase()}',
                style: const TextStyle(color: _muted, fontSize: 9),
              ),
            ],
          );
        },
      ),
    );
  }

  List<_ModePerformance> _gameModePerformance(List<_GameSession> sessions) {
    final modes = {
      for (final session in sessions) session.mode: _adminRailSelected,
      for (final game in _ManagedGame.values) game.nameOnMenu: game.color,
    };
    return [
      for (final mode in modes.entries)
        () {
          final modeSessions = sessions
              .where((session) => session.mode == mode.key)
              .toList();
          final averageScore = modeSessions.isEmpty
              ? 0
              : (modeSessions
                            .map(
                              (session) =>
                                  int.parse(session.score.replaceAll(',', '')),
                            )
                            .reduce((a, b) => a + b) /
                        modeSessions.length)
                    .round();
          final accuracy = modeSessions.isEmpty
              ? 0
              : (modeSessions
                            .map((session) => session.accuracy)
                            .reduce((a, b) => a + b) /
                        modeSessions.length)
                    .round();
          return _ModePerformance(
            mode: mode.key,
            sessions: modeSessions.length,
            averageScore: averageScore,
            accuracy: accuracy,
            color: mode.value,
          );
        }(),
    ];
  }

  List<_CategoryCoverage> _categoryCoverage(_WasteLibrary library) => [
    for (final category in _wasteCategoryCatalog.categories)
      _CategoryCoverage(
        name: category.name,
        count: library.items.values
            .where(
              (item) => item.active && item.text('category') == category.id,
            )
            .length,
        color: category.color,
      ),
  ];

  Widget _gameModePerformancePanel(List<_ModePerformance> modes) {
    return _analyticsPanel(
      title: 'Game Mode Performance',
      subtitle: 'Sessions, average scores, and answer accuracy',
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: 520,
          child: Column(
            children: [
              const _AnalyticsTableHeader(
                labels: ['GAME MODE', 'SESSIONS', 'AVG. SCORE', 'ACCURACY'],
                widths: [190, 100, 110, 100],
              ),
              for (final mode in modes)
                _AnalyticsDataRow(
                  widths: const [190, 100, 110, 100],
                  cells: [
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: mode.color,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            mode.mode,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    Text('${mode.sessions}'),
                    Text(_formatReportNumber(mode.averageScore)),
                    Text('${mode.accuracy}%'),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _categoryCoveragePanel(List<_CategoryCoverage> categories) {
    final total = categories.fold<int>(
      0,
      (sum, category) => sum + category.count,
    );
    return _analyticsPanel(
      title: 'Category Coverage',
      subtitle:
          '$total active waste items across ${categories.length} categories',
      child: Column(
        children: [
          for (final category in categories)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Text(
                      category.name,
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 5,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: LinearProgressIndicator(
                        minHeight: 8,
                        value: total == 0 ? 0 : category.count / total,
                        backgroundColor: const Color(0xFFEFF2EF),
                        valueColor: AlwaysStoppedAnimation(category.color),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 46,
                    child: Text(
                      '${category.count} items',
                      textAlign: TextAlign.end,
                      style: const TextStyle(color: _muted, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Counts include active items in the content database.',
              style: TextStyle(color: _muted, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _frequentlyMissedPanel() {
    const missedItems = [
      _MissedWasteItem(
        id: 'tissue',
        name: 'Used tissue',
        attempts: 2,
        mistakes: 2,
      ),
      _MissedWasteItem(
        id: 'battery',
        name: 'Used battery',
        attempts: 1,
        mistakes: 1,
      ),
      _MissedWasteItem(
        id: 'wrapper',
        name: 'Non-recyclable snack wrapper',
        attempts: 1,
        mistakes: 1,
      ),
    ];
    return _analyticsPanel(
      title: 'Frequently Missed Items',
      subtitle: 'Review items that generated the most incorrect answers.',
      child: _featureTable(
        width: 740,
        header: const _AnalyticsTableHeader(
          labels: [
            'WASTE ITEM',
            'ATTEMPTS',
            'MISTAKES',
            'ERROR RATE',
            'ACTION',
          ],
          widths: [220, 100, 100, 110, 130],
        ),
        rows: [
          for (final item in missedItems)
            _AnalyticsDataRow(
              widths: const [220, 100, 100, 110, 130],
              cells: [
                Text(item.name),
                Text('${item.attempts}'),
                Text('${item.mistakes}'),
                Text(
                  '${item.errorRate}%',
                  style: const TextStyle(
                    color: Color(0xFFC64F49),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                TextButton(
                  onPressed: () => _reviewWasteGuidance(item.id),
                  child: const Text(
                    'Review guidance',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
        ],
        isEmpty: false,
      ),
    );
  }

  Widget _analyticsPanel({
    required String title,
    required String subtitle,
    required Widget child,
  }) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: _surface,
      border: Border.all(color: _border),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 3),
        Text(subtitle, style: const TextStyle(color: _muted, fontSize: 12)),
        const SizedBox(height: 14),
        child,
      ],
    ),
  );

  Future<void> _exportReportCsv() async {
    final sessions = _reportSessions;
    final library = await _wasteLibrary;
    final csv = [
      'Game Mode,Sessions,Average Score,Average Accuracy',
      for (final mode in _gameModePerformance(sessions))
        '${mode.mode},${mode.sessions},${mode.averageScore},${mode.accuracy}%',
      '',
      'Category,Active Items',
      if (library != null)
        for (final category in _categoryCoverage(library))
          '${category.name},${category.count}',
    ].join('\r\n');
    await Clipboard.setData(ClipboardData(text: csv));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Analytics CSV copied to clipboard.')),
    );
  }

  void _printReport() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Use your browser’s Print command to print this report.'),
      ),
    );
  }

  void _reviewWasteGuidance(String id) {
    _update(() {
      _wasteItemCatalog.resetFilters();
      _wasteSearch.text = id;
      _wasteItemCatalog.appliedSearch = id;
      _selectedModule = _AdminModule.waste;
      _selectedSection = null;
      _expandedModule = _AdminModule.waste;
    });
  }
}

class _AnalyticsMetric extends StatelessWidget {
  const _AnalyticsMetric({
    required this.label,
    required this.value,
    required this.detail,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final String detail;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: _surface,
      border: Border.all(color: _border),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: color.withValues(alpha: .1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 18, color: color),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(color: _muted, fontSize: 12)),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(detail, style: const TextStyle(color: _muted, fontSize: 12)),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ModePerformance {
  const _ModePerformance({
    required this.mode,
    required this.sessions,
    required this.averageScore,
    required this.accuracy,
    required this.color,
  });

  final String mode;
  final int sessions;
  final int averageScore;
  final int accuracy;
  final Color color;
}

class _CategoryCoverage {
  const _CategoryCoverage({
    required this.name,
    required this.count,
    required this.color,
  });

  final String name;
  final int count;
  final Color color;
}

class _AnalyticsTableHeader extends StatelessWidget {
  const _AnalyticsTableHeader({required this.labels, required this.widths});

  final List<String> labels;
  final List<double> widths;

  @override
  Widget build(BuildContext context) => Container(
    height: 44,
    padding: const EdgeInsets.symmetric(horizontal: 10),
    color: const Color(0xFFF7F9F7),
    child: Row(
      children: [
        for (var index = 0; index < labels.length; index++)
          SizedBox(
            width: widths[index],
            child: Text(
              labels[index],
              style: const TextStyle(
                color: _muted,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: .25,
              ),
            ),
          ),
      ],
    ),
  );
}

class _AnalyticsDataRow extends StatelessWidget {
  const _AnalyticsDataRow({required this.widths, required this.cells});

  final List<double> widths;
  final List<Widget> cells;

  @override
  Widget build(BuildContext context) => Container(
    height: 56,
    padding: const EdgeInsets.symmetric(horizontal: 10),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: _border)),
    ),
    child: Row(
      children: [
        for (var index = 0; index < cells.length; index++)
          SizedBox(
            width: widths[index],
            child: DefaultTextStyle(
              style: const TextStyle(fontSize: 14, color: Color(0xFF32443A)),
              child: cells[index],
            ),
          ),
      ],
    ),
  );
}

part of '../../main.dart';

class _ReportsAnalyticsData {
  String rangeSelection = 'All Time';
  String appliedRange = 'All Time';
  DateTimeRange? selectedCustom;
  DateTimeRange? appliedCustom;
  Future<_GameJson?>? evidence;
}

typedef _ReportTotals = ({
  int sessions,
  int players,
  int? score,
  int? accuracy,
});

_ReportTotals _reportTotals(List<_GameSession> sessions) {
  final scores = sessions
      .map((s) => int.tryParse(s.score.replaceAll(',', '')))
      .nonNulls
      .toList();
  final players = sessions.map((s) => s.handle).toSet();
  return (
    sessions: sessions.length,
    players: players.length,
    score: scores.isEmpty
        ? null
        : (scores.fold(0, (sum, n) => sum + n) / scores.length).round(),
    accuracy: sessions.isEmpty
        ? null
        : (sessions.fold(0, (sum, s) => sum + s.accuracy) / sessions.length)
              .round(),
  );
}

extension _ReportsAnalyticsPage on _AdminDashboardState {
  bool get _reportPreview => widget.supabase == null && kDebugMode;

  Widget _reportsAnalyticsModule() {
    final economy = _location.section == 'Economy Reports';
    final learning = _location.section == 'Learning Reports';
    final player = _location.section == 'Player Reports';
    final sessions = _reportSessions;
    final totals = _reportPreview ? _reportTotals(sessions) : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        _ReportingHero(
          title: economy
              ? 'Economy Analytics'
              : player
              ? 'Player Analytics'
              : learning
              ? 'Learning Analytics'
              : 'Reports & Analytics',
          description: economy
              ? 'Explore EcoCoins circulation, shop performance, and player spending in EcoSort.'
              : 'Understand how players are learning, track game performance, and evaluate content effectiveness in EcoSort.',
          economy: economy,
        ),
        _reportActions(economy: economy, learning: learning),
        _reportPeriod(economy: economy),
        if (economy)
          ..._economySections()
        else ...[
          _AdminNotice(
            _reportPreview
                ? 'Sample report · Preview totals include historical demo rounds. Live campaign reporting is pending.'
                : 'Mobile campaign session records are not synchronized. Published catalog counts and online quiz specimen evidence are separate sources.',
            inline: true,
          ),
          _AdminBalancedGrid(
            desktopWidth: 860,
            tabletWidth: 520,
            children: [
              _AnalyticsMetric(
                'Total Game Sessions',
                totals?.sessions,
                'Recorded rounds',
                Icons.sports_esports_rounded,
                _playerJade,
              ),
              _AnalyticsMetric(
                'Active Players',
                totals?.players,
                'Unique learners',
                Icons.groups_rounded,
                _reportsBlue,
              ),
              _AnalyticsMetric(
                'Average Score',
                totals?.score,
                'Points per recorded session',
                Icons.star_rounded,
                _playerGold,
              ),
              _AnalyticsMetric(
                'Average Accuracy',
                totals?.accuracy,
                'Mean of reported session accuracy',
                Icons.adjust_rounded,
                _playerViolet,
                percent: true,
              ),
            ],
          ),
          _ReportPanelPair(
            frameKey: 'game-coverage',
            first: _reportPerformance(sessions),
            second: _reportCoverage(),
          ),
          _reportMissed(),
        ],
      ],
    );
  }

  Widget _reportActions({required bool economy, required bool learning}) =>
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          if (!economy)
            Text(
              'Understand how players are learning.',
              style: _adminTheme.textTheme.titleLarge,
            ),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              OutlinedButton.icon(
                onPressed: () => _openAdminSection(
                  _AdminModule.reports,
                  economy ? 'Game Reports' : 'Economy Reports',
                ),
                icon: Icon(
                  economy
                      ? Icons.sports_esports_outlined
                      : Icons.account_balance_wallet_outlined,
                  size: 17,
                ),
                label: Text(economy ? 'Game Sessions' : 'Economy Analytics'),
              ),
              PopupMenuButton<String>(
                tooltip: 'Other reports',
                onSelected: (section) =>
                    _openAdminSection(_AdminModule.reports, section),
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'Player Reports',
                    child: Text('Player Analytics'),
                  ),
                  PopupMenuItem(
                    value: 'Learning Reports',
                    child: Text('Learning Analytics'),
                  ),
                ],
                icon: const Icon(Icons.more_horiz_rounded),
              ),
              if (learning)
                OutlinedButton(
                  onPressed: () => _openAdminSection(
                    _AdminModule.archive,
                    'Discovery Analytics',
                  ),
                  child: const Text('View Eco Archive analytics'),
                ),
              Tooltip(
                message: economy
                    ? 'Export requires synchronized Economy records'
                    : 'Copy the current report as CSV',
                child: OutlinedButton.icon(
                  onPressed: economy ? null : _exportReportCsv,
                  icon: const Icon(Icons.file_download_outlined, size: 17),
                  label: const Text('Export'),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _printReport,
                icon: const Icon(Icons.print_outlined, size: 17),
                label: const Text('Print'),
              ),
            ],
          ),
        ],
      );

  Widget _reportPeriod({required bool economy}) {
    final data = _reportsAnalyticsData;
    final period = economy ? 'All Time' : data.rangeSelection;
    return _PlayerPanelSurface(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 7,
          children: [
            const Text(
              'Reporting Period',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            SizedBox(
              width: 190,
              child: _FeatureFilterDropdown(
                key: const ValueKey('reports-date-range'),
                icon: Icons.calendar_today_outlined,
                value: period,
                items: const [
                  'All Time',
                  'Last 7 Days',
                  'Last 30 Days',
                  'Custom Range',
                ],
                onChanged: economy ? null : _selectReportPeriod,
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: economy
                    ? null
                    : const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFF239966), Color(0xFF005439)],
                      ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.transparent,
                ),
                onPressed: economy
                    ? null
                    : () => _update(() {
                        data.appliedRange = data.rangeSelection;
                        data.appliedCustom = data.selectedCustom;
                      }),
                icon: const Icon(Icons.filter_list_rounded, size: 17),
                label: const Text('Apply Date Range'),
              ),
            ),
            Text(
              economy
                  ? 'Date filters require a synced transaction feed.'
                  : _reportPeriodLabel(),
              style: const TextStyle(color: _muted, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _selectReportPeriod(String selection) async {
    final data = _reportsAnalyticsData;
    if (selection != 'Custom Range') {
      _update(() => data.rangeSelection = selection);
      return;
    }
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: now,
      initialDateRange: data.selectedCustom,
    );
    if (!mounted || range == null) return;
    _update(() {
      data.selectedCustom = range;
      data.rangeSelection = selection;
    });
  }

  String _reportPeriodLabel() {
    final data = _reportsAnalyticsData;
    final range = data.appliedRange == 'Custom Range'
        ? data.appliedCustom
        : null;
    if (range == null) return 'Showing ${data.appliedRange.toLowerCase()}';
    final labels = MaterialLocalizations.of(context);
    return '${labels.formatShortDate(range.start)} – ${labels.formatShortDate(range.end)}';
  }

  List<_GameSession> get _reportSessions {
    if (!_reportPreview) return const [];
    final data = _reportsAnalyticsData;
    final sessions = _AdminDashboardState._recentSessions;
    if (data.appliedRange == 'All Time') return sessions;
    final today = DateUtils.dateOnly(DateTime.now());
    final range = data.appliedRange == 'Custom Range'
        ? data.appliedCustom
        : null;
    final start =
        range?.start ??
        DateTime(
          today.year,
          today.month,
          today.day - (data.appliedRange == 'Last 7 Days' ? 6 : 29),
        );
    final end = range?.end ?? today;
    return sessions.where((session) {
      final date = _parseReportDate(session.submitted);
      return date != null && !date.isBefore(start) && !date.isAfter(end);
    }).toList();
  }

  DateTime? _parseReportDate(String value) {
    final parts = value.replaceAll(',', '').split(' ');
    if (parts.length != 3) return null;
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final month = months.indexOf(parts[0]) + 1;
    final day = int.tryParse(parts[1]);
    final year = int.tryParse(parts[2]);
    return month == 0 || day == null || year == null
        ? null
        : DateTime(year, month, day);
  }

  Widget _reportPerformance(List<_GameSession> sessions) {
    final rows = [
      for (final game in _ManagedGame.values)
        (
          game.nameOnMenu,
          game.color,
          _reportPreview
              ? _reportTotals(
                  sessions.where((s) => s.mode == game.nameOnMenu).toList(),
                )
              : null,
        ),
    ];
    final official = _ManagedGame.values.map((game) => game.nameOnMenu).toSet();
    final historical = sessions
        .where((s) => !official.contains(s.mode))
        .toList();
    return _ReportBody(
      icon: Icons.sports_esports_rounded,
      title: 'Game Mode Performance',
      subtitle: _reportPreview
          ? 'Demo sessions by official game mode'
          : 'Campaign session results require mobile synchronization.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          _ReportTable(
            labels: const ['Game mode', 'Sessions', 'Avg. score', 'Accuracy'],
            flex: const [5, 2, 2, 2],
            minimum: 312,
            rows: [
              for (final (name, color, total) in rows)
                [
                  Row(
                    children: [
                      Icon(Icons.square_rounded, size: 11, color: color),
                      const SizedBox(width: 7),
                      Expanded(child: Text(name)),
                    ],
                  ),
                  Text(_reportValue(total?.sessions)),
                  Text(_reportValue(total?.score)),
                  Text(_reportValue(total?.accuracy, percent: true)),
                ],
            ],
          ),
          if (historical.isNotEmpty)
            ExpansionTile(
              key: const ValueKey('report-historical'),
              title: Text('Historical demo sessions (${historical.length})'),
              children: [
                for (final mode in historical.map((row) => row.mode).toSet())
                  ListTile(
                    title: Text(mode),
                    subtitle: Text(
                      '${historical.where((row) => row.mode == mode).length} existing preview rounds',
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  List<(String, int, Color)> _reportCategories(_WasteLibrary library) => [
    for (final category in _wasteCategoryCatalog.categories)
      (
        category.name,
        library.items.values
            .where(
              (item) => item.active && item.text('category') == category.id,
            )
            .length,
        category.color,
      ),
  ];

  Widget _reportCoverage() => FutureBuilder<_WasteLibrary?>(
    future: _wasteLibrary,
    builder: (context, snapshot) {
      final library = snapshot.data;
      final rows = library == null
          ? const <(String, int, Color)>[]
          : _reportCategories(library);
      final total = rows.fold(0, (sum, row) => sum + row.$2);
      return _ReportBody(
        icon: Icons.layers_rounded,
        title: 'Category Coverage',
        subtitle: library == null
            ? 'Published waste catalog'
            : '$total published items · ${_reportCatalogSource(library)}',
        child: snapshot.connectionState == ConnectionState.waiting
            ? const LinearProgressIndicator(
                semanticsLabel: 'Loading waste coverage',
              )
            : library == null
            ? _ReportUnavailable(
                'The waste catalog could not load.',
                action: TextButton.icon(
                  onPressed: () => _update(() {
                    _wasteRequest = null;
                  }),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              )
            : Column(
                spacing: 10,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (label, count, color) in rows)
                    Row(
                      spacing: 8,
                      children: [
                        Expanded(flex: 4, child: Text(label)),
                        Expanded(
                          flex: 5,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              value: total == 0 ? 0 : count / total,
                              minHeight: 9,
                              color: color,
                              backgroundColor: _adminTableHeader,
                              semanticsLabel:
                                  '$label share of published catalog',
                              semanticsValue: _reportValue(
                                total == 0 ? 0 : (100 * count / total).round(),
                                percent: true,
                              ),
                            ),
                          ),
                        ),
                        Text(
                          '$count items',
                          style: _adminNumber.copyWith(fontSize: 13),
                        ),
                      ],
                    ),
                  const Text(
                    'Each bar is its share of all published items in the four official categories.',
                    style: TextStyle(color: _muted, fontSize: 12),
                  ),
                ],
              ),
      );
    },
  );

  Widget _reportMissed() {
    final client = widget.supabase;
    final data = _reportsAnalyticsData;
    return _PlayerPanelSurface(
      child: _ReportBody(
        icon: Icons.track_changes_rounded,
        title: 'Frequently Missed Items',
        subtitle: 'Graded specimen evidence from the online Eco Quiz pilot · All time',
        child: client == null
            ? const _ReportUnavailable(
                'Connect the admin workspace to see verified specimen attempts.',
              )
            : data.appliedRange != 'All Time'
            ? const _ReportUnavailable(
                'The specimen feed is all-time only. Apply All Time to view it.',
              )
            : FutureBuilder<_GameJson?>(
                future: data.evidence ??= _loadArchiveAnalytics(client),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const LinearProgressIndicator(
                      semanticsLabel: 'Loading specimen evidence',
                    );
                  }
                  if (snapshot.hasError || snapshot.data == null) {
                    return _ReportUnavailable(
                      'Specimen evidence could not load.',
                      action: TextButton.icon(
                        onPressed: () {
                          final request = _loadArchiveAnalytics(client);
                          _update(() {
                            data.evidence = request;
                          });
                        },
                        icon: const Icon(Icons.refresh),
                        label: const Text('Retry'),
                      ),
                    );
                  }
                  final rows =
                      <(String, int, int)>[
                        for (final row in _gameList(
                          snapshot.data?['specimens'],
                        ).map(_gameObject))
                          if (row
                              case {
                                'id': final String id,
                                'attempts': final int attempts,
                                'correct': final int correct,
                              }
                              when attempts > 0 &&
                                  correct >= 0 &&
                                  correct < attempts)
                            (id, attempts, attempts - correct),
                      ]..sort((a, b) {
                        final rate = (b.$3 * a.$2).compareTo(a.$3 * b.$2);
                        if (rate != 0) return rate;
                        final attempts = b.$2.compareTo(a.$2);
                        return attempts == 0 ? a.$1.compareTo(b.$1) : attempts;
                      });
                  if (rows.isEmpty) {
                    return const _ReportUnavailable(
                      'No incorrect specimen responses have been recorded.',
                      icon: Icons.check_circle_outline,
                    );
                  }
                  return FutureBuilder<_WasteLibrary?>(
                    future: _wasteLibrary,
                    builder: (context, library) => _ReportTable(
                      labels: const [
                        'Waste item',
                        'Attempts',
                        'Mistakes',
                        'Error rate',
                        'Action',
                      ],
                      flex: const [5, 2, 2, 2, 4],
                      minimum: 535,
                      rows: [
                        for (final (id, attempts, mistakes) in rows)
                          [
                            if (library.data?.items[id] case final item?)
                              Row(
                                spacing: 8,
                                children: [
                                  _WasteThumbnail(path: item.text('image')),
                                  Expanded(child: Text(item.name)),
                                ],
                              )
                            else
                              Text(id),
                            Text('$attempts'),
                            Text('$mistakes'),
                            Text(
                              '${(100 * mistakes / attempts).round()}%',
                              style: TextStyle(
                                color: mistakes * 2 >= attempts
                                    ? _playerRed
                                    : _ink,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (library.data?.items.containsKey(id) == true)
                              Align(
                                alignment: Alignment.centerLeft,
                                child: OutlinedButton.icon(
                                  onPressed: () => _showWasteItem(
                                    library.data!.items[id]!,
                                    null,
                                  ),
                                  icon: const Icon(
                                    Icons.menu_book_outlined,
                                    size: 16,
                                  ),
                                  label: const Text('Review guidance'),
                                ),
                              )
                            else
                              const Text('Unavailable'),
                          ],
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }

  List<Widget> _economySections() => [
    const _AdminNotice(
      'Economy records are device-local. Values will appear once an authoritative EcoCoins ledger is synchronized.',
      inline: true,
    ),
    const _AdminBalancedGrid(
      desktopWidth: 860,
      tabletWidth: 520,
      children: [
        _AnalyticsMetric(
          'Total EcoCoins Earned',
          null,
          'Credits from supported reward sources',
          Icons.paid_rounded,
          _playerJade,
        ),
        _AnalyticsMetric(
          'Total EcoCoins Spent',
          null,
          'Cosmetic purchase debits',
          Icons.shopping_cart_rounded,
          _reportsBlue,
        ),
        _AnalyticsMetric(
          'Active Spenders',
          null,
          'Unique players with purchases',
          Icons.groups_rounded,
          _playerGold,
        ),
        _AnalyticsMetric(
          'Average Balance',
          null,
          'Verified player wallets',
          Icons.query_stats_rounded,
          _playerViolet,
        ),
      ],
    ),
    const _ReportPanelPair(
      frameKey: 'economy-distribution',
      minHeight: 205,
      first: _ReportBody(
        icon: Icons.show_chart_rounded,
        title: 'EcoCoins Activity Trend',
        subtitle: 'Earned and spent EcoCoins over time',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            _ReportUnavailable(
              'Daily credits and debits are unavailable.',
              icon: Icons.ssid_chart_rounded,
            ),
            Wrap(
              spacing: 20,
              runSpacing: 6,
              children: [
                _ReportLegend('Earned', _playerLime),
                _ReportLegend('Spent', _reportsBlue),
              ],
            ),
          ],
        ),
      ),
      second: _ReportBody(
        icon: Icons.donut_large_rounded,
        title: 'EcoCoins Distribution (Spent)',
        subtitle: 'Purchase totals by cosmetic category',
        child: _ReportUnavailable(
          'Category shares require verified purchases.',
          icon: Icons.donut_large_rounded,
        ),
      ),
    ),
    _ReportPanelPair(
      frameKey: 'economy-shop',
      first: _ReportBody(
        icon: Icons.storefront_rounded,
        title: 'Top Shop Items',
        subtitle: 'Most purchased cosmetic items',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            const _ReportTable(
              labels: ['Item', 'Category', 'Purchases', 'Total spent'],
              flex: [4, 3, 2, 2],
              minimum: 310,
              rows: [],
              emptyState: _ReportUnavailable(
                'Purchase counts and spending totals are unavailable.',
                icon: Icons.shopping_bag_outlined,
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                onPressed: () =>
                    _openAdminSection(_AdminModule.shop, 'Cosmetic Catalog'),
                icon: const Icon(Icons.arrow_forward_rounded, size: 17),
                label: const Text('View Shop Items'),
              ),
            ),
          ],
        ),
      ),
      second: const _ReportBody(
        icon: Icons.savings_rounded,
        title: 'EcoCoins by Source (Earned)',
        subtitle: 'Credits grouped by the mobile reward policy',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 9,
          children: [
            _ReportUnavailable(
              'Verified earning amounts are unavailable.',
              icon: Icons.stacked_bar_chart_rounded,
            ),
            Wrap(
              spacing: 14,
              runSpacing: 7,
              children: [
                _ReportLegend('Campaign rewards', _playerLime),
                _ReportLegend('Daily challenges and bonus', _reportsBlue),
                _ReportLegend('Hall of Honors claims', _playerViolet),
                _ReportLegend('Historical migration', _playerGold),
              ],
            ),
          ],
        ),
      ),
    ),
  ];

  Future<void> _exportReportCsv() async {
    final sessions = _reportSessions;
    final period = _reportPeriodLabel();
    final library = await _wasteLibrary;
    if (!mounted) return;
    final csv = _playerCsv([
      [
        'Source',
        _reportPreview ? 'Labeled preview sessions' : 'Campaign unavailable',
      ],
      [
        'Catalog source',
        library == null ? 'Unavailable' : _reportCatalogSource(library),
      ],
      ['Reporting period', period],
      ['Game Mode', 'Sessions', 'Average Score', 'Average Accuracy'],
      for (final mode in {
        ..._ManagedGame.values.map((game) => game.nameOnMenu),
        ...sessions.map((row) => row.mode),
      })
        [
          _ManagedGame.values.any((game) => game.nameOnMenu == mode)
              ? mode
              : '$mode (historical demo)',
          if (_reportPreview) ...[
            for (final value in [
              _reportTotals(sessions.where((row) => row.mode == mode).toList()),
            ].expand((value) => [value.sessions, value.score, value.accuracy]))
              value?.toString() ?? '',
          ] else ...[
            '',
            '',
            '',
          ],
        ],
      ['Category', 'Published Items'],
      if (library != null)
        for (final (name, count, _) in _reportCategories(library))
          [name, '$count'],
    ]);
    var message = 'Analytics CSV copied to clipboard.';
    try {
      await Clipboard.setData(ClipboardData(text: csv));
    } on Exception {
      message = 'Analytics CSV could not be copied.';
    }
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  void _printReport() {
    if (printReportPage()) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Use your browser’s Print command to print this report.'),
      ),
    );
  }

  String _reportCatalogSource(_WasteLibrary library) {
    if (_wasteEndpoint == null) return 'Bundled mobile catalog';
    return library.connected
        ? 'Existing catalog feed'
        : 'Bundled fallback catalog';
  }
}

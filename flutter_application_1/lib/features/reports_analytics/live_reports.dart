part of '../../main.dart';

enum _LiveReport {
  games('Game Performance', [
    'Game',
    'Stage',
    'Level',
    'Attempts',
    'Players',
    'Clears',
    'Failures',
    'Clear %',
    'Failure %',
    'Avg. score',
    'Accuracy %',
    'Stars earned',
    'XP earned',
  ]),
  levels('Level Performance', [
    'Game',
    'Stage',
    'Level',
    'Attempts',
    'Players',
    'Clears',
    'Failures',
    'Clear %',
    'Failure %',
    'Avg. score',
    'Accuracy %',
    'Stars earned',
    'XP earned',
  ]),
  players('Player Performance', [
    'Username',
    'Attempts',
    'Clears',
    'Distinct levels cleared',
    'Accuracy %',
    'Best accuracy %',
    'Best stars',
    'XP earned',
  ]),
  registrations('Registration Trends', ['Day (UTC)', 'Registrations']),
  participation('Campaign Participation', ['Day (UTC)', 'Players', 'Attempts']),
  ranks('Rank Distribution', ['Rank', 'Players']),
  items('Frequently Missed Items', [
    'Game',
    'Item ID',
    'Expected bin',
    'Encounters',
    'Incorrect',
    'Missed or unfinished',
  ]),
  selections('Incorrect Bin Selections', [
    'Game',
    'Expected bin',
    'Selected bin',
    'Incorrect selections',
  ]),
  quiz('Quiz Question Performance', [
    'Source',
    'Question ID',
    'Version',
    'Encounters',
    'Correct',
    'Incorrect',
    'Unanswered',
    'Accuracy %',
  ]),
  archive('Eco Archive Progress', [
    'Specimen ID',
    'Discoveries',
    'Mastered',
    'Attempts',
    'Correct',
  ]),
  coverage('Category Coverage', ['Category', 'Published items']),
  transactions('Confirmed Transactions', [
    'Recorded (UTC)',
    'Type',
    'Source',
    'EcoCoins',
  ]),
  cosmetics('Popular Cosmetics', ['Cosmetic', 'Purchases', 'EcoCoins spent']),
  ownership('Cosmetic Ownership', [
    'Cosmetic',
    'Owners acquired (all sources)',
  ]),
  economyTrend('Economy Trends', [
    'Day (UTC)',
    'EcoCoins issued',
    'EcoCoins spent',
    'Confirmed purchases',
    'Daily and bonus rewards',
    'Achievement rewards',
  ]);

  const _LiveReport(this.title, this.columns);
  final String title;
  final List<String> columns;

  bool get campaign => const [
    games,
    levels,
    players,
    participation,
    items,
    selections,
    quiz,
  ].contains(this);
  bool get economy => index >= transactions.index;
  IconData get icon => switch (this) {
    transactions => Icons.receipt_long_outlined,
    economyTrend || registrations || participation => Icons.show_chart_rounded,
    cosmetics => Icons.shopping_bag_outlined,
    ownership => Icons.inventory_2_outlined,
    levels => Icons.layers_outlined,
    _ => Icons.analytics_outlined,
  };
  bool get lifetime => this == ranks || this == archive;
  bool get dated => !lifetime && this != coverage;
  bool get categories =>
      this == items || this == selections || this == coverage;
  bool get ledger => this == transactions || this == economyTrend;
  bool get daily =>
      this == registrations || this == participation || this == economyTrend;
  String get filename => title.toLowerCase().replaceAll(' ', '-');

  List<int> get visibleColumns {
    final order = List<int>.generate(columns.length, (index) => index);
    if (this == games) order.removeRange(1, 3);
    if (this == levels) {
      final xp = columns.indexOf('XP earned');
      final stars = columns.indexOf('Stars earned');
      final clearRate = columns.indexOf('Clear %');
      order
        ..remove(xp)
        ..remove(stars)
        ..remove(clearRate)
        ..insertAll(3, [clearRate, xp, stars]);
    }
    return order;
  }
}

class _LiveReportPage {
  _LiveReportPage(Object? value) {
    final result = _dashboardObject(value);
    rows = (result['rows'] as List<Object?>).cast<List<Object?>>();
    metrics = (result['metrics'] as List<Object?>).cast<num?>();
    hasMore = result['hasMore'] as bool;
  }

  late final List<List<Object?>> rows;
  late final List<num?> metrics;
  late final bool hasMore;
}

class _LiveReports extends StatefulWidget {
  const _LiveReports({
    super.key,
    required this.client,
    required this.section,
    required this.openSection,
    required this.openArchive,
    this.embedded = false,
  });

  final SupabaseClient client;
  final String? section;
  final ValueChanged<String> openSection;
  final VoidCallback openArchive;
  final bool embedded;

  @override
  State<_LiveReports> createState() => _LiveReportsState();
}

class _LiveReportsState extends State<_LiveReports> {
  final _player = TextEditingController();
  late final List<_LiveReport> _views = switch (widget.section) {
    'Player Reports' => [
      _LiveReport.players,
      _LiveReport.registrations,
      _LiveReport.participation,
      _LiveReport.ranks,
    ],
    'Learning Reports' => [
      _LiveReport.items,
      _LiveReport.selections,
      _LiveReport.quiz,
      _LiveReport.archive,
      _LiveReport.coverage,
    ],
    'Economy Reports' => [
      _LiveReport.transactions,
      _LiveReport.economyTrend,
      _LiveReport.cosmetics,
      _LiveReport.ownership,
    ],
    _ => [_LiveReport.games, _LiveReport.levels],
  };

  late _LiveReport _view = _views.first;
  late Future<_LiveReportPage> _request;
  late Future<List<_GameJson>> _catalog;
  Map<String, String> _applied = const {};
  String _period = 'All Time';
  DateTimeRange? _custom;
  String? _game, _stage, _level, _status, _category, _transaction;
  int _offset = 0;
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    _catalog = _loadCatalog();
    _load();
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<List<_GameJson>> _loadCatalog() async {
    try {
      return _gameList(
        await widget.client
            .rpc('ecosort_admin_report_levels')
            .timeout(const Duration(seconds: 15)),
      ).map(_gameObject).toList();
    } on Exception {
      return const [];
    }
  }

  Future<_LiveReportPage> _fetch(
    _LiveReport report,
    Map<String, String> filters,
    int offset,
  ) async => _LiveReportPage(
    await widget.client
        .rpc(
          'ecosort_admin_report',
          params: {
            'dataset': report.name,
            'filters': filters,
            'page_offset': offset,
          },
        )
        .timeout(const Duration(seconds: 20)),
  );

  void _load() => _request = _fetch(_view, _applied, _offset);

  void _apply() {
    final now = DateTime.now().toUtc();
    final today = DateTime.utc(now.year, now.month, now.day);
    final range = switch (_period) {
      'Last 7 Days' => DateTimeRange(
        start: today.subtract(const Duration(days: 6)),
        end: today,
      ),
      'Last 30 Days' => DateTimeRange(
        start: today.subtract(const Duration(days: 29)),
        end: today,
      ),
      'Custom Range' => _custom,
      _ => null,
    };
    _applied = {
      if (_view.dated && range != null) ...{
        'from': _dashboardDate(range.start),
        'to': _dashboardDate(range.end),
      },
      if (_view != _LiveReport.coverage && _player.text.trim().isNotEmpty)
        'player': _player.text.trim(),
      if (_view.campaign) ...{
        'game': ?_game,
        'stage': ?_stage,
        'level': ?_level,
        'completion': ?_status,
      },
      if (_view.categories && _category != null) 'category': _category!,
      if (_view.ledger && _transaction != null) 'transaction': _transaction!,
    };
    _offset = 0;
    _load();
  }

  Future<void> _selectPeriod(String value) async {
    if (value != 'Custom Range') {
      setState(() => _period = value);
      return;
    }
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateUtils.dateOnly(DateTime.now().toUtc()),
      initialDateRange: _custom,
    );
    if (!mounted || range == null) return;
    setState(() {
      _custom = range;
      _period = value;
    });
  }

  String get _dateLabel => _applied['from'] == null
      ? switch (_view) {
          _LiveReport.coverage => 'Current published catalog',
          _ when _view.lifetime => 'Lifetime (UTC)',
          _ => 'All time (UTC)',
        }
      : '${_applied['from']} to ${_applied['to']} (UTC)';

  String _filterLabel(Map<String, String> filters) => filters.entries
      .where((entry) => entry.key != 'from' && entry.key != 'to')
      .map((entry) => '${entry.key} = ${entry.value}')
      .join(' · ');

  List<String> _columns(_LiveReport report) => [
    for (final i in report.visibleColumns) report.columns[i],
  ];

  List<String> _cells(_LiveReport report, List<Object?> row) => [
    for (final i in report.visibleColumns)
      switch (row[i]) {
        final num n => _dashboardNumber(n),
        final String s => s,
        _ => 'Unavailable',
      },
  ];

  Future<void> _export() => _showAdminExportDialog(
    context,
    title: 'Export ${_view.title}',
    summary: _dateLabel,
    description: 'Exports every matching row for the applied filters. Choose Excel for a formatted report or CSV for raw data.',
    export: ({required workbook}) => unawaited(_runReport(workbook: workbook)),
  );

  List<Object?> _exportCells(_LiveReport report, List<Object?> row) => [
    for (final index in report.visibleColumns)
      switch (row[index]) {
        final num value when report.columns[index].endsWith('%') =>
          ReportPercentage(value),
        final String value when index == 0 && report.daily =>
          DateTime.tryParse('${value}T00:00:00Z') ?? value,
        final String value
            when index == 0 && report == _LiveReport.transactions =>
          DateTime.tryParse('${value.replaceFirst(' ', 'T')}Z') ?? value,
        final value => value,
      },
  ];

  Future<void> _runReport({bool? workbook}) async {
    if (_exporting) return;
    final report = _view;
    final filters = _applied;
    final range = _dateLabel;
    setState(() => _exporting = true);
    try {
      final rows = <List<Object?>>[];
      var offset = 0;
      var more = true;
      while (more) {
        final page = await _fetch(report, filters, offset);
        if (!mounted) return;
        rows.addAll(page.rows.map((row) => _exportCells(report, row)));
        if (page.hasMore && page.rows.isEmpty) {
          throw const FormatException('Missing report page');
        }
        more = page.hasMore;
        offset += 50;
      }
      final output = _AdminReportExport(
        name: report.filename,
        title: report.title,
        worksheet: report.title,
        period: range,
        filters: _filterLabel(filters),
        headers: _columns(report),
        rows: rows,
        dateOnlyColumns: report.daily ? const {0} : const {},
      );
      if (workbook == null) {
        output.print(context);
      } else {
        await output.download(context, workbook: workbook);
      }
    } on Exception {
      if (mounted) {
        _notice('The report could not be prepared. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _notice(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  Widget _dropdown(
    String label,
    String? selected,
    Map<String, String> options,
    ValueChanged<String?> onChanged,
  ) => SizedBox(
    width: 195,
    child: DropdownButtonFormField<String>(
      key: ValueKey((label, selected)),
      isExpanded: true,
      initialValue: selected ?? '',
      decoration: InputDecoration(labelText: label, isDense: true),
      items: [
        const DropdownMenuItem(value: '', child: Text('All')),
        for (final option in options.entries)
          DropdownMenuItem(
            value: option.key,
            child: Text(option.value, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (value) =>
          setState(() => onChanged(value == '' ? null : value)),
    ),
  );

  Widget _filters(List<_GameJson> levels, _LiveReportPage? page) {
    final byGame = levels.where(
      (level) => _game == null || level['game'] == _game,
    );
    final bins = {
      if (_game != 'maze' || _view == _LiveReport.coverage) ...{
        'biodegradable': 'Biodegradable',
        'recyclable': 'Recyclable',
        'residual': 'Residual',
        'special': 'Special Waste',
      },
      if (_game != 'catcher' && _view != _LiveReport.coverage) ...{
        'organic': 'Organic',
        'paper': 'Paper',
        'plastic': 'Plastic',
        'glass': 'Glass',
        'metal': 'Metal',
      },
    };
    return _AdminSurface(
      raised: true,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Wrap(
          spacing: 12,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (_view.dated)
              SizedBox(
                width: 190,
                child: _FeatureFilterDropdown(
                  icon: Icons.calendar_today_outlined,
                  value: _period,
                  items: const [
                    'All Time',
                    'Last 7 Days',
                    'Last 30 Days',
                    'Custom Range',
                  ],
                  onChanged: _selectPeriod,
                ),
              ),
            if (_view.campaign) ...[
              _dropdown(
                'Game mode',
                _game,
                {
                  for (final game in _ManagedGame.values)
                    game.name: game.nameOnMenu,
                },
                (value) {
                  _game = value;
                  _stage = _level = _category = null;
                },
              ),
              if (levels.isNotEmpty) ...[
                _dropdown(
                  'Stage',
                  _stage,
                  {
                    for (final l in byGame)
                      l['stage'] as String: (l['stage'] as String).replaceAll(
                        '-',
                        ' ',
                      ),
                  },
                  (value) {
                    _stage = value;
                    _level = null;
                  },
                ),
                _dropdown('Level', _level, {
                  for (final l in byGame)
                    if (_stage == null || l['stage'] == _stage)
                      l['id'] as String: l['title'] as String,
                }, (value) => _level = value),
              ],
              _dropdown('Completion', _status, const {
                'cleared': 'Cleared',
                'failed': 'Failed',
              }, (value) => _status = value),
            ],
            if (_view.categories)
              _dropdown(
                'Expected category or material',
                _category,
                bins,
                (value) => _category = value,
              ),
            if (_view.ledger)
              _dropdown('Transaction type', _transaction, const {
                'firstClear': 'First clear',
                'star': 'Star reward',
                'perfect': 'Flawless reward',
                'stage': 'Stage reward',
                'replay': 'Replay reward',
                'level': 'Player level reward',
                'purchase': 'Purchase',
                'adjustment': 'Adjustment',
                'daily': 'Daily challenge',
                'bonus': 'Daily bonus',
                'achievement': 'Achievement',
              }, (value) => _transaction = value),
            if (_view != _LiveReport.coverage)
              SizedBox(
                width: 220,
                child: TextField(
                  controller: _player,
                  maxLength: 100,
                  onSubmitted: (_) => setState(_apply),
                  decoration: const InputDecoration(
                    isDense: true,
                    labelText: 'Player username or ID',
                    counterText: '',
                    prefixIcon: Icon(Icons.search, size: 18),
                  ),
                ),
              ),
            FilledButton.icon(
              onPressed: () => setState(_apply),
              icon: const Icon(Icons.filter_list_rounded, size: 17),
              label: const Text('Apply Filters'),
            ),
            TextButton(
              onPressed: () => setState(() {
                _game = _stage = _level = _status = _category = _transaction =
                    null;
                _period = 'All Time';
                _custom = null;
                _player.clear();
                _apply();
              }),
              child: const Text('Reset'),
            ),
            if (widget.section == 'Learning Reports')
              OutlinedButton(
                onPressed: widget.openArchive,
                child: const Text('View Eco Archive analytics'),
              ),
            OutlinedButton.icon(
              onPressed: page == null || _exporting ? null : _export,
              icon: const Icon(Icons.file_download_outlined, size: 17),
              label: Text(_exporting ? 'Preparing report…' : 'Export'),
            ),
            OutlinedButton.icon(
              onPressed: page == null || _exporting ? null : () => _runReport(),
              icon: const Icon(Icons.print_outlined, size: 17),
              label: const Text('Print Report'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metrics(List<num?> values) {
    final sessions = values[0];
    final completed = values[2];
    final completionRate =
        sessions == null || sessions == 0 || completed == null
        ? null
        : completed * 100 / sessions;
    return _ReportMetrics(
      children: _view.economy
          ? [
              _AnalyticsMetric(
                'EcoCoins Issued',
                values[0],
                icon: Icons.add_circle_outline,
              ),
              _AnalyticsMetric(
                'EcoCoins Spent',
                values[1],
                icon: Icons.payments_outlined,
                color: _playerTeal,
              ),
              _AnalyticsMetric(
                'Confirmed Purchases',
                values[2],
                icon: Icons.shopping_bag_outlined,
                color: _playerGold,
              ),
              _AnalyticsMetric(
                'Challenge and Achievement Rewards',
                values[3],
                icon: Icons.emoji_events_outlined,
                color: _playerViolet,
              ),
            ]
          : [
              _AnalyticsMetric(
                'Total Game Sessions',
                sessions,
                icon: Icons.sports_esports_outlined,
              ),
              _AnalyticsMetric(
                'Participating Players',
                values[1],
                icon: Icons.groups_outlined,
                color: _playerTeal,
              ),
              _AnalyticsMetric(
                'Completion Rate',
                completionRate,
                icon: Icons.task_alt_rounded,
                color: _playerGold,
                percent: true,
                detail: completed == null
                    ? null
                    : '${_reportValue(completed)} completed',
              ),
              _AnalyticsMetric(
                'Average Accuracy',
                values[3],
                percent: true,
                icon: Icons.track_changes,
                color: _playerViolet,
              ),
            ],
    );
  }

  List<Widget> _tableCells(List<Object?> row, int index) {
    final cells = _cells(_view, row);
    final ranked =
        _view == _LiveReport.cosmetics || _view == _LiveReport.ownership;
    final visibleColumns = _view.visibleColumns;
    return [
      for (final (column, value) in cells.indexed)
        if (ranked && column == 0)
          Row(
            spacing: 10,
            children: [
              _ReportBadge(
                '${_offset + index + 1}',
                _view == _LiveReport.cosmetics ? _playerGold : _playerTeal,
              ),
              Expanded(
                child: Text(
                  value,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          )
        else if (_view == _LiveReport.transactions &&
            column == 3 &&
            row[3] is num)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: _ReportBadge(
              (row[3] as num) > 0 ? '+$value' : value,
              (row[3] as num) < 0 ? _playerRed : _playerJade,
            ),
          )
        else if (_view == _LiveReport.levels &&
            _view.columns[visibleColumns[column]] == 'Clear %' &&
            row[visibleColumns[column]] is num)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 5,
            children: [
              Text(
                '$value%',
                textAlign: TextAlign.end,
                style: _adminNumber.copyWith(color: _accent, letterSpacing: 0),
              ),
              ExcludeSemantics(
                child: LinearProgressIndicator(
                  value: ((row[visibleColumns[column]] as num) / 100).clamp(
                    0.0,
                    1.0,
                  ),
                  minHeight: 4,
                  borderRadius: BorderRadius.circular(4),
                  color: _playerJade,
                  backgroundColor: _adminTableHeader,
                ),
              ),
            ],
          )
        else if (row[visibleColumns[column]] is num)
          Text(
            value,
            textAlign: TextAlign.end,
            style: _adminNumber.copyWith(letterSpacing: 0),
          )
        else
          Text(value),
    ];
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<_LiveReportPage>(
    future: _request,
    builder: (context, snapshot) {
      final page = snapshot.connectionState == ConnectionState.done
          ? snapshot.data
          : null;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          if (!widget.embedded) ...[
            _ReportNavigation(
              section: widget.section,
              open: widget.openSection,
            ),
            _ReportingHero(
              title: switch (widget.section) {
                'Economy Reports' => 'Economy Analytics',
                'Player Reports' => 'Player Analytics',
                'Learning Reports' => 'Learning Analytics',
                _ => 'Reports & Analytics',
              },
              description: _view.economy
                  ? 'Explore confirmed EcoCoins activity and cosmetic ownership.'
                  : 'Review player participation, campaign performance, and learning evidence.',
              economy: _view.economy,
              mascotAsset: switch (widget.section) {
                'Player Reports' => 'assets/expedition/players/directory.webp',
                'Learning Reports' =>
                  'assets/expedition/games/mascot-scientist.png',
                _ => null,
              },
            ),
          ],
          _ReportControlGroup(
            children: [
              for (final view in _views)
                _AdminTabChip(
                  identifier: 'report-view-${view.name}',
                  chipKey: ValueKey('report-view-${view.name}'),
                  label: view.title,
                  selected: view == _view,
                  secondary: true,
                  onSelected: () {
                    if (view == _view) return;
                    setState(() {
                      if (view == _LiveReport.coverage) _category = null;
                      _view = view;
                      _apply();
                    });
                  },
                ),
            ],
          ),
          FutureBuilder<List<_GameJson>>(
            future: _catalog,
            builder: (_, catalog) => _filters(catalog.data ?? const [], page),
          ),
          Text(
            [
              _dateLabel,
              _filterLabel(_applied),
            ].where((line) => line.isNotEmpty).join(' · '),
            style: const TextStyle(color: _muted),
          ),
          if (page != null &&
              page.metrics.isNotEmpty &&
              _view != _LiveReport.levels &&
              (!_view.economy || _view == _LiveReport.transactions))
            _metrics(page.metrics),
          if (page == null)
            if (snapshot.connectionState == ConnectionState.done)
              _ReportUnavailable(
                'Live report data is unavailable.',
                action: TextButton(
                  onPressed: () => setState(_load),
                  child: const Text('Retry'),
                ),
              )
            else
              const LinearProgressIndicator()
          else
            _AdminSurface(
              raised: true,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [
                    _PlayerPanelTitle(
                      switch (_view) {
                        _LiveReport.transactions => 'EcoCoins ledger',
                        _LiveReport.economyTrend => 'EcoCoins activity by day',
                        _LiveReport.cosmetics => 'Cosmetics by purchases',
                        _LiveReport.ownership => 'Cosmetics by owners acquired',
                        _LiveReport.games => 'Campaign results by game',
                        _LiveReport.levels => 'Campaign results by level',
                        _ => _view.title,
                      },
                      _view.icon,
                      color: _view.economy ? _playerGold : _playerJade,
                      subtitle: _view == _LiveReport.ownership
                          ? 'Unique owner acquisitions across all recorded sources'
                          : null,
                    ),
                    if (const [
                          _LiveReport.registrations,
                          _LiveReport.participation,
                          _LiveReport.economyTrend,
                          _LiveReport.coverage,
                        ].contains(_view) &&
                        page.rows.isNotEmpty)
                      _DashboardPlot(
                        key: ValueKey(page),
                        chart: switch (_view) {
                          _LiveReport.registrations =>
                            _DashboardChart.registrations,
                          _LiveReport.participation =>
                            _DashboardChart.dailyActivePlayers,
                          _LiveReport.coverage =>
                            _DashboardChart.gameModePopularity,
                          _ => _DashboardChart.ecoCoins,
                        },
                        points: [
                          for (final row in page.rows)
                            (
                              label: row[0] as String,
                              value: row[1] as num,
                              comparison: _view == _LiveReport.economyTrend
                                  ? row[2] as num
                                  : null,
                            ),
                        ],
                      ),
                    _ReportTable(
                      labels: _columns(_view),
                      flex: switch (_view) {
                        _LiveReport.transactions => const [2, 2, 2, 1],
                        _LiveReport.cosmetics => const [3, 1, 1],
                        _LiveReport.ownership => const [3, 1],
                        _ => [for (final _ in _view.visibleColumns) 1],
                      },
                      trailingColumns: {
                        for (final (i, column) in _view.visibleColumns.indexed)
                          if (_view == _LiveReport.transactions &&
                                  column == 3 ||
                              page.rows.any((row) => row[column] is num))
                            i,
                      },
                      minimum: _view.visibleColumns.length * 112,
                      rows: [
                        for (final (index, row) in page.rows.indexed)
                          _tableCells(row, index),
                      ],
                      emptyState: const Text(
                        'No records match the applied filters.',
                      ),
                    ),
                    if (_offset > 0 || page.hasMore)
                      Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          TextButton(
                            onPressed: _offset == 0
                                ? null
                                : () => setState(() {
                                    _offset -= 50;
                                    _load();
                                  }),
                            child: const Text('Previous'),
                          ),
                          Text('Page ${_offset ~/ 50 + 1}'),
                          TextButton(
                            onPressed: !page.hasMore
                                ? null
                                : () => setState(() {
                                    _offset += 50;
                                    _load();
                                  }),
                            child: const Text('Next'),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
}

String _analyticsCsv(List<List<Object?>> rows) => rows
    .map(
      (row) => row
          .map((value) {
            var field = value?.toString() ?? '';
            if (value is String &&
                RegExp(r'^\s*[=+\-@\t\r\n]').hasMatch(field) &&
                !RegExp(r'^[+-]?\d+(\.\d+)?$').hasMatch(field)) {
              field = "'$field";
            }
            return '"${field.replaceAll('"', '""')}"';
          })
          .join(','),
    )
    .join('\r\n');

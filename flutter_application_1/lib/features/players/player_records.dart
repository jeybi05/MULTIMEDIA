part of '../../main.dart';

class _PlayersRecordsWorkspace extends StatefulWidget {
  const _PlayersRecordsWorkspace({
    required this.players,
    required this.service,
    required this.canExport,
    required this.demoRuns,
    required this.openProfile,
    this.refreshRoster,
  });

  final List<_Player> players;
  final _PlayerService? service;
  final bool canExport;
  final List<_GameSession> Function(_Player) demoRuns;
  final ValueChanged<_Player> openProfile;
  final VoidCallback? refreshRoster;

  @override
  State<_PlayersRecordsWorkspace> createState() =>
      _PlayersRecordsWorkspaceState();
}

class _PlayersRecordsWorkspaceState extends State<_PlayersRecordsWorkspace> {
  _Player? _selected;
  Future<_PlayerProfile?>? _request;
  FocusNode? _pickerFocus;

  void _select(_Player player) => setState(() {
    _selected = player;
    _request = widget.service?.profile(player.id);
  });

  @override
  Widget build(BuildContext context) {
    if (widget.players.isEmpty) {
      return const _AdminNotice('No player accounts are available to inspect.');
    }
    final selected = _selected;
    final connected = widget.service?.supabase != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        _PlayerPanels(
          [
            _PlayerAnalyticsPanel(
              title: const _PlayerPanelTitle(
                'Select a player',
                Icons.person_search_outlined,
                subtitle:
                    'Search the loaded roster to inspect individual records',
              ),
              child: LayoutBuilder(
                builder: (context, bounds) {
                  final narrow = bounds.maxWidth < 520;
                  final searchField = Autocomplete<_Player>(
                    displayStringForOption: (player) => player.name,
                    fieldViewBuilder: (context, controller, focus, submit) {
                      _pickerFocus = focus;
                      return TextField(
                        key: const ValueKey('player-record-search'),
                        controller: controller,
                        focusNode: focus,
                        onSubmitted: (_) => submit(),
                        decoration: const InputDecoration(
                          labelText: 'Find a player to inspect',
                          hintText: 'Name, username, email, or ID',
                          prefixIcon: Icon(Icons.search_rounded, size: 19),
                          isDense: true,
                        ),
                      );
                    },
                    optionsBuilder: (value) {
                      final query = value.text.trim().toLowerCase();
                      return widget.players
                          .where(
                            (player) =>
                                '${player.name} ${player.username} ${player.email} ${player.id}'
                                    .toLowerCase()
                                    .contains(query),
                          )
                          .take(12);
                    },
                    optionsViewBuilder: (context, select, options) => Align(
                      alignment: Alignment.topLeft,
                      child: Material(
                        elevation: 8,
                        borderRadius: BorderRadius.circular(12),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: math.min(
                              420,
                              MediaQuery.sizeOf(context).width - 48,
                            ),
                            maxHeight: 242,
                          ),
                          child: ListView(
                            shrinkWrap: true,
                            children: [
                              for (final (index, player) in options.indexed)
                                Builder(
                                  builder: (context) => ListTile(
                                    selected:
                                        AutocompleteHighlightedOption.of(
                                          context,
                                        ) ==
                                        index,
                                    leading: _PlayerAvatar(player: player),
                                    title: Text(
                                      player.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    subtitle: Text(
                                      [
                                        if (player.username.isNotEmpty)
                                          '@${player.username}',
                                        player.status.label,
                                      ].join(' · '),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    onTap: () => select(player),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    onSelected: _select,
                  );
                  final actions = [
                    if (selected != null)
                      OutlinedButton.icon(
                        onPressed: () => widget.openProfile(selected),
                        icon: const Icon(Icons.badge_outlined, size: 18),
                        label: const Text('Open player profile'),
                      ),
                    if (widget.refreshRoster != null)
                      IconButton.outlined(
                        tooltip: selected == null
                            ? 'Refresh player list'
                            : 'Refresh player records',
                        onPressed: selected == null
                            ? widget.refreshRoster
                            : () => _select(selected),
                        icon: const Icon(Icons.refresh_rounded),
                      ),
                  ];
                  if (narrow) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 10,
                      children: [
                        searchField,
                        if (actions.isNotEmpty)
                          Wrap(spacing: 10, runSpacing: 8, children: actions),
                      ],
                    );
                  }
                  return Row(
                    spacing: 10,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(child: searchField),
                      ...actions,
                    ],
                  );
                },
              ),
            ),
            if (connected)
              const _PlayerAnalyticsPanel(
                tint: _playerTeal,
                title: _PlayerPanelTitle(
                  'Synced gameplay',
                  Icons.info_outline_rounded,
                  color: _playerTeal,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    _AdminStatus(
                      'Latest 100 records per player',
                      _AdminTone.neutral,
                    ),
                    Text(
                      'Campaign records include completions, failures, scores, and rewards. Online quiz pilot submissions also appear in history.',
                      style: TextStyle(color: _muted, height: 1.35),
                    ),
                  ],
                ),
              ),
          ],
          flex: const [3, 2],
        ),
        if (selected == null)
          _PlayerRecordsEmpty(onChoose: () => _pickerFocus?.requestFocus())
        else ...[
          _PlayerAnalyticsPanel(
            title: Row(
              spacing: 10,
              children: [
                _PlayerAvatar(player: selected, radius: 22),
                Expanded(
                  child: Text(
                    selected.name,
                    style: const TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            child: Wrap(
              spacing: 11,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (selected.username.isNotEmpty) Text('@${selected.username}'),
                _PlayerStatusLabel(status: selected.status),
                if (selected.quizAttempts case final attempts?)
                  Text('$attempts submitted pilot attempts'),
              ],
            ),
          ),
          if (widget.service == null)
            _PlayerRecordList(
              key: ValueKey(selected.id),
              records: _demoPlayerRecords(widget.demoRuns(selected)),
              player: selected,
              canExport: widget.canExport,
              source: 'Demo gameplay',
            )
          else
            FutureBuilder<_PlayerProfile?>(
              key: ValueKey(selected.id),
              future: _request,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LinearProgressIndicator(
                    semanticsLabel: 'Loading submitted records',
                  );
                }
                final profile = snapshot.data;
                if (profile == null) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 8,
                    children: [
                      const _AdminNotice(
                        'Unable to retrieve records for this player.',
                      ),
                      OutlinedButton(
                        onPressed: () => _select(selected),
                        child: const Text('Retry'),
                      ),
                    ],
                  );
                }
                final history = profile.sections[_PlayerTab.gameHistory];
                if (history == null) {
                  return const _AdminNotice(
                    'Game history is unavailable from this service.',
                  );
                }
                return _PlayerRecordList(
                  records: history,
                  player: profile.player,
                  canExport: widget.canExport,
                  source: 'Connected gameplay records',
                );
              },
            ),
        ],
      ],
    );
  }
}

class _PlayerRecordsEmpty extends StatelessWidget {
  const _PlayerRecordsEmpty({required this.onChoose});
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) => _PlayerPanelSurface(
    child: Stack(
      alignment: Alignment.center,
      children: [
        Positioned.fill(
          child: Image.asset(
            'assets/expedition/lagoon.jpg',
            fit: BoxFit.cover,
            excludeFromSemantics: true,
          ),
        ),
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xEFF3FFFB),
                  Color(0xE8DFF8F0),
                  Color(0xF3EAF9F4),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 19),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 10,
            children: [
              Image.asset(
                'assets/expedition/players/clipboard.webp',
                height: 130,
                width: 195,
                fit: BoxFit.contain,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => const _PlayerEmblem(
                  Icons.assignment_rounded,
                  _playerLime,
                  size: 86,
                ),
              ),
              const Text(
                'Select a player to view records',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: _ink,
                ),
              ),
              const Text(
                'Choose a registered player to inspect submissions and results.',
                textAlign: TextAlign.center,
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: _playerJade),
                onPressed: onChoose,
                icon: const Icon(Icons.groups_rounded),
                label: const Text('Choose a player'),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

List<_PlayerRecord> _demoPlayerRecords(List<_GameSession> sessions) => [
  for (final session in sessions)
    (
      title: '${session.mode} · ${session.submitted}',
      fields: <String, Object?>{
        'Mode': session.mode,
        'Score': session.score,
        'Accuracy': '${session.accuracy}%',
        'Duration': session.duration,
      },
      flagged: false,
    ),
];

String? _playerRecordResult(_PlayerRecord record) =>
    record.fields['Result']?.toString();
DateTime? _playerRecordDate(_PlayerRecord record) {
  final raw = record.fields['Submitted (UTC)'];
  if (raw is String) {
    final normalized = raw.replaceFirst(' ', 'T');
    return DateTime.tryParse(
      RegExp(r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(\.\d+)?$')
              .hasMatch(normalized)
          ? '${normalized}Z'
          : normalized,
    )?.toUtc();
  }
  final date = record.fields['Submitted At'] ?? record.fields['Played At'];
  final oldPilotDate = record.fields['Submitted (UTC)'];
  if (date == null && oldPilotDate is String) {
    return DateTime.tryParse('${oldPilotDate}Z')?.toUtc();
  }
  return date is String ? DateTime.tryParse(date)?.toUtc() : null;
}

class _PilotBreakdown extends StatelessWidget {
  const _PilotBreakdown({required this.records});
  final List<_PlayerRecord>? records;

  @override
  Widget build(BuildContext context) {
    final summary = records
        ?.where(
          (record) =>
              record.title == 'Online quiz pilot' &&
              record.fields['Correct'] is int &&
              record.fields['Incorrect'] is int,
        )
        .firstOrNull;
    if (summary == null) return const SizedBox.shrink();
    final correct = summary.fields['Correct']! as int;
    final incorrect = summary.fields['Incorrect']! as int;
    final total = correct + incorrect;
    if (total <= 0 || correct < 0 || incorrect < 0) {
      return const SizedBox.shrink();
    }
    const right = Color(0xFF187351);
    const wrong = Color(0xFF925018);
    return _PlayerAnalyticsPanel(
      title: const _PlayerPanelTitle(
        'Submitted answer breakdown',
        Icons.fact_check_outlined,
        subtitle: 'All recorded online pilot submissions',
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          if (total > 1)
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                height: 24,
                child: Row(
                  children: [
                    for (final (count, title, color) in [
                      (correct, 'Correct', right),
                      (incorrect, 'Incorrect', wrong),
                    ])
                      if (count > 0)
                        Expanded(
                          flex: count,
                          child: Tooltip(
                            message: '$title · $count of $total',
                            child: Semantics(
                              label: '$title $count out of $total',
                              child: ColoredBox(color: color),
                            ),
                          ),
                        ),
                  ],
                ),
              ),
            ),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              Text(
                'Correct · $correct',
                style: const TextStyle(
                  color: right,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'Incorrect · $incorrect',
                style: const TextStyle(
                  color: wrong,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (summary.fields['Accuracy'] case final accuracy?)
                Text('Accuracy · $accuracy'),
            ],
          ),
        ],
      ),
    );
  }
}

class _PlayerRecordList extends StatefulWidget {
  const _PlayerRecordList({
    super.key,
    required this.records,
    required this.player,
    required this.source,
    this.canExport = false,
  });

  final List<_PlayerRecord> records;
  final _Player player;
  final String source;
  final bool canExport;

  @override
  State<_PlayerRecordList> createState() => _PlayerRecordListState();
}

class _PlayerRecordListState extends State<_PlayerRecordList> {
  static const _pageSize = 10;
  String? _result;
  String? _mode;
  DateTimeRange? _period;
  int _page = 0;

  Future<void> _selectPeriod() async {
    final dates = widget.records.map(_playerRecordDate).nonNulls.toList()
      ..sort();
    if (dates.isEmpty) return;
    DateTime day(DateTime at) => DateTime(at.year, at.month, at.day);
    final period = await showDateRangePicker(
      context: context,
      firstDate: day(dates.first),
      lastDate: day(dates.last),
      initialDateRange: _period,
      helpText: 'Submitted date range (UTC)',
    );
    if (mounted && period != null) {
      setState(() {
        _period = period;
        _page = 0;
      });
    }
  }

  List<_PlayerRecord> _filtered() {
    final period = _period;
    return widget.records.where((record) {
      final date = _playerRecordDate(record);
      final inPeriod =
          period == null ||
          (date != null &&
              !date.isBefore(
                DateTime.utc(
                  period.start.year,
                  period.start.month,
                  period.start.day,
                ),
              ) &&
              date.isBefore(
                DateTime.utc(
                  period.end.year,
                  period.end.month,
                  period.end.day + 1,
                ),
              ));
      return inPeriod &&
          (_result == null || _playerRecordResult(record) == _result) &&
          (_mode == null || record.fields['Mode']?.toString() == _mode);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final records = widget.records;
    if (records.isEmpty) {
      return _AdminNotice(
        widget.source == 'Online Eco Quiz pilot'
            ? 'No online quiz attempts recorded.'
            : 'No records in this section.',
        icon: Icons.history_rounded,
        inline: true,
      );
    }
    final results = records.map(_playerRecordResult).nonNulls.toSet();
    final modes = records
        .map((row) => row.fields['Mode']?.toString())
        .nonNulls
        .toSet();
    final filtered = _filtered();
    final pages = math.max(1, (filtered.length + _pageSize - 1) ~/ _pageSize);
    final page = _page.clamp(0, pages - 1);
    final label = MaterialLocalizations.of(context);
    return _PlayerPanelSurface(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            _PanelTitle(
              title: widget.source,
              subtitle:
                  '${widget.player.name} · ${filtered.length} of ${records.length} records',
            ),
            if (results.contains('Correct') || results.contains('Incorrect'))
              Wrap(
                spacing: 10,
                runSpacing: 6,
                children: [
                  _AdminStatus(
                    '${filtered.where((row) => _playerRecordResult(row) == 'Correct').length} correct',
                    _AdminTone.positive,
                  ),
                  _AdminStatus(
                    '${filtered.where((row) => _playerRecordResult(row) == 'Incorrect').length} incorrect',
                    _AdminTone.caution,
                  ),
                ],
              ),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (results.isNotEmpty)
                  _recordFilter(
                    'Result',
                    _result,
                    results,
                    (value) => setState(() {
                      _result = value;
                      _page = 0;
                    }),
                  ),
                if (modes.length > 1)
                  _recordFilter(
                    'Game',
                    _mode,
                    modes,
                    (value) => setState(() {
                      _mode = value;
                      _page = 0;
                    }),
                  ),
                if (records.any((row) => _playerRecordDate(row) != null))
                  OutlinedButton.icon(
                    onPressed: _selectPeriod,
                    icon: const Icon(Icons.date_range_outlined, size: 17),
                    label: Text(
                      _period == null
                          ? 'Date range (UTC)'
                          : '${label.formatShortDate(_period!.start)} – ${label.formatShortDate(_period!.end)} UTC',
                    ),
                  ),
                if (_result != null || _mode != null || _period != null)
                  TextButton(
                    onPressed: () => setState(() {
                      _result = null;
                      _mode = null;
                      _period = null;
                      _page = 0;
                    }),
                    child: const Text('Clear record filters'),
                  ),
                if (widget.canExport)
                  OutlinedButton.icon(
                    onPressed: filtered.isEmpty
                        ? null
                        : () => _exportRecords(filtered),
                    icon: const Icon(Icons.file_download_outlined, size: 17),
                    label: const Text('Export matching records'),
                  ),
              ],
            ),
            if (filtered.isEmpty)
              const _AdminNotice(
                'No records match the selected filters.',
                inline: true,
              )
            else
              _recordDirectory(
                filtered.skip(page * _pageSize).take(_pageSize).toList(),
              ),
            if (pages > 1)
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    tooltip: 'Previous record page',
                    onPressed: page == 0
                        ? null
                        : () => setState(() => _page = page - 1),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Text('Page ${page + 1} of $pages'),
                  IconButton(
                    tooltip: 'Next record page',
                    onPressed: page + 1 == pages
                        ? null
                        : () => setState(() => _page = page + 1),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportRecords(List<_PlayerRecord> records) {
    const fields = [
      'Mode',
      'Question ID',
      'Result',
      'Score',
      'Accuracy',
      'Duration',
    ];
    final period = _period;
    final output = _AdminReportExport(
      name: 'player-records',
      title: 'Player Records',
      worksheet: 'Player Records',
      period: period == null
          ? 'All time (UTC)'
          : '${_dashboardDate(period.start)} to ${_dashboardDate(period.end)} (UTC)',
      filters: [
        'Source: ${widget.source}',
        if (_result case final result?) 'Result: $result',
        if (_mode case final mode?) 'Mode: $mode',
      ].join(' · '),
      headers: ['Player ID', 'Source', 'Record', 'Submitted (UTC)', ...fields],
      rows: [
        for (final record in records)
          [
            widget.player.id,
            widget.source,
            record.title,
            _playerRecordDate(record),
            for (final field in fields) _recordExportField(record, field),
          ],
      ],
    );
    return _showAdminExportDialog(
      context,
      title: 'Export Player Records',
      summary: '${records.length} matching records',
      description: 'Exports the matching records across pages.',
      export: ({required workbook}) =>
          unawaited(output.download(context, workbook: workbook)),
    );
  }

  Object? _recordExportField(_PlayerRecord record, String field) {
    final value = record.fields[field];
    if (field == 'Accuracy') {
      final points = num.tryParse(value.toString().replaceFirst('%', '').trim());
      if (points != null && points.isFinite) return ReportPercentage(points);
    }
    if (field == 'Score' && value is String) {
      return num.tryParse(value.replaceAll(',', '')) ?? value;
    }
    return value;
  }

  Widget _recordDirectory(List<_PlayerRecord> records) => LayoutBuilder(
    builder: (context, bounds) {
      final wide = bounds.maxWidth >= 660;
      const headings = TextStyle(
        color: _muted,
        fontWeight: FontWeight.w700,
        fontSize: 12,
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (wide)
            const Padding(
              padding: EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Row(
                spacing: 12,
                children: [
                  Expanded(flex: 5, child: Text('Record', style: headings)),
                  Expanded(flex: 2, child: Text('Result', style: headings)),
                  Expanded(
                    flex: 3,
                    child: Text('Submitted (UTC)', style: headings),
                  ),
                  SizedBox(width: 48),
                ],
              ),
            ),
          for (final record in records) ...[
            const Divider(height: 1, color: _border),
            if (wide)
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => _showPlayerRecord(record),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 7, 12, 7),
                    child: Row(
                      spacing: 12,
                      children: [
                        Expanded(flex: 5, child: _recordTitle(record)),
                        Expanded(
                          flex: 2,
                          child: _PlayerCellText(_recordOutcome(record)),
                        ),
                        Expanded(
                          flex: 3,
                          child: _PlayerCellText(
                            _playerDate(context, _playerRecordDate(record)),
                          ),
                        ),
                        IconButton(
                          tooltip: 'View record details',
                          onPressed: () => _showPlayerRecord(record),
                          icon: const Icon(Icons.chevron_right_rounded),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              ListTile(
                title: _recordTitle(record),
                subtitle: Text(
                  [
                    _recordOutcome(record),
                    if (_playerRecordDate(record) case final date?)
                      _playerDate(context, date),
                  ].join(' · '),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _showPlayerRecord(record),
              ),
          ],
        ],
      );
    },
  );

  Widget _recordTitle(_PlayerRecord record) => Tooltip(
    message: record.title,
    child: Text(
      record.title,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontWeight: FontWeight.w700),
    ),
  );

  String _recordOutcome(_PlayerRecord record) => [
    ?_playerRecordResult(record),
    if (record.fields['Score'] case final score?) 'Score $score',
    if (record.flagged) 'Flagged for review',
  ].join(' · ');

  Widget _recordFilter(
    String title,
    String? selected,
    Set<String> values,
    ValueChanged<String?> onChanged,
  ) => SizedBox(
    width: 156,
    child: DropdownButtonFormField<String>(
      key: ValueKey('$title-$selected'),
      initialValue: selected,
      isExpanded: true,
      decoration: InputDecoration(labelText: title, isDense: true),
      items: [
        const DropdownMenuItem(child: Text('All')),
        for (final value in values)
          DropdownMenuItem(
            value: value,
            child: Text(value, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: onChanged,
    ),
  );

  void _showPlayerRecord(_PlayerRecord record) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Record details'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            spacing: 10,
            children: [
              Text(
                record.title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              _PlayerDetailLine(label: 'Player', value: widget.player.name),
              for (final field in record.fields.entries)
                _PlayerDetailLine(
                  label: field.key,
                  value: field.value?.toString() ?? 'Unavailable',
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}

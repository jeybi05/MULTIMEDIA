part of '../../main.dart';

extension _PlayerManagementPage on _AdminDashboardState {
  static const _playerPageSize = 6;

  _PlayerService? get _playersService {
    final url = widget.playersApiUrl.trim();
    if (url.isNotEmpty) return _PlayerService(url, widget.playersClient);
    final database = widget.supabase;
    return database == null ? null : _PlayerService.supabase(database);
  }

  Widget _playerManagementPage() {
    final service = _playersService;
    if (service == null) {
      return _playerRoster((players: _players, canExport: true), service);
    }
    return FutureBuilder<_PlayerRoster?>(
      future: _playersRequest ??= service.roster(),
      builder: (context, result) => _playerRoster(
        result.connectionState == ConnectionState.done ? result.data : null,
        service,
        loading: result.connectionState == ConnectionState.waiting,
      ),
    );
  }

  List<_Player> _matchingPlayers(List<_Player> players) {
    final query = _playerQuery.toLowerCase();
    final filtered = players.where((player) {
      final text =
          '${player.name} ${player.username} ${player.email} ${player.id}';
      return (_playerStatusFilter == null ||
              player.status == _playerStatusFilter) &&
          text.toLowerCase().contains(query);
    }).toList();
    filtered.sort((a, b) {
      final first = _playerSort.value(a);
      final second = _playerSort.value(b);
      if (first == null && second != null) return 1;
      if (second == null && first != null) return -1;
      final comparison = first != null && second != null
          ? first.compareTo(second)
          : 0;
      return comparison == 0
          ? a.id.compareTo(b.id)
          : (_playerSortAscending ? comparison : -comparison);
    });
    return filtered;
  }

  Widget _playerRoster(
    _PlayerRoster? roster,
    _PlayerService? service, {
    bool loading = false,
  }) {
    final players = _matchingPlayers(roster?.players ?? const []);
    final pages = players.isEmpty
        ? 1
        : (players.length + _playerPageSize - 1) ~/ _playerPageSize;
    final page = _playerPage.clamp(0, pages - 1);
    final visible = players
        .skip(page * _playerPageSize)
        .take(_playerPageSize)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        _PlayerBanner(
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 22,
            runSpacing: 16,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  const Text(
                    'Player roster',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (service == null)
                    const Text(
                      'Demo roster · Changes stay in this console session.',
                      style: TextStyle(color: _adminRailText, height: 1.4),
                    )
                  else if (service.supabase != null)
                    const Text(
                      'Supabase accounts and submitted online quiz attempts',
                      style: TextStyle(color: _adminRailText, height: 1.4),
                    ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  if (service != null)
                    OutlinedButton.icon(
                      style: _playerBannerButton(),
                      onPressed: loading
                          ? null
                          : () => _update(
                              () => _playersRequest = service.roster(),
                            ),
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('Refresh'),
                    ),
                  OutlinedButton.icon(
                    style: _playerBannerButton(),
                    onPressed: roster?.canExport == true && players.isNotEmpty
                        ? () => _exportPlayersCsv(players)
                        : null,
                    icon: const Icon(Icons.file_download_outlined, size: 18),
                    label: const Text('Export CSV'),
                  ),
                ],
              ),
            ],
          ),
        ),
        _playerFilterBar(),
        if (loading)
          const LinearProgressIndicator(
            semanticsLabel: 'Loading player records',
          )
        else if (visible.isEmpty)
          _PlayerSurface(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
              child: Text(
                roster == null
                    ? 'Player records are unavailable. Refresh to try again.'
                    : roster.players.isEmpty
                    ? 'No player accounts have been registered yet.'
                    : 'No players match the selected filters.',
                style: const TextStyle(color: _muted),
              ),
            ),
          )
        else
          _PlayerSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth >= 630) {
                      return _playerTable(visible, service);
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: Alignment.centerRight,
                          child: Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: TextButton.icon(
                              onPressed: () => _update(
                                () => _showCompactPlayerTable =
                                    !_showCompactPlayerTable,
                              ),
                              icon: Icon(
                                _showCompactPlayerTable
                                    ? Icons.view_agenda_outlined
                                    : Icons.table_rows_outlined,
                                size: 17,
                              ),
                              label: Text(
                                _showCompactPlayerTable
                                    ? 'Card view'
                                    : 'Full table',
                              ),
                              style: TextButton.styleFrom(
                                foregroundColor: _adminRailSelected,
                              ),
                            ),
                          ),
                        ),
                        if (_showCompactPlayerTable)
                          _playerTable(visible, service)
                        else
                          _playerCards(visible, service),
                      ],
                    );
                  },
                ),
                const Divider(height: 1, color: _border),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 10, 8),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    children: [
                      Text(
                        '${page * _playerPageSize + 1}–${page * _playerPageSize + visible.length} of ${players.length} players',
                        style: const TextStyle(color: _muted, fontSize: 13),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Previous player page',
                            onPressed: page > 0
                                ? () => _update(() => _playerPage = page - 1)
                                : null,
                            icon: const Icon(Icons.chevron_left_rounded),
                          ),
                          Text(
                            'Page ${page + 1} of $pages',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Next player page',
                            onPressed: page + 1 < pages
                                ? () => _update(() => _playerPage = page + 1)
                                : null,
                            icon: const Icon(Icons.chevron_right_rounded),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  ButtonStyle _playerBannerButton() => OutlinedButton.styleFrom(
    backgroundColor: _adminRailSelected,
    foregroundColor: Colors.white,
    disabledForegroundColor: _adminRailMuted,
    side: const BorderSide(color: Color(0xFF65958C)),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
  );

  Widget _playerFilterBar() {
    final inputShape = OutlineInputBorder(
      borderRadius: BorderRadius.circular(9),
      borderSide: const BorderSide(color: _border),
    );
    final search = TextField(
      key: const ValueKey('player-search'),
      controller: _playerSearch,
      onSubmitted: (_) => _applyPlayerFilters(),
      decoration: InputDecoration(
        labelText: 'Search players',
        hintText: 'Name, username, email, or ID',
        prefixIcon: const Icon(
          Icons.search_rounded,
          size: 18,
          color: _adminRailSelected,
        ),
        border: inputShape,
        enabledBorder: inputShape,
        isDense: true,
      ),
    );
    final status = InputDecorator(
      decoration: InputDecoration(
        labelText: 'Account status',
        border: inputShape,
        enabledBorder: inputShape,
        isDense: true,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<_PlayerStatus>(
          key: const ValueKey('player-status-filter'),
          value: _playerStatusSelection,
          hint: const Text('All Statuses'),
          isDense: true,
          isExpanded: true,
          items: [
            const DropdownMenuItem<_PlayerStatus>(child: Text('All Statuses')),
            for (final option in _PlayerStatus.values)
              DropdownMenuItem(value: option, child: Text(option.label)),
          ],
          onChanged: (status) => _update(() => _playerStatusSelection = status),
        ),
      ),
    );
    final apply = FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: _adminRailSelected,
        foregroundColor: Colors.white,
        minimumSize: const Size(84, 44),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
      ),
      onPressed: _applyPlayerFilters,
      child: const Text('Filter'),
    );

    return _PlayerSurface(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= 570) {
              return Row(
                spacing: 12,
                children: [
                  Expanded(child: search),
                  SizedBox(width: 188, child: status),
                  apply,
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                search,
                Row(
                  spacing: 10,
                  children: [
                    Expanded(child: status),
                    apply,
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  void _sortPlayers(_PlayerColumn column, bool ascending) => _update(() {
    _playerSort = column;
    _playerSortAscending = ascending;
    _playerPage = 0;
  });

  Widget _playerCards(List<_Player> players, _PlayerService? service) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ColoredBox(
          color: _expeditionMint,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
            child: Row(
              spacing: 10,
              children: [
                const Text(
                  'Sort by',
                  style: TextStyle(
                    color: _adminRail,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Expanded(
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<_PlayerColumn>(
                      value: _playerSort,
                      isExpanded: true,
                      items: [
                        for (final column in _PlayerColumn.values.where(
                          (column) =>
                              column.sortable &&
                              (column != _PlayerColumn.quizAttempts ||
                                  service?.supabase != null),
                        ))
                          DropdownMenuItem(
                            value: column,
                            child: Text(
                              column.label,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (column) {
                        if (column != null) _sortPlayers(column, true);
                      },
                    ),
                  ),
                ),
                IconButton(
                  tooltip: _playerSortAscending
                      ? 'Sort descending'
                      : 'Sort ascending',
                  color: _adminRailSelected,
                  onPressed: () =>
                      _sortPlayers(_playerSort, !_playerSortAscending),
                  icon: Icon(
                    _playerSortAscending
                        ? Icons.arrow_upward_rounded
                        : Icons.arrow_downward_rounded,
                    size: 18,
                  ),
                ),
              ],
            ),
          ),
        ),
        for (final player in players) ...[
          const Divider(height: 1, color: _border),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
            child: Row(
              children: [
                _PlayerAvatar(player: player, radius: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 5,
                    children: [
                      _playerNameLink(player, service),
                      Text(
                        player.id,
                        style: const TextStyle(color: _muted, fontSize: 12),
                      ),
                      _PlayerStatusLabel(status: player.status),
                    ],
                  ),
                ),
                _playerRowActions(player, service),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _playerNameLink(_Player player, _PlayerService? service) {
    return InkWell(
      onTap: () => _viewPlayer(player, service),
      borderRadius: BorderRadius.circular(4),
      child: Text(
        player.name,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: _adminRailSelected,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _playerTable(List<_Player> players, _PlayerService? service) {
    final connected = service?.supabase != null;
    final primaryColumns = [
      _PlayerColumn.avatar,
      _PlayerColumn.fullName,
      _PlayerColumn.id,
      _PlayerColumn.status,
      _PlayerColumn.actions,
      connected ? _PlayerColumn.quizAttempts : _PlayerColumn.gamesPlayed,
    ];
    final columns = [
      ...primaryColumns,
      ..._PlayerColumn.values.where(
        (column) =>
            !primaryColumns.contains(column) &&
            (connected
                ? column != _PlayerColumn.gamesPlayed
                : column != _PlayerColumn.quizAttempts),
      ),
    ];
    return DividerTheme(
      data: const DividerThemeData(color: _border, thickness: 1),
      child: Scrollbar(
        controller: _playerTableScroll,
        thumbVisibility: true,
        child: SingleChildScrollView(
          controller: _playerTableScroll,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.only(bottom: 8),
          child: DataTable(
            sortColumnIndex: columns.indexOf(_playerSort),
            sortAscending: _playerSortAscending,
            showCheckboxColumn: false,
            horizontalMargin: 12,
            columnSpacing: 12,
            headingRowHeight: 48,
            headingRowColor: const WidgetStatePropertyAll(_expeditionMint),
            headingTextStyle: const TextStyle(
              color: _adminRail,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
            dataRowMinHeight: 48,
            dataRowMaxHeight: 55,
            columns: [
              for (final column in columns)
                DataColumn(
                  columnWidth: FixedColumnWidth(column.width),
                  label: Flexible(
                    child: Text(column.label, maxLines: 2, softWrap: true),
                  ),
                  onSort: column.sortable
                      ? (_, ascending) => _sortPlayers(column, ascending)
                      : null,
                ),
            ],
            rows: [
              for (final (index, player) in players.indexed)
                DataRow(
                  key: ValueKey(player.id),
                  color: index.isOdd
                      ? const WidgetStatePropertyAll(Color(0xFFF8FBF9))
                      : null,
                  cells: [
                    for (final column in columns)
                      DataCell(switch (column) {
                        _PlayerColumn.avatar => _PlayerAvatar(player: player),
                        _PlayerColumn.fullName => _playerNameLink(
                          player,
                          service,
                        ),
                        _PlayerColumn.status => _PlayerStatusLabel(
                          status: player.status,
                        ),
                        _PlayerColumn.actions => _playerRowActions(
                          player,
                          service,
                        ),
                        _ => Text(
                          _playerCellValue(column, player),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: column.value(player) == null
                                ? _muted
                                : _adminRail,
                          ),
                        ),
                      }),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _playerRowActions(_Player player, _PlayerService? service) {
    final actions = _playerActionsFor(player)
        .where((action) => _playerCan(player, action, demo: service == null));
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filledTonal(
          key: ValueKey('view-player-${player.id}'),
          tooltip: 'View ${player.name}',
          icon: const Icon(Icons.visibility_outlined, size: 19),
          style: IconButton.styleFrom(
            backgroundColor: _expeditionMint,
            foregroundColor: _adminRailSelected,
          ),
          onPressed: () => _viewPlayer(player, service),
        ),
        if (actions.isNotEmpty)
          PopupMenuButton<_PlayerAction>(
            tooltip: 'Manage ${player.name}',
            icon: const Icon(
              Icons.more_horiz_rounded,
              color: _adminRailSelected,
            ),
            onSelected: (action) =>
                _viewPlayer(player, service, action: action),
            itemBuilder: (context) => [
              for (final action in actions)
                PopupMenuItem(value: action, child: Text(action.label)),
            ],
          ),
      ],
    );
  }

  String _playerCellValue(_PlayerColumn column, _Player player) =>
      switch (column) {
        _PlayerColumn.id => player.id,
        _PlayerColumn.fullName => player.name,
        _PlayerColumn.username => player.username,
        _PlayerColumn.email => player.email,
        _PlayerColumn.lastActive => _playerDate(context, player.lastActive),
        _PlayerColumn.status => player.status.label,
        _ => column.value(player)?.toString() ?? '—',
      };

  void _applyPlayerFilters() => _update(() {
    _playerQuery = _playerSearch.text.trim();
    _playerStatusFilter = _playerStatusSelection;
    _playerPage = 0;
  });

  Future<void> _exportPlayersCsv(List<_Player> players) async {
    const excluded = {_PlayerColumn.avatar, _PlayerColumn.actions};
    final useQuizAttempts = _playersService?.supabase != null;
    final columns = _PlayerColumn.values.where(
      (column) =>
          !excluded.contains(column) &&
          (useQuizAttempts
              ? column != _PlayerColumn.gamesPlayed
              : column != _PlayerColumn.quizAttempts),
    );
    String escapeCell(String raw) {
      final value =
          RegExp(r'^[=+@-]').hasMatch(raw.trimLeft()) ||
              raw.startsWith(RegExp(r'[\t\r\n]'))
          ? "'$raw"
          : raw;
      return '"${value.replaceAll('"', '""')}"';
    }

    final rows = [
      columns.map((column) => column.label),
      for (final player in players)
        columns.map(
          (column) => column == _PlayerColumn.lastActive
              ? player.lastActive?.toUtc().toIso8601String() ?? ''
              : _playerCellValue(column, player),
        ),
    ];
    await Clipboard.setData(
      ClipboardData(
        text: rows.map((row) => row.map(escapeCell).join(',')).join('\r\n'),
      ),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Filtered player CSV copied to clipboard.')),
    );
  }

  Future<void> _viewPlayer(
    _Player player,
    _PlayerService? service, {
    _PlayerAction? action,
  }) {
    final sessions = service == null
        ? _AdminDashboardState._recentSessions
              .where(
                (session) => session.handle == _demoPlayerHandles[player.id],
              )
              .toList()
        : const <_GameSession>[];
    final activity = service == null
        ? _demoPlayerActivity.putIfAbsent(player.id, () => [])
        : const <_PlayerRecord>[];
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => _PlayerProfilePage(
          player: player,
          service: service,
          demoSessions: sessions,
          demoActivity: activity,
          initialAction: action,
          onChanged: (updated) {
            if (!mounted) return;
            _update(() {
              if (service != null) {
                _playersRequest = service.roster();
              } else if (updated != null) {
                final index = _players.indexWhere(
                  (candidate) => candidate.id == updated.id,
                );
                if (index >= 0) _players[index] = updated;
              }
            });
          },
        ),
      ),
    );
  }
}

class _PlayerSurface extends StatelessWidget {
  const _PlayerSurface({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: _border),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

class _PlayerBanner extends StatelessWidget {
  const _PlayerBanner({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          colors: [_adminRail, _adminRailSelected],
        ),
      ),
      child: Padding(padding: const EdgeInsets.all(20), child: child),
    );
  }
}

class _PlayerAvatar extends StatelessWidget {
  const _PlayerAvatar({required this.player, this.radius = 17});
  final _Player player;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(player.avatarUrl ?? '');
    final initials = player.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part.characters.first)
        .join()
        .toUpperCase();
    final fallback = Center(
      child: Text(
        initials,
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
    );
    return CircleAvatar(
      radius: radius,
      backgroundColor: _expeditionMint,
      foregroundColor: _adminRailSelected,
      child:
          uri != null &&
              uri.scheme == 'https' &&
              uri.host.isNotEmpty &&
              uri.userInfo.isEmpty
          ? ClipOval(
              child: Image.network(
                uri.toString(),
                width: radius * 2,
                height: radius * 2,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fallback,
              ),
            )
          : fallback,
    );
  }
}

class _PlayerStatusLabel extends StatelessWidget {
  const _PlayerStatusLabel({required this.status});
  final _PlayerStatus status;

  @override
  Widget build(BuildContext context) {
    final (foreground, background) = switch (status) {
      _PlayerStatus.active => (_adminRailSelected, _expeditionMint),
      _PlayerStatus.pending => (
        const Color(0xFF755617),
        const Color(0xFFFFF3D5),
      ),
      _PlayerStatus.suspended => (
        const Color(0xFF774B00),
        const Color(0xFFFFF1D5),
      ),
      _PlayerStatus.deactivated => (_muted, _background),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Text(
          status.label,
          style: TextStyle(
            color: foreground,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

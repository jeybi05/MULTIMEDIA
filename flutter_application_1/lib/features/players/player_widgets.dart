part of '../../main.dart';

extension _PlayerManagementPage on _AdminDashboardState {
  static const _playerActionWidth = 96.0;

  _PlayerService? get _playersService {
    final url = widget.playersApiUrl.trim();
    if (url.isNotEmpty) return _PlayerService(url, widget.playersClient);
    final database = widget.supabase;
    return database == null ? null : _PlayerService.supabase(database);
  }

  Widget _playerManagementPage() {
    final service = _playersService;
    if (service == null) {
      return _playersWorkspace((players: _players, canExport: true), service);
    }
    return FutureBuilder<_PlayerRoster?>(
      future: _playersRequest ??= service.roster(),
      builder: (context, result) => _playersWorkspace(
        result.data,
        service,
        loading: result.connectionState == ConnectionState.waiting,
      ),
    );
  }

  Future<void> _pollPlayers() async {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (_location.workspace != _AdminWorkspace.players ||
        (lifecycle != null && lifecycle != AppLifecycleState.resumed) ||
        _pollingPlayers) {
      return;
    }
    final service = _playersService;
    if (service == null) return;
    final previous = _playersRequest;
    _pollingPlayers = true;
    try {
      final roster = await service.roster();
      if (mounted && roster != null && identical(previous, _playersRequest)) {
        _update(() {
          _playersRequest = Future.value(roster);
        });
      }
    } finally {
      _pollingPlayers = false;
    }
  }

  Widget _playerPresenceLabel(_Player player) => _AdminStatus(
    player.presenceLabel,
    player.online == true ? _AdminTone.positive : _AdminTone.neutral,
  );

  Widget _playersWorkspace(
    _PlayerRoster? roster,
    _PlayerService? service, {
    bool loading = false,
  }) {
    final records = _location.section == 'Player Records';
    final accounts = _location.section == 'Account Management';
    final title = records
        ? 'Player Records'
        : accounts
        ? 'Account Management'
        : 'Player directory';
    final description = records
        ? 'Inspect submitted records and review individual results.'
        : accounts
        ? 'Review verification status, registration and recorded account activity.'
        : 'Find registered explorers and review their accounts and online activity.';
    final refresh = service == null || loading
        ? null
        : () {
            final request = service.roster();
            _update(() {
              _playersRequest = request;
            });
          };

    if (records) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          _playersHeading(title, description, service, _PlayerScene.records),
          if (roster != null)
            _PlayersRecordsWorkspace(
              players: roster.players,
              service: service,
              canExport: roster.canExport,
              refreshRoster: refresh,
              demoRuns: _playerDemoSessions,
              openProfile: (player) =>
                  _viewPlayer(player, service, tab: _PlayerTab.gameHistory),
            )
          else
            _playerRosterState(
              loading: loading,
              message: 'Player records are unavailable. Refresh to try again.',
            ),
          if (roster == null && refresh != null)
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: refresh,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Refresh'),
              ),
            ),
        ],
      );
    }

    final players = _matchingPlayers(roster?.players ?? const []);
    final pages = math.max(
      1,
      (players.length + _playerRowsPerPage - 1) ~/ _playerRowsPerPage,
    );
    final page = _playerPage.clamp(0, pages - 1);
    final visible = players
        .skip(page * _playerRowsPerPage)
        .take(_playerRowsPerPage)
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        _playersHeading(
          title,
          description,
          service,
          accounts ? _PlayerScene.accounts : _PlayerScene.directory,
        ),
        if (roster != null) _playerSummary(roster.players, accounts: accounts),
        if (accounts && roster != null)
          _PlayerRosterAnalytics(
            key: ValueKey(accounts),
            players: roster.players,
            accounts: accounts,
            loadDashboard: switch (service?.supabase) {
              final database? => (range) => _requestSupabaseDashboard(
                database,
                range,
              ),
              null => null,
            },
          ),
        _playerFilterBar(
          refresh: refresh,
          hasService: service != null,
          export: roster?.canExport == true && players.isNotEmpty
              ? () => _showPlayerExport(players, accounts: accounts)
              : null,
          hasRegistration:
              roster?.players.any(
                (player) => player.registrationDate != null,
              ) ??
              false,
        ),
        if (loading || visible.isEmpty)
          _playerRosterState(
            loading: loading,
            message: roster == null
                ? 'Player records are unavailable. Refresh to try again.'
                : roster.players.isEmpty
                ? 'No player accounts have been registered yet.'
                : 'No players match the selected filters.',
          )
        else
          _PlayerPanelSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LayoutBuilder(
                  builder: (context, bounds) => bounds.maxWidth < 780
                      ? _playerCards(visible, service, accounts: accounts)
                      : _playerTable(visible, service, accounts: accounts),
                ),
                const Divider(height: 1, color: _border),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 10, 8),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 10,
                    children: [
                      Text(
                        '${page * _playerRowsPerPage + 1}–${page * _playerRowsPerPage + visible.length} of ${players.length} players',
                        style: const TextStyle(color: _muted, fontSize: 13),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 6,
                        children: [
                          const Text(
                            'Rows per page',
                            style: TextStyle(fontSize: 12, color: _muted),
                          ),
                          DropdownButton<int>(
                            value: _playerRowsPerPage,
                            isDense: true,
                            items: const [
                              DropdownMenuItem(value: 6, child: Text('6')),
                              DropdownMenuItem(value: 10, child: Text('10')),
                              DropdownMenuItem(value: 25, child: Text('25')),
                            ],
                            onChanged: (size) {
                              if (size == null) return;
                              _update(() {
                                _playerRowsPerPage = size;
                                _playerPage = 0;
                              });
                            },
                          ),
                        ],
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
                            style: _adminNumber.copyWith(fontSize: 13),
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

  Widget _playersHeading(
    String title,
    String description,
    _PlayerService? service,
    _PlayerScene scene,
  ) => _PlayerCinematicHero(
    scene: scene,
    child: LayoutBuilder(
      builder: (context, bounds) => Row(
        spacing: 15,
        children: [
          if (bounds.maxWidth >= 440)
            _PlayerEmblem(scene.icon, scene.color, size: 66),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 7,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: Colors.white,
                    fontFamily: 'Outfit',
                    fontSize: bounds.maxWidth >= 440 ? 37 : 28,
                    fontWeight: FontWeight.w800,
                    height: 1.05,
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 470),
                  child: Text(
                    description,
                    style: const TextStyle(
                      color: _adminRailText,
                      height: 1.35,
                      fontSize: 14,
                    ),
                  ),
                ),
                if (service == null)
                  const Text(
                    'Demo workspace · Session-local preview',
                    style: TextStyle(color: Color(0xFFBCE6D0), fontSize: 12),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _playerRosterState({required bool loading, required String message}) =>
      _PlayerPanelSurface(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: loading
              ? const LinearProgressIndicator(
                  semanticsLabel: 'Loading player records',
                )
              : _AdminNotice(message, icon: Icons.group_outlined, inline: true),
        ),
      );

  Widget _playerSummary(List<_Player> players, {required bool accounts}) {
    final enabled = players
        .where((player) => player.status == _PlayerStatus.active)
        .length;
    String count(bool known, int value) =>
        known || players.isEmpty ? '$value' : 'Unavailable';
    return _PlayerMetricGrid(
      metrics: [
        (
          'Registered players',
          '${players.length}',
          'Accounts returned by the directory',
          Icons.groups_2_outlined,
        ),
        if (accounts) ...[
          (
            'Enabled accounts',
            '$enabled',
            'Accounts with access',
            Icons.verified_user_outlined,
          ),
          (
            'Pending verification',
            '${players.where((player) => player.status == _PlayerStatus.pending).length}',
            'Accounts awaiting verification',
            Icons.mark_email_unread_outlined,
          ),
          (
            'Suspended accounts',
            '${players.where((player) => player.status == _PlayerStatus.suspended).length}',
            'Current recorded account status',
            Icons.pause_circle_outline,
          ),
        ] else ...[
          (
            'Players online now',
            count(
              players.any((player) => player.online != null),
              players.where((player) => player.online == true).length,
            ),
            'Refreshes every 20 seconds',
            Icons.sensors_rounded,
          ),
        ],
      ],
    );
  }

  List<_Player> _matchingPlayers(List<_Player> players) {
    final query = _playerQuery.toLowerCase();
    final filtered = players.where((player) {
      final text =
          '${player.name} ${player.username} ${player.email} ${player.id}';
      return (_playerStatusFilter == null ||
              player.status == _playerStatusFilter) &&
          (!_playerOnlineOnly || player.online == true) &&
          (!_playerRecentRegistrations ||
              _playerWithin30Days(player.registrationDate)) &&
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

  Widget _playerFilterBar({
    required bool hasRegistration,
    required bool hasService,
    VoidCallback? refresh,
    VoidCallback? export,
  }) => _PlayerPanelSurface(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: LayoutBuilder(
        builder: (context, bounds) {
          double width(double preferred) =>
              math.min(preferred, bounds.maxWidth);
          return Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: width(300),
                child: TextField(
                  key: const ValueKey('player-search'),
                  controller: _playerSearch,
                  onSubmitted: (_) => _applyPlayerFilters(),
                  decoration: const InputDecoration(
                    labelText: 'Search players',
                    hintText: 'Name, username, email, or ID',
                    prefixIcon: Icon(Icons.search_rounded, size: 18),
                    isDense: true,
                  ),
                ),
              ),
              SizedBox(
                width: width(194),
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Account status',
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
                        const DropdownMenuItem(child: Text('All Statuses')),
                        for (final status in _PlayerStatus.values)
                          DropdownMenuItem(
                            value: status,
                            child: Text(status.label),
                          ),
                      ],
                      onChanged: (value) =>
                          _update(() => _playerStatusSelection = value),
                    ),
                  ),
                ),
              ),
              if (hasRegistration)
                FilterChip(
                  selected: _playerRecentRegistrations,
                  label: const Text('Registered in last 30 days'),
                  onSelected: (value) => _update(() {
                    _playerRecentRegistrations = value;
                    _playerPage = 0;
                  }),
                ),
              FilledButton(
                onPressed: _applyPlayerFilters,
                style: FilledButton.styleFrom(
                  backgroundColor: _playerJade,
                  minimumSize: const Size(0, 42),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 7,
                  children: [
                    Icon(Icons.filter_alt_outlined, size: 18),
                    Text('Filter'),
                  ],
                ),
              ),
              ValueListenableBuilder(
                valueListenable: _playerSearch,
                builder: (context, value, child) => TextButton(
                  onPressed:
                      value.text.isEmpty &&
                          _playerQuery.isEmpty &&
                          _playerStatusSelection == null &&
                          !_playerOnlineOnly &&
                          !_playerRecentRegistrations
                      ? null
                      : () {
                          _playerSearch.clear();
                          _update(() {
                            _playerQuery = '';
                            _playerStatusSelection = null;
                            _playerStatusFilter = null;
                            _playerOnlineOnly = false;
                            _playerRecentRegistrations = false;
                            _playerPage = 0;
                          });
                        },
                  child: const Text('Clear filters'),
                ),
              ),
              if (hasService)
                OutlinedButton.icon(
                  onPressed: refresh,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Refresh'),
                ),
              Tooltip(
                message: 'Export all matching players as Excel or CSV',
                child: OutlinedButton.icon(
                  onPressed: export,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _playerJade,
                    backgroundColor: _playerJade.withValues(alpha: .06),
                  ),
                  icon: const Icon(Icons.download_rounded, size: 18),
                  label: const Text('Export'),
                ),
              ),
              FilterChip(
                selected: _playerOnlineOnly,
                label: const Text('Online only'),
                onSelected: (value) => _update(() {
                  _playerOnlineOnly = value;
                  _playerPage = 0;
                }),
              ),
            ],
          );
        },
      ),
    ),
  );

  void _sortPlayers(_PlayerColumn column, bool ascending) => _update(() {
    _playerSort = column;
    _playerSortAscending = ascending;
    _playerPage = 0;
  });

  Widget _playerCards(
    List<_Player> players,
    _PlayerService? service, {
    required bool accounts,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
        child: Row(
          spacing: 10,
          children: [
            const Text('Sort by'),
            Expanded(
              child: DropdownButtonHideUnderline(
                child: DropdownButton<_PlayerColumn>(
                  value: _playerSort,
                  isExpanded: true,
                  items: [
                    for (final column in [
                      _PlayerColumn.id,
                      _PlayerColumn.fullName,
                      _PlayerColumn.registered,
                      _PlayerColumn.status,
                      _PlayerColumn.presence,
                      _PlayerColumn.lastActive,
                      _PlayerColumn.email,
                      _PlayerColumn.quizAttempts,
                    ])
                      DropdownMenuItem(
                        value: column,
                        child: Text(
                          column == _PlayerColumn.fullName
                              ? 'Player'
                              : column.label,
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
              onPressed: () => _sortPlayers(_playerSort, !_playerSortAscending),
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
      for (final player in players) ...[
        const Divider(height: 1, color: _border),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 6, 12),
          child: Row(
            spacing: 10,
            children: [
              _PlayerAvatar(player: player, radius: 19),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    _playerNameLink(player, service, accounts: accounts),
                    _PlayerCellText(player.email),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        _PlayerStatusLabel(status: player.status),
                        _playerPresenceLabel(player),
                      ],
                    ),
                    if (accounts)
                      Text(
                        'Email verification: ${player.verificationLabel(supabase: service?.supabase != null) ?? 'Unavailable'}',
                        style: const TextStyle(fontSize: 12, color: _muted),
                      ),
                    if (accounts)
                      _PlayerCellText('Registered ${player.registered ?? '—'}')
                    else if (player.quizAttempts case final int attempts)
                      _PlayerCellText('$attempts pilot submissions'),
                  ],
                ),
              ),
              _playerRowActions(player, service, accounts: accounts),
            ],
          ),
        ),
      ],
    ],
  );

  Widget _playerNameLink(
    _Player player,
    _PlayerService? service, {
    required bool accounts,
  }) => Tooltip(
    message: player.name,
    child: InkWell(
      onTap: () => _viewPlayer(
        player,
        service,
        tab: accounts ? _PlayerTab.accountActivity : _PlayerTab.overview,
      ),
      borderRadius: BorderRadius.circular(4),
      child: Text(
        player.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: _adminRailSelected,
          fontWeight: FontWeight.w800,
        ),
      ),
    ),
  );

  Widget _playerTable(
    List<_Player> players,
    _PlayerService? service, {
    required bool accounts,
  }) {
    final columns = [
      (_PlayerColumn.fullName, 6, 'Player'),
      (_PlayerColumn.email, 6, 'Email address'),
      (_PlayerColumn.status, 5, 'Account status'),
      (_PlayerColumn.presence, 3, 'Presence'),
      (_PlayerColumn.registered, 4, 'Registered'),
      (_PlayerColumn.lastActive, 5, 'Last activity'),
      if (!accounts) (_PlayerColumn.quizAttempts, 3, 'Quiz attempts'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            spacing: 12,
            children: [
              for (final (column, flex, label) in columns)
                Expanded(
                  flex: flex,
                  child: TextButton(
                    style: TextButton.styleFrom(
                      alignment: column == _PlayerColumn.quizAttempts
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      padding: EdgeInsets.zero,
                      foregroundColor: _muted,
                    ),
                    key: ValueKey('player-sort-${column.name}'),
                    onPressed: () => _sortPlayers(
                      column,
                      _playerSort != column || !_playerSortAscending,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 2,
                      children: [
                        Flexible(
                          child: Text(
                            label,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        if (_playerSort == column)
                          Icon(
                            _playerSortAscending
                                ? Icons.arrow_upward
                                : Icons.arrow_downward,
                            size: 13,
                          ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(
                width: _playerActionWidth,
                child: Text(
                  'Actions',
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    color: _muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        for (final (index, player) in players.indexed) ...[
          const Divider(height: 1, color: _border),
          Material(
            color: index.isEven ? _surface : const Color(0xFFF6FAF6),
            child: InkWell(
              onTap: () => _viewPlayer(
                player,
                service,
                tab: accounts
                    ? _PlayerTab.accountActivity
                    : _PlayerTab.overview,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                child: Row(
                  spacing: 12,
                  children: [
                    for (final (column, flex, _) in columns)
                      Expanded(
                        flex: flex,
                        child: switch (column) {
                          _PlayerColumn.fullName => Row(
                            spacing: 8,
                            children: [
                              _PlayerAvatar(player: player),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  spacing: 3,
                                  children: [
                                    _playerNameLink(
                                      player,
                                      service,
                                      accounts: accounts,
                                    ),
                                    if (player.username.isNotEmpty)
                                      _PlayerCellText('@${player.username}'),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          _PlayerColumn.status => Align(
                            alignment: Alignment.centerLeft,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 4,
                              children: [
                                _PlayerStatusLabel(status: player.status),
                                if (accounts)
                                  _PlayerCellText(
                                    'Email: ${player.verificationLabel(supabase: service?.supabase != null) ?? 'Unavailable'}',
                                  ),
                              ],
                            ),
                          ),
                          _PlayerColumn.presence => Align(
                            alignment: Alignment.centerLeft,
                            child: _playerPresenceLabel(player),
                          ),
                          _PlayerColumn.quizAttempts => Align(
                            alignment: Alignment.centerRight,
                            child: _PlayerCellText(
                              _playerCellValue(column, player),
                            ),
                          ),
                          _ => _PlayerCellText(
                            _playerCellValue(column, player),
                          ),
                        },
                      ),
                    SizedBox(
                      width: _playerActionWidth,
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: _playerRowActions(
                          player,
                          service,
                          accounts: accounts,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _playerRowActions(
    _Player player,
    _PlayerService? service, {
    required bool accounts,
  }) {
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
          onPressed: () => _viewPlayer(
            player,
            service,
            tab: accounts ? _PlayerTab.accountActivity : _PlayerTab.overview,
          ),
        ),
        PopupMenuButton<Object>(
          tooltip: 'Manage ${player.name}',
          icon: const Icon(Icons.more_horiz_rounded, color: _adminRailSelected),
          onSelected: (action) {
            if (action is _PlayerAction) {
              _viewPlayer(player, service, action: action);
            } else if (action == 'records') {
              _viewPlayer(player, service, tab: _PlayerTab.gameHistory);
            } else {
              _copyPlayerText(
                context,
                action == 'id' ? player.id : player.email,
                action == 'id' ? 'Player ID' : 'Email address',
              );
            }
          },
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'records',
              child: Text('View player records'),
            ),
            const PopupMenuItem(value: 'id', child: Text('Copy player ID')),
            if (player.email.isNotEmpty)
              const PopupMenuItem(
                value: 'email',
                child: Text('Copy email address'),
              ),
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
        _PlayerColumn.registered => player.registered ?? '—',
        _PlayerColumn.lastActive => _playerDate(context, player.lastActive),
        _PlayerColumn.status => player.status.label,
        _ => column.value(player)?.toString() ?? '—',
      };

  void _applyPlayerFilters() => _update(() {
    _playerQuery = _playerSearch.text.trim();
    _playerStatusFilter = _playerStatusSelection;
    _playerPage = 0;
  });

  Future<void> _showPlayerExport(
    List<_Player> players, {
    required bool accounts,
  }) => _showAdminExportDialog(
    context,
    title: accounts ? 'Export player accounts' : 'Export players',
    summary: '${_formatReportNumber(players.length)} '
        '${players.length == 1 ? 'matching player' : 'matching players'}',
    description:
        'Exports all matching rows across pages. Choose Excel for a formatted report or CSV for raw data.',
    export: ({required workbook}) => unawaited(
      _exportPlayers(players, accounts: accounts, workbook: workbook),
    ),
  );

  Future<void> _exportPlayers(
    List<_Player> players, {
    required bool accounts,
    required bool workbook,
  }) async {
    final headers = [
      'Player ID',
      'Player Name',
      'Username',
      if (accounts) ...[
        'Email Address',
        'Account Status',
        'Email Verification Status',
      ] else ...[
        'Rank',
        'XP',
        'Presence',
      ],
      'Registration Date',
      'Last Activity (UTC)',
    ];
    final rows = <List<Object?>>[
      for (final player in players)
        [
          player.id,
          player.name,
          player.username,
          if (accounts) ...[
            player.email,
            player.status == _PlayerStatus.unknown ? null : player.status.label,
            switch (player.emailVerified) {
              true => 'Verified',
              false => 'Pending',
              null => null,
            },
          ] else ...[
            player.rank,
            player.xp,
            player.online == null ? null : player.presenceLabel,
          ],
          player.registrationDate,
          player.lastActive,
        ],
    ];
    final generatedAt = DateTime.now().toUtc();
    final type = accounts ? 'account-management' : 'all-players';
    final extension = workbook ? 'xlsx' : 'csv';
    final filename = 'ecosort-$type-${_dashboardDate(generatedAt)}.$extension';
    if (workbook) {
      final sheet = accounts ? 'Account Management' : 'All Players';
      final filters = [
        if (_playerQuery.isNotEmpty) 'search = $_playerQuery',
        if (_playerStatusFilter case final status?) 'status = ${status.label}',
        if (_playerOnlineOnly) 'online only',
      ].join(' · ');
      try {
        final bytes = buildAdminExportWorkbook(
          worksheet: sheet,
          title: 'EcoSort | $sheet',
          generatedAt: generatedAt,
          headers: headers,
          rows: rows,
          dateOnlyColumns: const {6},
          reportContext: _playerRecentRegistrations
              ? 'Registration scope: last 30 days (UTC)'
              : 'Registration scope: all time (UTC)',
          reportFilters: 'Applied filters: ${filters.isEmpty ? 'None' : filters}',
        );
        _showPlayerDownloadNotice(
          downloadSpreadsheetWorkbook(filename, bytes)
              ? 'Excel download started. $filename'
              : 'Open Web Admin in a browser to download Excel.',
        );
      } on Exception {
        _showPlayerDownloadNotice(
          'Could not download the Excel report. Try again or export as CSV.',
        );
      }
      return;
    }

    final csv = _playerCsv([
      headers,
      for (final row in rows)
        [
          for (final (index, value) in row.indexed)
            switch (value) {
              DateTime() =>
                index == 6
                    ? _dashboardDate(value)
                    : value.toUtc().toIso8601String(),
              _ => value?.toString() ?? '',
            },
        ],
    ]);
    try {
      if (downloadAnalyticsCsv(filename, csv)) {
        _showPlayerDownloadNotice('CSV download started. $filename');
        return;
      }
    } on Exception {
      // The clipboard is still available when the browser download fails.
    }
    await _copyPlayerText(context, csv, 'Filtered player CSV');
  }

  void _showPlayerDownloadNotice(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  List<_GameSession> _playerDemoSessions(_Player player) => _AdminDashboardState
      ._recentSessions
      .where((session) => session.handle == _demoPlayerHandles[player.id])
      .toList();

  Future<void> _viewPlayer(
    _Player player,
    _PlayerService? service, {
    _PlayerAction? action,
    _PlayerTab tab = _PlayerTab.overview,
  }) {
    final sessions = service == null
        ? _playerDemoSessions(player)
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
          initialTab: tab,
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
  Widget build(BuildContext context) =>
      _AdminSurface(raised: true, child: child);
}

class _PlayerPanelSurface extends StatelessWidget {
  const _PlayerPanelSurface({
    super.key,
    required this.child,
    this.tint = _playerTeal,
  });

  final Widget child;
  final Color tint;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(18),
      boxShadow: [
        const BoxShadow(
          color: Color(0x16144832),
          blurRadius: 12,
          offset: Offset(0, 5),
        ),
        BoxShadow(
          color: tint.withValues(alpha: .12),
          blurRadius: 3,
          offset: const Offset(0, 1),
        ),
      ],
    ),
    child: Material(
      color: const Color(0xFFFBFEFC),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: Color.lerp(const Color(0xFFE3F1E8), tint, .16)!,
        ),
      ),
      child: child,
    ),
  );
}

class _PlayerCinematicHero extends StatelessWidget {
  const _PlayerCinematicHero({
    required this.scene,
    required this.child,
    this.mascotAsset,
    this.bannerHeight,
  });

  final _PlayerScene scene;
  final Widget child;
  final String? mascotAsset;
  final double? bannerHeight;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final wide = bounds.maxWidth >= 690;
      final profile = scene == _PlayerScene.profile;
      final figureWidth = (bounds.maxWidth * .32).clamp(200.0, 355.0);
      final height = bannerHeight ?? (profile ? 205.0 : 152.0);
      return Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(23),
          boxShadow: const [
            BoxShadow(
              color: Color(0x38275E4C),
              blurRadius: 18,
              offset: Offset(0, 7),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(23),
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              Positioned.fill(
                child: Image.asset(
                  'assets/expedition/lagoon.jpg',
                  fit: BoxFit.cover,
                  alignment: scene == _PlayerScene.records
                      ? const Alignment(0, -.25)
                      : scene == _PlayerScene.accounts
                      ? const Alignment(0, .08)
                      : const Alignment(0, .24),
                  excludeFromSemantics: true,
                ),
              ),
              Positioned.fill(
                child: CustomPaint(
                  painter: _PlayerHeroShade(wide: wide, profile: profile),
                ),
              ),
              Positioned(
                right: 0,
                top: 2,
                bottom: 0,
                width: wide ? figureWidth : 112,
                child: IgnorePointer(
                  child: Opacity(
                    opacity: wide ? 1 : .23,
                    child: Image.asset(
                      mascotAsset ??
                          'assets/expedition/players/${scene.name}.webp',
                      fit: BoxFit.contain,
                      alignment: Alignment.bottomCenter,
                      excludeFromSemantics: true,
                      errorBuilder: (_, _, _) => Image.asset(
                        'assets/expedition/shelly.png',
                        fit: BoxFit.contain,
                        alignment: Alignment.bottomCenter,
                        excludeFromSemantics: true,
                      ),
                    ),
                  ),
                ),
              ),
              ConstrainedBox(
                constraints: BoxConstraints(minHeight: wide ? height : 130),
                child: Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    23,
                    18,
                    wide ? figureWidth * .91 : 22,
                    18,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    heightFactor: 1,
                    child: child,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _PlayerHeroShade extends CustomPainter {
  const _PlayerHeroShade({required this.wide, required this.profile});
  final bool wide;
  final bool profile;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = LinearGradient(
          colors: wide
              ? const [Color(0xFA002D23), Color(0xE4045549), Color(0x12006E59)]
              : const [Color(0xF6003027), Color(0xCB064A40), Color(0xA109635A)],
          stops: const [0, .47, 1],
        ).createShader(bounds),
    );
    if (!wide) return;
    final edge = Path()
      ..moveTo(0, 2)
      ..lineTo(size.width * .47, 2)
      ..cubicTo(
        size.width * .57,
        2,
        size.width * .65,
        size.height - 4,
        size.width * .81,
        size.height - 4,
      );
    final area = Path.from(edge)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          colors: [
            const Color(0xD3003227),
            profile ? const Color(0x16007363) : const Color(0x87006557),
            const Color(0x00007363),
          ],
          stops: const [0, .55, 1],
        ).createShader(bounds),
    );
    canvas.drawPath(
      edge,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..shader = const LinearGradient(
          colors: [Color(0xDBBBF393), Color(0xB6C5FFF1), Color(0x00FFFFFF)],
          stops: [0, .50, .90],
        ).createShader(bounds),
    );
  }

  @override
  bool shouldRepaint(_PlayerHeroShade oldDelegate) =>
      oldDelegate.wide != wide || oldDelegate.profile != profile;
}

class _PlayerAvatar extends StatelessWidget {
  const _PlayerAvatar({required this.player, this.radius = 17});
  final _Player player;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(player.avatarUrl ?? '');
    final portrait = switch (player.avatarId) {
      'mika' => 'mika.webp',
      'kai' || 'amara' || 'mateo' || 'lin' => 'avatar_${player.avatarId}.jpg',
      'avatar-diver' ||
      'avatar-ranger' ||
      'avatar-ecologist' => '${player.avatarId}.jpg',
      _ => null,
    };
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
      child: portrait != null
          ? ClipOval(
              child: Image.asset(
                'assets/expedition/players/avatars/$portrait',
                width: radius * 2,
                height: radius * 2,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fallback,
              ),
            )
          : uri != null &&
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
    final tone = switch (status) {
      _PlayerStatus.active => _AdminTone.positive,
      _PlayerStatus.pending => _AdminTone.caution,
      _PlayerStatus.suspended => _AdminTone.danger,
      _PlayerStatus.deactivated => _AdminTone.neutral,
      _PlayerStatus.unknown => _AdminTone.neutral,
    };
    return _AdminStatus(status.label, tone);
  }
}

bool _playerWithin30Days(DateTime? date) {
  if (date == null) return false;
  final now = DateTime.now().toUtc();
  final today = DateTime.utc(now.year, now.month, now.day);
  return !date.isBefore(today.subtract(const Duration(days: 29))) &&
      date.isBefore(today.add(const Duration(days: 1)));
}

String _playerCsv(Iterable<Iterable<String>> rows) {
  String escape(String raw) {
    final protected =
        RegExp(r'^[=+@-]').hasMatch(raw.trimLeft()) ||
            raw.startsWith(RegExp(r'[\t\r\n]'))
        ? "'$raw"
        : raw;
    return '"${protected.replaceAll('"', '""')}"';
  }

  return rows.map((row) => row.map(escape).join(',')).join('\r\n');
}

Future<void> _copyPlayerText(
  BuildContext context,
  String value,
  String label,
) async {
  var message = '$label copied to clipboard.';
  try {
    await Clipboard.setData(ClipboardData(text: value));
  } on Exception {
    message = 'Could not copy $label. Try again.';
  }
  if (context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

class _PlayerCellText extends StatelessWidget {
  const _PlayerCellText(this.value);
  final String value;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: value,
    child: Text(
      value,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(color: _muted, fontSize: 13),
    ),
  );
}

class _PlayerMetricGrid extends StatelessWidget {
  const _PlayerMetricGrid({required this.metrics});
  final List<(String, String, String, IconData)> metrics;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final columns = bounds.maxWidth >= 880
          ? metrics.length
          : bounds.maxWidth >= 380
          ? 2
          : 1;
      return _AdminMetricRows(
        columns: columns,
        cards: [
          for (final (index, metric) in metrics.indexed)
            _metricCard(metric, index),
        ],
      );
    },
  );

  Widget _metricCard((String, String, String, IconData) metric, int index) {
    final (label, value, detail, icon) = metric;
    final tint = label == 'Suspended accounts'
        ? _playerRed
        : const [_playerTeal, _playerLime, _playerGold, _playerViolet][index %
              4];
    return _AdminMetricCard(
      label: label,
      value: value,
      detail: detail,
      icon: icon,
      tint: tint,
    );
  }
}

class _AdminMetricRows extends StatelessWidget {
  const _AdminMetricRows({required this.cards, required this.columns});

  final List<Widget> cards;
  final int columns;

  @override
  Widget build(BuildContext context) => Column(
    spacing: 12,
    children: [
      for (var offset = 0; offset < cards.length; offset += columns)
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              for (var index = offset; index < offset + columns; index++)
                Expanded(
                  child: index < cards.length
                      ? cards[index]
                      : const SizedBox.shrink(),
                ),
            ],
          ),
        ),
    ],
  );
}

class _AdminMetricCard extends StatelessWidget {
  const _AdminMetricCard({
    required this.label,
    required this.value,
    required this.detail,
    required this.icon,
    required this.tint,
    this.excludeValueSemantics = false,
  });

  final String label;
  final String value;
  final String detail;
  final IconData icon;
  final Color tint;
  final bool excludeValueSemantics;

  @override
  Widget build(BuildContext context) => _PlayerPanelSurface(
    tint: tint,
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white,
            const Color(0xFFF6FCF8),
            Color.alphaBlend(tint.withValues(alpha: .13), Colors.white),
          ],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -10,
            bottom: -12,
            child: ExcludeSemantics(
              child: Icon(icon, size: 102, color: tint.withValues(alpha: .075)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              spacing: 11,
              children: [
                _PlayerEmblem(
                  icon,
                  tint,
                  size: 50,
                  art: switch (icon) {
                    Icons.emoji_events_rounded =>
                      'assets/expedition/metrics/trophy.png',
                    _ => null,
                  },
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 3,
                    children: [
                      Text(
                        label,
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      ExcludeSemantics(
                        excluding: excludeValueSemantics,
                        child: Text(
                          value,
                          style: _adminNumber.copyWith(
                            fontSize: value == 'Unavailable' ? 16 : 29,
                            color: _ink,
                          ),
                        ),
                      ),
                      Text(
                        detail,
                        style: const TextStyle(color: _muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

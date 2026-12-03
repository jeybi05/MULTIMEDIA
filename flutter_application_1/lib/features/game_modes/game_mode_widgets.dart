part of '../../main.dart';

extension _GameModeManagementPage on _AdminDashboardState {
  _GameService? get _gameService {
    final endpoint = widget.gamesApiUrl.trim();
    if (endpoint.isNotEmpty) return _GameService(endpoint, widget.gamesClient);
    return switch (widget.supabase) {
      final database? => _GameService.supabase(database),
      null => null,
    };
  }

  Widget _gameModeManagementPage({String? mode}) {
    return FutureBuilder<_GameCatalog?>(
      future: _libraryGameRequest ??= _loadLibraryGameCatalog(),
      builder: (context, result) {
        final catalog = result.data;
        if (result.connectionState == ConnectionState.waiting) {
          return const LinearProgressIndicator(
            semanticsLabel: 'Loading game catalog',
          );
        }
        if (catalog == null) {
          return const Text('The bundled game catalog is unavailable.');
        }
        final game = _ManagedGame.values
            .where((game) => game.nameOnMenu == mode)
            .firstOrNull;
        return game == null
            ? _gameOverview(catalog)
            : _managedGame(catalog, game);
      },
    );
  }

  Widget _gameOverview(_GameCatalog catalog) {
    final service = _gameService;
    if (service == null) return _managedGames(catalog, const {});

    return FutureBuilder<List<_GameJson?>>(
      future: _gameOverviewRequest ??= Future.wait([
        for (final game in _ManagedGame.values)
          _gameRemote.putIfAbsent(game, () => service.fetch(game)),
      ]),
      builder: (context, result) {
        if (result.connectionState == ConnectionState.waiting) {
          return const LinearProgressIndicator(
            semanticsLabel: 'Loading game information',
          );
        }
        return _managedGames(catalog, {
          for (final (index, game) in _ManagedGame.values.indexed)
            game: result.data?[index],
        });
      },
    );
  }

  _GameJson _general(
    _GameCatalog catalog,
    _ManagedGame game, [
    _GameJson? remote,
  ]) => {
    ...catalog.general(game),
    ..._gameObject(remote?['general']),
    if (_gameService == null) ...?_gameGeneralEdits[game],
  };

  Widget _managedGames(
    _GameCatalog catalog,
    Map<_ManagedGame, _GameJson?> remote,
  ) {
    final information = {
      for (final game in _ManagedGame.values)
        game: _general(catalog, game, remote[game]),
    };
    final games = _ManagedGame.values.toList()
      ..sort((a, b) {
        num order(_ManagedGame game) =>
            switch (information[game]?['displayOrder']) {
              final num value => value,
              _ => game.index + 1,
            };
        return order(a).compareTo(order(b));
      });

    final totalLevels = _ManagedGame.values.fold<int>(
      0,
      (sum, g) => sum + catalog.levels(g).length,
    );
    final totalStars = totalLevels * 3;
    final totalSpecimens = catalog.wasteLibrary?.items.length ?? 40;
    final totalQuestions = catalog.questions.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 18,
      children: [
        _GameCinematicHero(
          eyebrow: 'ECOSORT GAME CONTROL CENTER',
          title: 'Game settings overview',
          description: 'Inspect and manage the three official EcoSort game stations, campaign definitions, waste classifications, and quiz bank configurations.',
          gradientColors: const [
            Color(0xFF0E2A23),
            Color(0xFF17493B),
            Color(0xFF216651),
          ],
          accent: _playerJade,
          backdropAsset: 'assets/expedition/games/campaign-depot.webp',
          mascotAsset: 'assets/expedition/games/mascot-ocean-guardian.png',
          bannerArt: 'assets/expedition/games/campaign-depot.webp',
          badges: [
            _GameSourceBadge(
              label: _gameService == null
                  ? 'Bundled mobile catalog · Session-local edits'
                  : 'Remote game service',
              color: _adminEmerald,
              icon: _gameService == null
                  ? Icons.laptop_mac_rounded
                  : Icons.cloud_done_outlined,
            ),
          ],
          metrics: [
            ('Game stations', '${games.length}'),
            ('Total stages', '12'),
            ('Campaign levels', '$totalLevels'),
            ('Available stars', '$totalStars'),
          ],
        ),
        if (_gameService == null)
          _gameNotice(
            icon: Icons.info_outline_rounded,
            child: const Text('Demo settings stay in this console session.'),
          ),
        if (remote.values.any((game) => game == null))
          _gameNotice(
            icon: Icons.cloud_off_outlined,
            child: const Text(
              'Some records are unavailable. Bundled game information is shown where needed.',
            ),
          ),
        _GameEqualGrid(
          desktopColumns: 6,
          tabletColumns: 3,
          desktopBreakpoint: 1180,
          tabletBreakpoint: 560,
          gap: 12,
          children: [
            _GameKpiCard(
              label: 'Active stations',
              value: '${games.length}',
              icon: Icons.sports_esports_rounded,
              color: _playerJade,
            ),
            const _GameKpiCard(
              label: 'Campaign stages',
              value: '12',
              icon: Icons.flag_rounded,
              color: _playerTeal,
            ),
            _GameKpiCard(
              label: 'Campaign levels',
              value: '$totalLevels',
              icon: Icons.layers_rounded,
              color: _playerLime,
            ),
            _GameKpiCard(
              label: 'Available stars',
              value: '$totalStars',
              icon: Icons.star_rounded,
              color: _playerGold,
            ),
            _GameKpiCard(
              label: 'Waste specimens',
              value: '$totalSpecimens',
              icon: Icons.recycling_rounded,
              color: const Color(0xFFC2590A),
            ),
            _GameKpiCard(
              label: 'Quiz questions',
              value: '$totalQuestions',
              icon: Icons.quiz_rounded,
              color: _playerViolet,
            ),
          ],
        ),
        const _PlayerPanelTitle(
          'Official games',
          Icons.sports_esports_rounded,
          subtitle: 'Select a game station to inspect rules, content, and console status',
          color: _playerJade,
        ),
        _GameEqualGrid(
          desktopColumns: 3,
          tabletColumns: 2,
          desktopBreakpoint: 960,
          tabletBreakpoint: 600,
          gap: 16,
          children: [
            for (final game in games)
              _overviewGameCard(catalog, game, information[game] ?? const {}),
          ],
        ),
        _overviewComparisonPanel(catalog, information),
        _overviewActionsAndSyncPanel(catalog),
      ],
    );
  }

  Widget _overviewGameCard(
    _GameCatalog catalog,
    _ManagedGame game,
    _GameJson info,
  ) {
    final spec = _GameThemeSpec.of(game);
    final available = info['available'] == true;
    final levels = catalog.levels(game);
    final publishedCount = levels.where((level) => level.published).length;
    final title = info['title']?.toString() ?? game.nameOnMenu;
    final description = info['description']?.toString() ?? '';

    return _PlayerPanelSurface(
      tint: spec.accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(15),
                ),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: _ManagedGameArt(value: info['thumbnail']),
                ),
              ),
              Positioned(
                top: 10,
                left: 10,
                child: _ManagedGameBadge(
                  icon: available
                      ? Icons.check_circle_outline
                      : Icons.pause_circle_outline,
                  label: available ? 'Enabled' : 'Disabled',
                  color: available ? _adminEmerald : _adminGold,
                  fill: Colors.black.withValues(alpha: .65),
                ),
              ),
            ],
          ),
          _GameCardBody(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 10,
                children: [
                  Row(
                    spacing: 8,
                    children: [
                      _PlayerEmblem(spec.icon, spec.accent, size: 32),
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: _adminRail,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    description,
                    style: const TextStyle(color: _muted, height: 1.4),
                  ),
                  const _GameCardSpacer(),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _GameSourceBadge(
                        label: '$publishedCount bundled campaign levels',
                        color: spec.accent,
                        icon: Icons.layers_outlined,
                      ),
                      const _GameSourceBadge(
                        label: '4 stages · 60 stars',
                        color: _playerGold,
                        icon: Icons.star_outline_rounded,
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    spacing: 8,
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: spec.accent,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: () => _openAdminSection(
                            _AdminModule.games,
                            game.nameOnMenu,
                          ),
                          icon: const Icon(Icons.settings_rounded, size: 17),
                          label: const Text('Manage game'),
                        ),
                      ),
                      OutlinedButton(
                        onPressed: _savingGames.contains(game)
                            ? null
                            : () => _saveGame(game, {
                                'general': {'available': !available},
                              }),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: spec.accent,
                          side: BorderSide(
                            color: spec.accent.withValues(alpha: .35),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Text(available ? 'Disable' : 'Enable'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _overviewComparisonPanel(
    _GameCatalog catalog,
    Map<_ManagedGame, _GameJson> information,
  ) {
    return _PlayerPanelSurface(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            const _PlayerPanelTitle(
              'Configuration comparison',
              Icons.table_chart_outlined,
              subtitle: 'Side-by-side catalog structure and rules across all three official games',
              color: _playerTeal,
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: const WidgetStatePropertyAll(_expeditionMint),
                columns: const [
                  DataColumn(label: Text('Game')),
                  DataColumn(label: Text('Stages')),
                  DataColumn(label: Text('Levels')),
                  DataColumn(label: Text('Max stars')),
                  DataColumn(label: Text('Timer support')),
                  DataColumn(label: Text('Content model')),
                  DataColumn(label: Text('Source & sync')),
                ],
                rows: [
                  for (final game in _ManagedGame.values)
                    DataRow(
                      cells: [
                        DataCell(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            spacing: 8,
                            children: [
                              _PlayerEmblem(
                                _GameThemeSpec.of(game).icon,
                                _GameThemeSpec.of(game).accent,
                                size: 26,
                              ),
                              Text(
                                game.nameOnMenu,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: _adminRail,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const DataCell(Text('4')),
                        DataCell(Text('${catalog.levels(game).length}')),
                        DataCell(Text('${catalog.levels(game).length * 3}')),
                        DataCell(
                          Text(switch (game) {
                            _ManagedGame.catcher => 'Timed rounds (seconds)',
                            _ManagedGame.maze => 'Timed maze runs (seconds)',
                            _ManagedGame.quiz => 'Untimed / optional timer',
                          }),
                        ),
                        DataCell(
                          Text(switch (game) {
                            _ManagedGame.catcher =>
                              '4 waste streams · ${catalog.itemsFor(game).length} specimens',
                            _ManagedGame.maze =>
                              '5 material bays · ${catalog.itemsFor(game).length} specimens',
                            _ManagedGame.quiz =>
                              '6 formats · ${catalog.questions.length} questions',
                          }),
                        ),
                        DataCell(
                          Text(
                            _gameService == null
                                ? 'Bundled mobile · Session-local'
                                : 'Remote service connected',
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _overviewActionsAndSyncPanel(_GameCatalog catalog) {
    final shortcuts = [
      (
        'Manage Waste Catcher',
        Icons.delete_sweep_rounded,
        _GameThemeSpec.of(_ManagedGame.catcher).accent,
        () => _openAdminSection(_AdminModule.games, 'Waste Catcher'),
      ),
      (
        'Manage Maze Waste Sorting',
        Icons.route_rounded,
        _GameThemeSpec.of(_ManagedGame.maze).accent,
        () => _openAdminSection(_AdminModule.games, 'Maze Waste Sorting'),
      ),
      (
        'Manage Eco Quiz',
        Icons.school_rounded,
        _GameThemeSpec.of(_ManagedGame.quiz).accent,
        () => _openAdminSection(_AdminModule.games, 'Eco Quiz'),
      ),
      (
        'Manage Stages',
        Icons.flag_rounded,
        _playerTeal,
        () => _openAdminSection(_AdminModule.levels, 'Stages'),
      ),
      (
        'Manage Levels',
        Icons.layers_rounded,
        _playerJade,
        () => _openAdminSection(_AdminModule.levels, 'Levels'),
      ),
      (
        'Review Unlock Requirements',
        Icons.lock_open_rounded,
        _playerGold,
        () => _openAdminSection(_AdminModule.levels, 'Unlock Requirements'),
      ),
      (
        'Open Question Bank',
        Icons.quiz_rounded,
        _playerViolet,
        () => _openAdminSection(_AdminModule.quiz, 'Question Bank'),
      ),
      (
        'Review Quiz Assignments',
        Icons.assignment_turned_in_rounded,
        _playerLime,
        () => _openAdminSection(_AdminModule.quiz, 'Level Assignments'),
      ),
    ];

    return _PlayerPanels(
      [
        _PlayerAnalyticsPanel(
          title: const _PlayerPanelTitle(
            'Quick management actions',
            Icons.bolt_rounded,
            subtitle: 'Jump directly to any Game Management workspace',
            color: _playerJade,
          ),
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final (label, icon, color, onTap) in shortcuts)
                OutlinedButton.icon(
                  onPressed: onTap,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: color,
                    side: BorderSide(color: color.withValues(alpha: .35)),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                  icon: Icon(icon, size: 18),
                  label: Text(
                    label,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
            ],
          ),
        ),
        _PlayerAnalyticsPanel(
          title: const _PlayerPanelTitle(
            'Configuration & synchronization status',
            Icons.sync_alt_rounded,
            subtitle: 'Honest separation between bundled definitions, session edits, and Supabase',
            color: _playerTeal,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              _syncStatusRow(
                'Bundled mobile catalog',
                '60 levels, 12 stages, 40 specimens, and 126 Eco Quiz questions loaded from verified mobile definitions.',
                Icons.inventory_2_outlined,
                _playerJade,
              ),
              _syncStatusRow(
                'Session-local administrative edits',
                _gameService == null
                    ? 'Edits to game availability, level rules, and drafts remain in this browser session.'
                    : 'Connected to configured game HTTP endpoint for remote reads and patches.',
                Icons.laptop_mac_rounded,
                _playerGold,
              ),
              _syncStatusRow(
                'Supabase online integration',
                widget.supabase == null
                    ? 'Not connected in local demo mode. Online Eco Quiz pilot and Auth roster remain read-only.'
                    : 'Connected for read-only Auth roster, Eco Archive, and online Eco Quiz pilot submissions.',
                Icons.cloud_outlined,
                _playerTeal,
              ),
            ],
          ),
        ),
      ],
      flex: const [3, 2],
    );
  }

  Widget _syncStatusRow(
    String title,
    String detail,
    IconData icon,
    Color color,
  ) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .06),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: color.withValues(alpha: .2)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        Icon(icon, size: 18, color: color),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: _adminRail,
                  fontSize: 13.5,
                ),
              ),
              Text(
                detail,
                style: const TextStyle(
                  color: _muted,
                  fontSize: 12.5,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _managedGame(_GameCatalog catalog, _ManagedGame game) {
    final service = _gameService;
    return FutureBuilder<_GameJson?>(
      future: service == null
          ? null
          : _gameRemote.putIfAbsent(game, () => service.fetch(game)),
      builder: (context, result) {
        final remote = result.connectionState == ConnectionState.done
            ? result.data
            : null;
        final information = _general(catalog, game, remote);
        final levels = catalog.levels(game);
        final level = levels.firstWhere(
          (level) => level.id == _selectedGameLevels[game],
          orElse: () => levels.first,
        );
        final levelRecord = _gameObject(
          _gameObject(remote?['levels'])[level.id],
        );
        final rules = {
          ...level.settings,
          ..._gameObject(levelRecord['settings']),
          if (service == null) ...?_gameLevelEdits[(game, level.id)],
        };
        final canEdit =
            !_savingGames.contains(game) &&
            (service == null || remote?['canEdit'] == true);
        final publishedLevels = levels.where((level) {
          final record = _gameObject(_gameObject(remote?['levels'])[level.id]);
          return (record['published'] ??
                  _campaignPublication[(game, level.id)] ??
                  level.published) ==
              true;
        }).length;
        final available = information['available'] == true;
        final spec = _GameThemeSpec.of(game);

        return _ManagedGameLayout(
          accent: spec.accent,
          hero: _gameHero(
            game,
            information,
            publishedLevels: publishedLevels,
            totalLevels: levels.length,
            canEdit: canEdit,
            onEdit: () => _editGame(catalog, game, information),
            onToggle: () => _saveGame(game, {
              'general': {'available': !available},
            }),
          ),
          notices: [
            if (_savingGames.contains(game) ||
                result.connectionState == ConnectionState.waiting)
              const LinearProgressIndicator(
                semanticsLabel: 'Loading game information',
              ),
            if (service == null)
              _gameNotice(
                icon: Icons.info_outline_rounded,
                child: const Text(
                  'Bundled mobile defaults. Changes stay in this console session.',
                ),
              )
            else if (result.connectionState == ConnectionState.done &&
                remote == null)
              _gameNotice(
                icon: Icons.cloud_off_outlined,
                child: TextButton(
                  onPressed: () =>
                      _update(() => _reloadManagedGame(game, service)),
                  child: const Text('Game service unavailable · Retry'),
                ),
              ),
          ],
          kpis: _gameSummaryKpis(catalog, game, levels.length),
          information: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              _gameInformation(game, information),
              _gameDomainShowcase(catalog, game),
            ],
          ),
          levels: _gamePanel(
            'Level configuration',
            icon: Icons.tune_rounded,
            accent: spec.accent,
            subtitle: 'Inspect bundled mobile parameters and adjust session-local rules per campaign level',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 18,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final selector = DropdownButtonFormField<String>(
                      key: ValueKey(game.name),
                      initialValue: level.id,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Campaign level',
                        prefixIcon: Icon(Icons.layers_outlined, size: 19),
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        for (final (index, option) in levels.indexed)
                          DropdownMenuItem(
                            value: option.id,
                            child: Text(
                              '${index + 1}. ${option.title}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          _update(() => _selectedGameLevels[game] = value);
                        }
                      },
                    );
                    final edit = FilledButton.icon(
                      key: const ValueKey('edit-managed-level'),
                      style: FilledButton.styleFrom(
                        backgroundColor: spec.accent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: canEdit
                          ? () => _editGame(catalog, game, rules, level: level)
                          : null,
                      icon: const Icon(Icons.tune_rounded, size: 17),
                      label: const Text('Edit level configuration'),
                    );
                    return constraints.maxWidth >= 540
                        ? Row(
                            spacing: 12,
                            children: [
                              Expanded(child: selector),
                              edit,
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: 10,
                            children: [selector, edit],
                          );
                  },
                ),
                ..._levelSections(catalog, game, level, rules),
              ],
            ),
          ),
          statistics: switch (service?.database) {
            final client? => _GameStatisticsFeed(
              key: ValueKey(game),
              client: client,
              game: game,
              builder: (data, loading, error, refresh) => _gameStatistics(
                game,
                data,
                loading: loading,
                error: error,
                refresh: refresh,
              ),
            ),
            null => _gameStatistics(
              game,
              _gameObject(remote?['statistics']),
              loading: result.connectionState == ConnectionState.waiting,
            ),
          },
        );
      },
    );
  }

  Widget _gameHero(
    _ManagedGame game,
    _GameJson information, {
    required int publishedLevels,
    required int totalLevels,
    required bool canEdit,
    required VoidCallback onEdit,
    required VoidCallback onToggle,
  }) {
    final available = information['available'] == true;
    final title = information['title']?.toString() ?? game.nameOnMenu;
    final spec = _GameThemeSpec.of(game);

    return _GameCinematicHero(
      eyebrow: spec.eyebrow,
      title: title,
      description: information['description']?.toString() ?? '',
      gradientColors: spec.gradientColors,
      accent: spec.accent,
      backdropAsset: spec.backdropAsset,
      mascotAsset: spec.mascotAsset,
      bannerArt: information['banner'],
      bannerKey: const ValueKey('managed-game-banner'),
      badges: [
        _ManagedGameBadge(
          icon: available
              ? Icons.check_circle_outline
              : Icons.pause_circle_outline,
          label: available ? 'Enabled' : 'Disabled',
          color: available ? _adminEmerald : _adminGold,
        ),
        _ManagedGameBadge(
          icon: Icons.layers_outlined,
          label: '$publishedLevels published levels',
          color: _adminRailText,
        ),
      ],
      metrics: [
        ('Stages', '4'),
        ('Levels', '$totalLevels'),
        ('Max stars', '${totalLevels * 3}'),
      ],
      actions: [
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: spec.highlight,
            foregroundColor: const Color(0xFF13261F),
            disabledBackgroundColor: Colors.white12,
            disabledForegroundColor: _adminRailMuted,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: canEdit ? onEdit : null,
          icon: const Icon(Icons.edit_outlined, size: 17),
          label: const Text(
            'Edit game information',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: _adminRailText,
            disabledForegroundColor: _adminRailMuted,
            side: BorderSide(color: Colors.white.withValues(alpha: .35)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: canEdit ? onToggle : null,
          child: Tooltip(
            message: available
                ? 'Disable new sessions for this mode in the Android app.'
                : 'Allow new sessions for available levels in the Android app.',
            child: Text(available ? 'Disable Mode' : 'Enable Mode'),
          ),
        ),
      ],
    );
  }

  Widget _gameSummaryKpis(
    _GameCatalog catalog,
    _ManagedGame game,
    int levelCount,
  ) {
    final spec = _GameThemeSpec.of(game);
    final itemsCount = catalog.itemsFor(game).length;
    return _GameEqualGrid(
      desktopColumns: 5,
      tabletColumns: 3,
      desktopBreakpoint: 1120,
      tabletBreakpoint: 620,
      gap: 12,
      children: [
        _GameKpiCard(
          label: 'Total stages',
          value: '4',
          icon: Icons.flag_rounded,
          color: spec.accent,
        ),
        _GameKpiCard(
          label: 'Total levels',
          value: '$levelCount',
          icon: Icons.layers_rounded,
          color: _playerJade,
        ),
        _GameKpiCard(
          label: 'Available stars',
          value: '${levelCount * 3}',
          icon: Icons.star_rounded,
          color: _playerGold,
        ),
        if (game == _ManagedGame.catcher) ...[
          const _GameKpiCard(
            label: 'Waste categories',
            value: '4',
            icon: Icons.delete_outline_rounded,
            color: _playerTeal,
          ),
          _GameKpiCard(
            label: 'Eligible specimens',
            value: '$itemsCount',
            icon: Icons.recycling_rounded,
            color: _playerLime,
          ),
        ] else if (game == _ManagedGame.maze) ...[
          const _GameKpiCard(
            label: 'Material destinations',
            value: '5',
            icon: Icons.place_rounded,
            color: _playerTeal,
          ),
          _GameKpiCard(
            label: 'Eligible specimens',
            value: '$itemsCount',
            icon: Icons.eco_rounded,
            color: _playerLime,
          ),
        ] else ...[
          _GameKpiCard(
            label: 'Question formats',
            value: '${catalog.formats.length}',
            icon: Icons.category_rounded,
            color: _playerViolet,
          ),
          _GameKpiCard(
            label: 'Bundled questions',
            value: '${catalog.questions.length}',
            icon: Icons.quiz_rounded,
            color: _playerTeal,
          ),
        ],
      ],
    );
  }

  Widget _gameDomainShowcase(_GameCatalog catalog, _ManagedGame game) {
    if (game == _ManagedGame.catcher) {
      return _catcherClassificationShowcase(catalog);
    }
    if (game == _ManagedGame.maze) {
      return _mazeMaterialShowcase(catalog);
    }
    return _quizFormatsShowcase(catalog);
  }

  Widget _catcherClassificationShowcase(_GameCatalog catalog) {
    final waste = catalog.wasteLibrary;
    const bins = [
      (
        'biodegradable',
        'Biodegradable',
        'assets/expedition/games/bins/bin_green.png',
        Color(0xFF1B7A43),
        'Food scraps, yard trimmings, and natural organic materials suitable for composting.',
      ),
      (
        'recyclable',
        'Recyclable',
        'assets/expedition/games/bins/bin_blue.png',
        Color(0xFF1D6FB8),
        'Clean paper, cardboard, metal cans, glass containers, and rigid plastics.',
      ),
      (
        'residual',
        'Residual',
        'assets/expedition/games/bins/bin_amber.png',
        Color(0xFFB4690E),
        'Soiled packaging, wrappers, tissues, and non-recoverable everyday waste.',
      ),
      (
        'special',
        'Special Waste',
        'assets/expedition/games/bins/bin_red.png',
        Color(0xFFB33939),
        'Batteries, electronics, bulbs, and hazardous household items requiring special handling.',
      ),
    ];

    return _gamePanel(
      'Waste classification showcase',
      icon: Icons.delete_sweep_rounded,
      accent: _GameThemeSpec.of(_ManagedGame.catcher).accent,
      subtitle: 'Official four-bin Waste Catcher classification mapping from the mobile catalog',
      child: _GameEqualGrid(
        desktopColumns: 4,
        tabletColumns: 2,
        desktopBreakpoint: 1020,
        tabletBreakpoint: 580,
        gap: 12,
        children: [
          for (final (key, label, asset, color, description) in bins)
            Builder(
              builder: (context) {
                final matched =
                    waste?.items.values
                        .where(
                          (item) =>
                              item.active &&
                              item.catcher &&
                              item.text('category') == key,
                        )
                        .toList() ??
                    const [];
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: .05),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: color.withValues(alpha: .28)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 10,
                    children: [
                      Row(
                        spacing: 10,
                        children: [
                          Image.asset(
                            asset,
                            width: 48,
                            height: 48,
                            fit: BoxFit.contain,
                            excludeFromSemantics: true,
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  label,
                                  style: TextStyle(
                                    color: color,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                  ),
                                ),
                                Text(
                                  '${matched.length} eligible specimens',
                                  style: const TextStyle(
                                    color: _muted,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      Text(
                        description,
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 12.5,
                          height: 1.4,
                        ),
                      ),
                      if (matched.isNotEmpty)
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final item in matched.take(3))
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: _border),
                                ),
                                child: Text(
                                  item.name,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      const _GameCardSpacer(),
                      OutlinedButton.icon(
                        onPressed: () => _openAdminSection(_AdminModule.waste),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: color,
                          side: BorderSide(color: color.withValues(alpha: .35)),
                        ),
                        icon: const Icon(Icons.visibility_outlined, size: 16),
                        label: const Text('View items'),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _mazeMaterialShowcase(_GameCatalog catalog) {
    final waste = catalog.wasteLibrary;
    const materials = [
      (
        'paper',
        'Paper',
        Icons.description_rounded,
        Color(0xFF2563EB),
        'Clean and dry paper fibers recovered by accepted paper collection programs.',
      ),
      (
        'organic',
        'Organic',
        Icons.compost_rounded,
        Color(0xFF16A34A),
        'Food scraps and plant matter that break down in accepted organics streams.',
      ),
      (
        'plastic',
        'Plastic',
        Icons.local_drink_rounded,
        Color(0xFFD97706),
        'Rigid plastic bottles and containers accepted for material recovery.',
      ),
      (
        'glass',
        'Glass',
        Icons.wine_bar_rounded,
        Color(0xFF0891B2),
        'Glass jars and bottles routed to accepted glass recovery streams.',
      ),
      (
        'metal',
        'Metal',
        Icons.settings_input_component_rounded,
        Color(0xFF475569),
        'Aluminum and steel cans recovered through accepted metal streams.',
      ),
    ];

    return _gamePanel(
      'Material destination showcase',
      icon: Icons.place_rounded,
      accent: _GameThemeSpec.of(_ManagedGame.maze).accent,
      subtitle: 'Five Maze Waste Sorting material destinations using the shared mobile waste catalog',
      child: _GameEqualGrid(
        desktopColumns: 5,
        tabletColumns: 2,
        desktopBreakpoint: 1120,
        tabletBreakpoint: 560,
        gap: 12,
        children: [
          for (final (key, label, icon, color, description) in materials)
            Builder(
              builder: (context) {
                final matched =
                    waste?.items.values
                        .where(
                          (item) =>
                              item.active &&
                              item.maze &&
                              item.text('mazeBin') == key,
                        )
                        .toList() ??
                    const [];
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: .05),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: color.withValues(alpha: .28)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 9,
                    children: [
                      Row(
                        spacing: 10,
                        children: [
                          _PlayerEmblem(icon, color, size: 38),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  label,
                                  style: TextStyle(
                                    color: color,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                  ),
                                ),
                                Text(
                                  '${matched.length} specimens',
                                  style: const TextStyle(
                                    color: _muted,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      Text(
                        description,
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 12.5,
                          height: 1.4,
                        ),
                      ),
                      const _GameCardSpacer(),
                      if (matched.isNotEmpty)
                        Text(
                          matched.take(3).map((e) => e.name).join(' · '),
                          style: const TextStyle(
                            color: _muted,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _quizFormatsShowcase(_GameCatalog catalog) {
    const formats = [
      (
        'visual',
        'Waste Identification',
        Icons.image_search_rounded,
        Color(0xFF6541A2),
        'Identify the correct waste classification from a specimen illustration.',
      ),
      (
        'material',
        'Material Recognition',
        Icons.category_rounded,
        Color(0xFF0E7452),
        'Determine the primary material stream or recovery category.',
      ),
      (
        'truth',
        'True or False',
        Icons.rule_rounded,
        Color(0xFF2563EB),
        'Evaluate sorting claims and environmental handling statements.',
      ),
      (
        'scenario',
        'Field Scenario',
        Icons.explore_rounded,
        Color(0xFFC2590A),
        'Choose the best sorting or waste-prevention action in a realistic scenario.',
      ),
      (
        'matching',
        'Matching',
        Icons.compare_arrows_rounded,
        Color(0xFF0891B2),
        'Pair multiple waste specimens with their corresponding destinations.',
      ),
      (
        'sequence',
        'Sequence',
        Icons.format_list_numbered_rounded,
        Color(0xFFB45309),
        'Arrange waste preparation or handling steps in the proper order.',
      ),
    ];

    return _gamePanel(
      'Educational question formats',
      icon: Icons.auto_stories_rounded,
      accent: _GameThemeSpec.of(_ManagedGame.quiz).accent,
      subtitle:
          'All six Eco Quiz formats supported by the bundled question bank',
      child: _GameEqualGrid(
        desktopColumns: 3,
        tabletColumns: 2,
        desktopBreakpoint: 960,
        tabletBreakpoint: 560,
        gap: 12,
        children: [
          for (final (key, label, icon, color, description) in formats)
            Builder(
              builder: (context) {
                final count = catalog.questions
                    .where((q) => _quizText(q, 'kind') == key)
                    .length;
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: .05),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: color.withValues(alpha: .26)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 10,
                    children: [
                      Row(
                        spacing: 10,
                        children: [
                          _PlayerEmblem(icon, color, size: 38),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  label,
                                  style: TextStyle(
                                    color: color,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                  ),
                                ),
                                Text(
                                  '$count bundled questions',
                                  style: const TextStyle(
                                    color: _muted,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      Text(
                        description,
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 12.5,
                          height: 1.4,
                        ),
                      ),
                      const _GameCardSpacer(),
                      OutlinedButton.icon(
                        onPressed: () {
                          _quizSearch.clear();
                          _quizTopic = _quizStatus = null;
                          _quizFormat = key;
                          _quizPage = 0;
                          _openAdminSection(_AdminModule.quiz, 'Question Bank');
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: color,
                          side: BorderSide(color: color.withValues(alpha: .35)),
                        ),
                        icon: const Icon(Icons.filter_list_rounded, size: 16),
                        label: const Text('View questions'),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _gameNotice({required IconData icon, required Widget child}) =>
      DecoratedBox(
        decoration: BoxDecoration(
          color: _expeditionMint,
          border: Border.all(color: _border),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            spacing: 8,
            children: [
              Icon(icon, color: _adminRailSelected, size: 19),
              Expanded(
                child: DefaultTextStyle.merge(
                  style: const TextStyle(color: _adminRail, height: 1.4),
                  child: child,
                ),
              ),
            ],
          ),
        ),
      );

  Widget _gameInformation(_ManagedGame game, _GameJson information) {
    final spec = _GameThemeSpec.of(game);
    final available = information['available'] == true;
    final thumbnail = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        const Text(
          'Thumbnail artwork',
          style: TextStyle(color: _adminRail, fontWeight: FontWeight.w800),
        ),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: _ManagedGameArt(value: information['thumbnail']),
          ),
        ),
      ],
    );
    final objectives = _gameList(information['learningObjectives']);
    final instructions = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        _gameDatum('Instructions', information['instructions']),
        if (objectives.isNotEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 7,
            children: [
              const Text(
                'Learning objectives',
                style: TextStyle(
                  color: _adminRail,
                  fontWeight: FontWeight.w800,
                ),
              ),
              for (final objective in objectives)
                Row(
                  spacing: 8,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      size: 17,
                      color: spec.accent,
                    ),
                    Expanded(
                      child: Text(
                        objective.toString(),
                        style: const TextStyle(height: 1.4),
                      ),
                    ),
                  ],
                ),
            ],
          ),
      ],
    );
    final maintenance = information['maintenanceMessage'];

    return _gamePanel(
      'General game information',
      icon: Icons.info_outline_rounded,
      accent: spec.accent,
      subtitle: 'Identity, display ordering, instructions, and console status',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          _gameFactGrid([
            ('Game ID', game.name),
            ('Display order', information['displayOrder']),
            ('Console status', available ? 'Active' : 'Paused'),
            (
              'Maintenance message',
              maintenance == null || maintenance == ''
                  ? 'No message set'
                  : maintenance,
            ),
          ]),
          const Divider(height: 1, color: _border),
          LayoutBuilder(
            builder: (context, constraints) {
              final art = SizedBox(width: 280, child: thumbnail);
              return constraints.maxWidth >= 680
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 24,
                      children: [
                        Expanded(child: instructions),
                        art,
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 16,
                      children: [instructions, art],
                    );
            },
          ),
        ],
      ),
    );
  }

  List<Widget> _levelSections(
    _GameCatalog catalog,
    _ManagedGame game,
    _GameLevelRecord level,
    _GameJson rules,
  ) {
    final combo = _gameObject(rules['comboMultipliers']);
    final itemIds = _gameList(rules['itemIds']).whereType<String>().toList();
    final duration = rules['seconds'];
    final spec = _GameThemeSpec.of(game);
    final wasteItems = [
      for (final id in itemIds) ?catalog.wasteLibrary?.items[id],
    ];

    return [
      _gameSection('Round rules', [
        ('Difficulty', rules['difficulty']),
        ('Round duration', duration == null ? 'Untimed' : '${duration}s'),
        if (game == _ManagedGame.catcher) ...[
          ('Starting lives', rules['lives']),
          ('Falling speed', '${rules['fallingSpeed']} board heights/s'),
          ('Spawn interval', '${rules['spawnIntervalMs']} ms'),
        ],
        if (game == _ManagedGame.maze)
          ('Required matches', rules['requiredMatches']),
        if (game == _ManagedGame.quiz) ...[
          ('Questions per round', _gameList(rules['slots']).length),
          (
            'Show answer explanations',
            rules['showExplanations'] == true ? 'On' : 'Off',
          ),
          (
            'Allow post-round review',
            rules['allowReview'] == true ? 'On' : 'Off',
          ),
        ],
      ]),
      _gameSection('Scoring and completion', [
        ('Correct classification points', '+${rules['correctPoints']}'),
        (
          game == _ManagedGame.maze
              ? 'Incorrect destination penalty'
              : 'Incorrect answer penalty',
          '−${rules['incorrectPenalty']}',
        ),
        if (game == _ManagedGame.catcher) ...[
          ('Missed item penalty', '−${rules['missedPenalty']}'),
          ('Score floor', rules['scoreFloor']),
          ('Minimum processed items', rules['minimumProcessed']),
          (
            'Combo multipliers',
            combo.isEmpty
                ? 'Off'
                : combo.entries
                      .map((entry) => '${entry.key} correct ×${entry.value}')
                      .join(' · '),
          ),
        ],
        if (game == _ManagedGame.quiz)
          ('Minimum correct answers', rules['minimumCorrect']),
        ('Target score', rules['targetScore']),
        ('Minimum accuracy', '${rules['minimumAccuracy']}%'),
      ]),
      if (game == _ManagedGame.quiz) ...[
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            const Text('Questions', style: _gameSectionHeading),
            _gameDatum(
              'Supported question formats',
              catalog.formats.values.join(', '),
            ),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F8F6),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 10,
                children: [
                  const Text(
                    'Question order (round slot sequence)',
                    style: TextStyle(
                      color: _muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final (index, slot) in _gameList(
                        rules['slots'],
                      ).indexed)
                        Builder(
                          builder: (context) {
                            final slotMap = _gameObject(slot);
                            final kind = slotMap['kind']?.toString() ?? '';
                            final label = catalog.formats[kind] ?? 'Unknown';
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: spec.accent.withValues(alpha: .3),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                spacing: 7,
                                children: [
                                  CircleAvatar(
                                    radius: 11,
                                    backgroundColor: spec.accent,
                                    child: Text(
                                      '${index + 1}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  Flexible(
                                    child: Text(
                                      label.toString(),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: _adminRail,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ],
              ),
            ),
            _quizEligibleLevelPreview(catalog, level, rules),
          ],
        ),
      ] else ...[
        _gameSection('Game content', [
          if (game == _ManagedGame.maze) ...[
            (
              'Tested maze template',
              catalog
                  .levels(game)
                  .where((item) => item.id == rules['templateId'])
                  .firstOrNull
                  ?.title,
            ),
            ('Theme assets', catalog.themes[rules['theme']]),
            (
              'Material destinations',
              _gameList(rules['materials'])
                  .map(
                    (material) =>
                        _gameObject(catalog.data['materials'])[material] ??
                        material,
                  )
                  .join(', '),
            ),
          ],
          ('Assigned waste items', '${itemIds.length} selected'),
        ]),
        if (game == _ManagedGame.maze) ...[
          const Text('Maze layout preview', style: _gameSectionHeading),
          _AdminMazePreviewWidget(
            templateId: rules['templateId']?.toString() ?? level.id,
            themeKey: rules['theme']?.toString() ?? 'maze-garden',
            materials: _gameList(rules['materials'])
                .whereType<String>()
                .toList(),
          ),
        ],
        if (game == _ManagedGame.catcher) ...[
          const Text(
            'Interactive gameplay preview',
            style: _gameSectionHeading,
          ),
          _CatcherSandboxPreview(
            items: wasteItems,
            correctPoints: (rules['correctPoints'] as num?)?.toInt() ?? 100,
            incorrectPenalty:
                (rules['incorrectPenalty'] as num?)?.toInt() ?? 25,
          ),
        ],
        _AssignedSpecimenPool(
          items: wasteItems,
          accent: spec.accent,
          isMaze: game == _ManagedGame.maze,
        ),
      ],
    ];
  }

  Widget _quizEligibleLevelPreview(
    _GameCatalog catalog,
    _GameLevelRecord level,
    _GameJson rules,
  ) {
    final slots = _quizOptions(rules['slots']);
    final eligible = catalog.questions
        .where(
          (question) =>
              _quizAssigned(question, level.id) &&
              slots.any(
                (slot) => _slotMatchesQuestion(slot, question, level.stage),
              ),
        )
        .toList();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _GameThemeSpec.of(_ManagedGame.quiz).surfaceTint,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _GameThemeSpec.of(_ManagedGame.quiz).accent
              .withValues(alpha: .25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 6,
            children: [
              const Text(
                'Eligible question pool for selected level',
                style: _gameSectionHeading,
              ),
              Text(
                '${eligible.length} eligible · ${slots.length} selected per round',
                style: const TextStyle(
                  color: _muted,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
          if (eligible.isEmpty)
            const Text(
              'No eligible published questions match this level configuration.',
              style: TextStyle(color: _muted),
            )
          else
            for (final question in eligible.take(5))
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _border),
                ),
                child: Row(
                  spacing: 10,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 3,
                        children: [
                          Text(
                            _quizText(question, 'prompt'),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: _adminRail,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            '${_quizFormats[question['kind']] ?? question['kind']} · ${_quizTopics[question['topic']] ?? question['topic']}',
                            style: const TextStyle(color: _muted, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    _GameSourceBadge(
                      label: _quizText(question, 'id'),
                      color: _playerViolet,
                      icon: Icons.tag_rounded,
                    ),
                  ],
                ),
              ),
          if (eligible.length > 5)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () =>
                    _openAdminSection(_AdminModule.quiz, 'Level Assignments'),
                icon: const Icon(Icons.open_in_new_rounded, size: 16),
                label: Text(
                  'Inspect all ${eligible.length} eligible questions in Level Assignments',
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _gameSection(String title, List<(String, Object?)> facts) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      Text(title, style: _gameSectionHeading),
      _gameFactGrid(facts),
    ],
  );

  Widget _gameStatistics(
    _ManagedGame game,
    _GameJson statistics, {
    bool loading = false,
    String? error,
    VoidCallback? refresh,
  }) {
    final spec = _GameThemeSpec.of(game);
    const metrics = {
      'totalAttempts': 'Total attempts',
      'completedSessions': 'Completed sessions',
      'failedSessions': 'Failed sessions',
      'averageScore': 'Average score',
      'averageAccuracy': 'Average accuracy',
      'averageDurationSeconds': 'Average duration',
    };
    final summaries = [
      _gameStatList(statistics, 'popularLevels', 'Popular levels'),
      _gameStatList(statistics, 'commonMistakes', 'Common mistakes'),
      _gameStatList(statistics, 'recentActivity', 'Recent activity'),
    ];

    return _gamePanel(
      'Game statistics',
      icon: Icons.bar_chart_rounded,
      accent: spec.accent,
      subtitle: refresh == null
          ? 'Synchronized campaign sessions'
          : 'Synced campaign sessions · Last 30 days',
      action: refresh == null
          ? null
          : IconButton(
              tooltip: 'Refresh game statistics',
              onPressed: loading ? null : refresh,
              icon: const Icon(Icons.refresh_rounded),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          if (loading && statistics.isEmpty)
            const LinearProgressIndicator(
              semanticsLabel: 'Loading game statistics',
            )
          else if (error != null ||
              statistics.isEmpty ||
              statistics['totalAttempts'] == 0)
            _gameNotice(
              icon: Icons.bar_chart_rounded,
              child: Text(
                error ??
                    (statistics.isEmpty
                        ? 'Session statistics are unavailable.'
                        : 'No synced sessions in this period.'),
              ),
            ),
          if (statistics.isNotEmpty) ...[
            _gameFactGrid([
              for (final metric in metrics.entries)
                (
                  metric.value,
                  switch (statistics[metric.key]) {
                    final num value when metric.key == 'averageAccuracy' =>
                      '$value%',
                    final num value
                        when metric.key == 'averageDurationSeconds' =>
                      '$value s',
                    final num value => value,
                    _ => null,
                  },
                ),
            ], emphasize: true),
            const Divider(height: 1, color: _border),
            _GameEqualGrid(
              desktopColumns: 3,
              tabletColumns: 1,
              desktopBreakpoint: 720,
              tabletBreakpoint: 720,
              gap: 12,
              children: summaries,
            ),
          ],
        ],
      ),
    );
  }

  Widget _gameStatList(_GameJson statistics, String key, String heading) {
    final data = statistics[key];
    return Container(
      constraints: const BoxConstraints(minHeight: 84),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FBFA),
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Text(heading, style: _gameSectionHeading),
          if (data is! List<Object?>)
            const Text('Records unavailable.', style: TextStyle(color: _muted))
          else if (data.isEmpty)
            const Text('No records yet.', style: TextStyle(color: _muted))
          else
            for (final entry in data.map(_gameObject))
              Text(
                [
                  entry['title'] ?? entry['label'],
                  entry['count'],
                  entry['detail'],
                  if (entry['occurredAt'] case final String time)
                    _contentTime(time),
                ].whereType<Object>().join(' · '),
              ),
        ],
      ),
    );
  }

  static const _gameSectionHeading = TextStyle(
    color: _adminRail,
    fontWeight: FontWeight.w800,
    fontSize: 15,
  );

  Widget _gameFactGrid(
    List<(String, Object?)> facts, {
    bool emphasize = false,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = switch (constraints.maxWidth) {
          >= 820 => 4,
          >= 540 => 3,
          >= 300 => 2,
          _ => 1,
        };
        const gap = 10.0;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final (label, value) in facts)
              SizedBox(
                width: width,
                child: _gameDatum(label, value, emphasize: emphasize),
              ),
          ],
        );
      },
    );
  }

  Widget _gameDatum(String label, Object? value, {bool emphasize = false}) =>
      Container(
        constraints: const BoxConstraints(minHeight: 66),
        decoration: BoxDecoration(
          color: emphasize ? _expeditionMint : const Color(0xFFF5F8F6),
          border: Border.all(color: _border),
          borderRadius: BorderRadius.circular(11),
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 5,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: _muted,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              value == null || value == '' ? '—' : value.toString(),
              style: TextStyle(
                color: _adminRail,
                fontSize: emphasize ? 22 : 14,
                fontWeight: emphasize ? FontWeight.w800 : FontWeight.w600,
                height: 1.35,
              ),
            ),
          ],
        ),
      );

  Widget _gamePanel(
    String title, {
    required IconData icon,
    required Color accent,
    required Widget child,
    String? subtitle,
    Widget? action,
  }) => _PlayerPanelSurface(
    tint: accent,
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          Row(
            spacing: 12,
            children: [
              _PlayerEmblem(icon, accent, size: 38),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: const TextStyle(
                          color: _adminRail,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (subtitle != null && subtitle.isNotEmpty)
                      Text(
                        subtitle,
                        style: const TextStyle(color: _muted, fontSize: 12.5),
                      ),
                  ],
                ),
              ),
              ?action,
            ],
          ),
          child,
        ],
      ),
    ),
  );

  Future<void> _editGame(
    _GameCatalog catalog,
    _ManagedGame game,
    _GameJson values, {
    _GameLevelRecord? level,
  }) async {
    final updated = await showDialog<_GameJson>(
      context: context,
      builder: (context) => _GameConfigurationDialog(
        game: game,
        catalog: catalog,
        values: values,
        level: level,
      ),
    );
    if (!mounted || updated == null) return;
    await _saveGame(
      game,
      level == null
          ? {'general': updated}
          : {
              'levels': {
                level.id: {'settings': updated},
              },
            },
    );
  }

  Future<void> _saveGame(_ManagedGame game, _GameJson patch) async {
    if (_savingGames.contains(game)) return;
    final service = _gameService;
    if (service != null) {
      _update(() => _savingGames.add(game));
      final success = await service.save(game, patch);
      if (!mounted) return;
      _update(() {
        _savingGames.remove(game);
        if (success) {
          _reloadManagedGame(game, service);
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'Game settings saved.'
                : 'The game service did not accept these changes.',
          ),
        ),
      );
      return;
    }
    _update(() {
      if (patch['general'] case final _GameJson general) {
        _gameGeneralEdits[game] = {...?_gameGeneralEdits[game], ...general};
      }
      for (final entry in _gameObject(patch['levels']).entries) {
        _gameLevelEdits[(game, entry.key)] = _gameObject(
          _gameObject(entry.value)['settings'],
        );
      }
    });
  }

  void _reloadManagedGame(_ManagedGame game, _GameService service) {
    _gameRemote[game] = service.fetch(game);
    _gameOverviewRequest = null;
    _campaignRequest = null;
  }
}

class _GameStatisticsFeed extends StatefulWidget {
  const _GameStatisticsFeed({
    super.key,
    required this.client,
    required this.game,
    required this.builder,
  });

  final SupabaseClient client;
  final _ManagedGame game;
  final Widget Function(_GameJson, bool, String?, VoidCallback) builder;

  @override
  State<_GameStatisticsFeed> createState() => _GameStatisticsFeedState();
}

class _GameStatisticsFeedState extends State<_GameStatisticsFeed> {
  _GameJson _statistics = const {};
  bool _loading = false;
  String? _error;
  late final Timer _poll;

  @override
  void initState() {
    super.initState();
    unawaited(_refresh());
    _poll = Timer.periodic(const Duration(seconds: 30), (_) {
      final lifecycle = WidgetsBinding.instance.lifecycleState;
      if (lifecycle == null || lifecycle == AppLifecycleState.resumed) {
        unawaited(_refresh());
      }
    });
  }

  Future<void> _refresh() async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      final Object? result = await widget.client
          .rpc('ecosort_game_statistics', params: {'mode_id': widget.game.name})
          .timeout(const Duration(seconds: 12));
      if (result is! _GameJson || result['totalAttempts'] is! num) {
        throw const FormatException('Invalid game statistics response');
      }
      if (!mounted) return;
      setState(() {
        _statistics = result;
        _error = null;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(
        () => _error = error is PostgrestException && error.code == 'PGRST202'
            ? 'Game statistics need the latest backend update.'
            : 'Could not refresh game statistics. Try again.',
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _poll.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(_statistics, _loading, _error, _refresh);
}

class _AssignedSpecimenPool extends StatefulWidget {
  const _AssignedSpecimenPool({
    required this.items,
    required this.accent,
    required this.isMaze,
  });

  final List<_WasteItem> items;
  final Color accent;
  final bool isMaze;

  @override
  State<_AssignedSpecimenPool> createState() => _AssignedSpecimenPoolState();
}

class _AssignedSpecimenPoolState extends State<_AssignedSpecimenPool> {
  String _search = '';
  String _filter = 'All';

  @override
  Widget build(BuildContext context) {
    final filterOptions = widget.isMaze
        ? ['All', ..._wasteMaterials.values.where((v) => v != 'Other')]
        : ['All', ..._wasteCategories.values];
    final filtered = widget.items.where((item) {
      final matchesFilter =
          _filter == 'All' ||
          (widget.isMaze ? item.material == _filter : item.category == _filter);
      final q = _search.trim().toLowerCase();
      final matchesQuery =
          q.isEmpty ||
          item.name.toLowerCase().contains(q) ||
          item.id.toLowerCase().contains(q);
      return matchesFilter && matchesQuery;
    }).toList();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FBF9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [
              Text(
                'Assigned specimen pool (${widget.items.length})',
                style: const TextStyle(
                  color: _adminRail,
                  fontWeight: FontWeight.w800,
                  fontSize: 14.5,
                ),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  SizedBox(
                    width: 210,
                    child: TextField(
                      onChanged: (v) => setState(() => _search = v),
                      decoration: const InputDecoration(
                        hintText: 'Filter specimens...',
                        prefixIcon: Icon(Icons.search, size: 18),
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 170,
                    child: DropdownButtonFormField<String>(
                      initialValue: _filter,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: [
                        for (final option in filterOptions)
                          DropdownMenuItem(value: option, child: Text(option)),
                      ],
                      onChanged: (value) {
                        if (value != null) setState(() => _filter = value);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (filtered.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'No assigned specimens match this filter.',
                style: TextStyle(color: _muted),
              ),
            )
          else
            _GameEqualGrid(
              desktopColumns: 4,
              tabletColumns: 2,
              desktopBreakpoint: 960,
              tabletBreakpoint: 480,
              gap: 10,
              children: [
                for (final item in filtered)
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(color: _border),
                    ),
                    child: Row(
                      spacing: 10,
                      children: [
                        _WasteThumbnail(path: item.text('image'), size: 42),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            spacing: 2,
                            children: [
                              Text(
                                item.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: _adminRail,
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                widget.isMaze
                                    ? '${item.material} · ${item.category}'
                                    : '${item.category} · ${item.material}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _muted,
                                  fontSize: 11.5,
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
        ],
      ),
    );
  }
}

class _ManagedGameLayout extends StatefulWidget {
  const _ManagedGameLayout({
    required this.accent,
    required this.hero,
    required this.notices,
    required this.kpis,
    required this.information,
    required this.levels,
    required this.statistics,
  });

  final Color accent;
  final Widget hero;
  final List<Widget> notices;
  final Widget kpis;
  final Widget information;
  final Widget levels;
  final Widget statistics;

  @override
  State<_ManagedGameLayout> createState() => _ManagedGameLayoutState();
}

class _ManagedGameLayoutState extends State<_ManagedGameLayout> {
  final _information = GlobalKey();
  final _levels = GlobalKey();
  final _statistics = GlobalKey();

  void _showSection(GlobalKey key) {
    final target = key.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        widget.hero,
        ...widget.notices,
        widget.kpis,
        _PlayerPanelSurface(
          tint: widget.accent,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final (key, label, icon, target) in [
                  (
                    'game-jump-information',
                    'General info',
                    Icons.info_outline_rounded,
                    _information,
                  ),
                  (
                    'game-jump-levels',
                    'Level rules',
                    Icons.tune_rounded,
                    _levels,
                  ),
                  (
                    'game-jump-statistics',
                    'Statistics',
                    Icons.bar_chart_rounded,
                    _statistics,
                  ),
                ])
                  OutlinedButton.icon(
                    key: ValueKey(key),
                    onPressed: () => _showSection(target),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: widget.accent,
                      side: BorderSide(
                        color: widget.accent.withValues(alpha: .28),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: Icon(icon, size: 17),
                    label: Text(
                      label,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
              ],
            ),
          ),
        ),
        KeyedSubtree(key: _information, child: widget.information),
        KeyedSubtree(key: _levels, child: widget.levels),
        KeyedSubtree(key: _statistics, child: widget.statistics),
      ],
    );
  }
}

class _ManagedGameBadge extends StatelessWidget {
  const _ManagedGameBadge({
    required this.icon,
    required this.label,
    required this.color,
    this.fill,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color? fill;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: fill ?? color.withValues(alpha: .12),
        border: Border.all(color: color.withValues(alpha: .35)),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 5,
          children: [
            Icon(icon, size: 15, color: color),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ManagedGameArt extends StatelessWidget {
  const _ManagedGameArt({required this.value, this.bundledFallback});
  final Object? value;
  final String? bundledFallback;

  @override
  Widget build(BuildContext context) {
    final path = value;
    const placeholder = ColoredBox(
      color: _adminRail,
      child: Center(
        child: Icon(
          Icons.sports_esports_outlined,
          color: _adminEmerald,
          size: 32,
        ),
      ),
    );
    final fallback = bundledFallback == null
        ? placeholder
        : Image.asset(
            bundledFallback!,
            fit: BoxFit.cover,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) => placeholder,
          );
    if (path is! String || !_gameArtworkAllowed(path)) return fallback;

    if (path.startsWith('assets/')) {
      return Image.asset(
        path,
        fit: BoxFit.cover,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => fallback,
      );
    }
    return Image.network(
      path,
      fit: BoxFit.cover,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}

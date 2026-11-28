part of '../../main.dart';

extension _GameModeManagementPage on _AdminDashboardState {
  _GameService? get _gameService {
    final endpoint = widget.gamesApiUrl.trim();
    return endpoint.isEmpty ? null : _GameService(endpoint, widget.gamesClient);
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
        final first = order(a);
        final second = order(b);
        return first.compareTo(second);
      });
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 16,
      children: [
        const Text(
          'Official games',
          style: TextStyle(
            color: _adminRail,
            fontSize: 27,
            fontWeight: FontWeight.w800,
          ),
        ),
        if (_gameService == null)
          const Text(
            'Demo settings stay in this console session.',
            style: TextStyle(color: _muted),
          ),
        if (remote.values.any((game) => game == null))
          const Text(
            'Some records are unavailable. Bundled game information is shown where needed.',
            style: TextStyle(color: _muted),
          ),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 800
                ? 3
                : constraints.maxWidth >= 480
                ? 2
                : 1;
            const gap = 14.0;
            final width =
                (constraints.maxWidth - gap * (columns - 1)) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final game in games)
                  SizedBox(
                    width: width,
                    child: _PlayerSurface(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _ManagedGameArt(
                            value: information[game]?['thumbnail'],
                            height: 142,
                          ),
                          Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 8,
                              children: [
                                Text(
                                  information[game]?['title']?.toString() ??
                                      game.nameOnMenu,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: _adminRail,
                                  ),
                                ),
                                Text(
                                  information[game]?['description']
                                          ?.toString() ??
                                      '',
                                  style: const TextStyle(color: _muted),
                                ),
                                Text(
                                  '${catalog.levels(game).where((level) => level.published).length} bundled campaign levels',
                                ),
                                FilledButton.tonal(
                                  onPressed: () => _openAdminSection(
                                    _AdminModule.games,
                                    game.nameOnMenu,
                                  ),
                                  child: const Text('Manage game'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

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

        return _ManagedGameLayout(
          hero: _gameHero(
            game,
            information,
            publishedLevels: publishedLevels,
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
          information: _gameInformation(game, information),
          levels: _gamePanel(
            'Level configuration',
            icon: Icons.tune_rounded,
            accent: game.color,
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
                        backgroundColor: _adminRailSelected,
                        foregroundColor: Colors.white,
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
                ..._levelSections(catalog, game, rules),
              ],
            ),
          ),
          statistics: _gameStatistics(game, _gameObject(remote?['statistics'])),
        );
      },
    );
  }

  Widget _gameHero(
    _ManagedGame game,
    _GameJson information, {
    required int publishedLevels,
    required bool canEdit,
    required VoidCallback onEdit,
    required VoidCallback onToggle,
  }) {
    final available = information['available'] == true;
    final title = information['title']?.toString() ?? game.nameOnMenu;
    final art = ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: AspectRatio(
        key: const ValueKey('managed-game-banner'),
        aspectRatio: 2,
        child: _ManagedGameArt(value: information['banner']),
      ),
    );
    final intro = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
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
        ),
        Semantics(
          header: true,
          child: Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
          ),
        ),
        Text(
          information['description']?.toString() ?? '',
          style: const TextStyle(color: _adminRailText, height: 1.5),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: _adminEmerald,
                foregroundColor: _adminRail,
                disabledBackgroundColor: Colors.white12,
                disabledForegroundColor: _adminRailMuted,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: canEdit ? onEdit : null,
              icon: const Icon(Icons.edit_outlined, size: 17),
              label: const Text('Edit game information'),
            ),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: _adminRailText,
                disabledForegroundColor: _adminRailMuted,
                side: const BorderSide(color: Color(0xFF63958D)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: canEdit ? onToggle : null,
              child: Text(available ? 'Disable Mode' : 'Enable Mode'),
            ),
          ],
        ),
      ],
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          colors: [_adminRail, _adminRailSelected],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: LayoutBuilder(
          builder: (context, constraints) => constraints.maxWidth >= 680
              ? Row(
                  spacing: 24,
                  children: [
                    Expanded(flex: 5, child: intro),
                    Expanded(flex: 5, child: art),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 16,
                  children: [art, intro],
                ),
        ),
      ),
    );
  }

  Widget _gameNotice({required IconData icon, required Widget child}) =>
      DecoratedBox(
        decoration: BoxDecoration(
          color: _expeditionMint,
          border: Border.all(color: _border),
          borderRadius: BorderRadius.circular(10),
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
    final thumbnail = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        const Text(
          'Thumbnail artwork',
          style: TextStyle(color: _adminRail, fontWeight: FontWeight.w800),
        ),
        ClipRRect(
          borderRadius: BorderRadius.circular(9),
          child: AspectRatio(
            aspectRatio: 2,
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
                    const Icon(
                      Icons.check_circle_outline,
                      size: 17,
                      color: _adminRailSelected,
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
      accent: game.color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          _gameFactGrid([
            ('Game ID', game.name),
            ('Display order', information['displayOrder']),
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
              final art = SizedBox(width: 258, child: thumbnail);
              return constraints.maxWidth >= 680
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 22,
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
    _GameJson rules,
  ) {
    final combo = _gameObject(rules['comboMultipliers']);
    final items = _gameList(rules['itemIds']);
    final duration = rules['seconds'];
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
      if (game == _ManagedGame.quiz)
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            const Text('Questions', style: _gameSectionHeading),
            _gameDatum(
              'Supported question formats',
              catalog.formats.values.join(', '),
            ),
            _gameDatum(
              'Question order',
              _gameList(rules['slots'])
                  .map(
                    (slot) =>
                        catalog.formats[_gameObject(slot)['kind']] ?? 'Unknown',
                  )
                  .join(' → '),
            ),
          ],
        )
      else
        _gameSection('Game content', [
          if (game == _ManagedGame.maze) ...[
            (
              'Tested maze template',
              catalog
                  .levels(game)
                  .where((level) => level.id == rules['templateId'])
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
          ('Assigned waste items', '${items.length} selected'),
        ]),
    ];
  }

  Widget _gameSection(String title, List<(String, Object?)> facts) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      Text(title, style: _gameSectionHeading),
      _gameFactGrid(facts),
    ],
  );

  Widget _gameStatistics(_ManagedGame game, _GameJson statistics) {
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
      accent: game.color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          if (statistics.isEmpty)
            _gameNotice(
              icon: Icons.bar_chart_rounded,
              child: const Text('Session statistics are unavailable.'),
            ),
          _gameFactGrid([
            for (final metric in metrics.entries)
              (
                metric.value,
                switch (statistics[metric.key]) {
                  final num value when metric.key == 'averageAccuracy' =>
                    '$value%',
                  final num value when metric.key == 'averageDurationSeconds' =>
                    '$value s',
                  final num value => value,
                  _ => null,
                },
              ),
          ], emphasize: true),
          const Divider(height: 1, color: _border),
          LayoutBuilder(
            builder: (context, constraints) => constraints.maxWidth >= 680
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 12,
                    children: [
                      for (final summary in summaries) Expanded(child: summary),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 12,
                    children: summaries,
                  ),
          ),
        ],
      ),
    );
  }

  Widget _gameStatList(_GameJson statistics, String key, String heading) {
    final data = statistics[key];
    return Container(
      constraints: const BoxConstraints(minHeight: 75),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(9),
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
                  entry['occurredAt'],
                ].whereType<Object>().join(' · '),
              ),
        ],
      ),
    );
  }

  static const _gameSectionHeading = TextStyle(
    color: _adminRail,
    fontWeight: FontWeight.w800,
  );

  Widget _gameFactGrid(
    List<(String, Object?)> facts, {
    bool emphasize = false,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = switch (constraints.maxWidth) {
          >= 690 => 3,
          >= 300 => 2,
          _ => 1,
        };
        const gap = 9.0;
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
        constraints: const BoxConstraints(minHeight: 63),
        decoration: BoxDecoration(
          color: emphasize ? _expeditionMint : const Color(0xFFF5F8F6),
          borderRadius: BorderRadius.circular(9),
        ),
        padding: const EdgeInsets.all(11),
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
                fontSize: emphasize ? 21 : 14,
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
  }) => _PlayerSurface(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          Row(
            spacing: 10,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, color: accent, size: 19),
              ),
              Expanded(
                child: Semantics(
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
              ),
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
  }
}

class _ManagedGameLayout extends StatefulWidget {
  const _ManagedGameLayout({
    required this.hero,
    required this.notices,
    required this.information,
    required this.levels,
    required this.statistics,
  });

  final Widget hero;
  final List<Widget> notices;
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
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1240),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            widget.hero,
            ...widget.notices,
            _PlayerSurface(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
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
                      TextButton.icon(
                        key: ValueKey(key),
                        onPressed: () => _showSection(target),
                        style: TextButton.styleFrom(
                          foregroundColor: _adminRailSelected,
                        ),
                        icon: Icon(icon, size: 17),
                        label: Text(label),
                      ),
                  ],
                ),
              ),
            ),
            KeyedSubtree(key: _information, child: widget.information),
            KeyedSubtree(key: _levels, child: widget.levels),
            KeyedSubtree(key: _statistics, child: widget.statistics),
          ],
        ),
      ),
    );
  }
}

class _ManagedGameBadge extends StatelessWidget {
  const _ManagedGameBadge({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        border: Border.all(color: color.withValues(alpha: .3)),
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
  const _ManagedGameArt({required this.value, this.height});
  final Object? value;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final path = value;
    final fallback = ColoredBox(
      color: _adminRail,
      child: SizedBox(
        height: height,
        child: const Center(
          child: Icon(
            Icons.sports_esports_outlined,
            color: _adminEmerald,
            size: 32,
          ),
        ),
      ),
    );
    if (path is! String || !_gameArtworkAllowed(path)) return fallback;

    if (path.startsWith('assets/')) {
      return Image.asset(
        path,
        height: height,
        fit: BoxFit.cover,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => fallback,
      );
    }
    return Image.network(
      path,
      height: height,
      fit: BoxFit.cover,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}

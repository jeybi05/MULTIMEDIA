part of '../../main.dart';

extension _LevelManagementPage on _AdminDashboardState {
  Widget _levelManagementModule(String? section) {
    return FutureBuilder<_CampaignStore?>(
      future: _campaignRequest ??= _loadCampaign(),
      builder: (context, result) {
        if (result.connectionState == ConnectionState.waiting) {
          return const LinearProgressIndicator(
            semanticsLabel: 'Loading campaign',
          );
        }
        final store = result.data;
        if (store == null) {
          return const Text('The campaign catalog is unavailable.');
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            _PlayerBanner(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  const Text(
                    'Campaign management',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    '${store.stages.length} stages · ${store.levels.length} levels · ${store.levels.fold(0, (sum, level) => sum + level.maxStars)} maximum stars',
                    style: const TextStyle(color: _adminRailText),
                  ),
                  if (_gameService == null)
                    const Text(
                      'Demo changes stay in this console session.',
                      style: TextStyle(color: _adminRailText),
                    ),
                  if (_gameService != null)
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _campaignOperations.isEmpty
                          ? () => _update(() {
                              _gameRemote.clear();
                              _gameOverviewRequest = null;
                              _campaignRequest = _loadCampaign();
                            })
                          : null,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Refresh campaign'),
                    ),
                ],
              ),
            ),
            _campaignSummary(store),
            if (section == 'Stages')
              _campaignStages(store)
            else if (section == 'Unlock Requirements')
              _campaignUnlocks(store)
            else
              _CampaignLevelList(
                store: store,
                onAction: (level, action) =>
                    _openCampaignAction(store, level, action),
              ),
          ],
        );
      },
    );
  }

  Widget _campaignSummary(_CampaignStore store) => Wrap(
    spacing: 10,
    runSpacing: 10,
    children: [
      for (final game in _ManagedGame.values)
        _PlayerSurface(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 5,
              children: [
                Text(
                  game.nameOnMenu,
                  style: TextStyle(
                    color: game.color,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '${store.stages.where((stage) => stage.game == game).length} stages · '
                  '${store.levels.where((level) => level.game == game).length} levels · '
                  '${store.levels.where((level) => level.game == game).fold(0, (sum, level) => sum + level.maxStars)} maximum stars',
                ),
              ],
            ),
          ),
        ),
    ],
  );

  Widget _campaignStages(_CampaignStore store) {
    final stages = store.stages.toList()
      ..sort((a, b) {
        final byGame = a.game.index.compareTo(b.game.index);
        return byGame == 0
            ? (a.values['order'] as int).compareTo(b.values['order'] as int)
            : byGame;
      });
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1000
            ? 3
            : constraints.maxWidth >= 580
            ? 2
            : 1;
        const gap = 14.0;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final stage in stages)
              SizedBox(
                width: width,
                child: _PlayerSurface(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _CampaignArt(path: stage.values['banner'].toString()),
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 7,
                          children: [
                            Text(
                              stage.game.nameOnMenu,
                              style: const TextStyle(
                                color: _adminRailSelected,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              stage.name,
                              style: const TextStyle(
                                color: _adminRail,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              '${stage.id} · Order ${stage.values['order']} · ${stage.published ? 'Published' : 'Unpublished'}',
                            ),
                            if (stage.values['description']
                                case final String description
                                when description.isNotEmpty)
                              Text(description),
                            Text(
                              'Levels: ${store.levels.where((level) => level.current['stageId'] == stage.id).map((level) => level.number).join(', ')}',
                            ),
                            Text(
                              _campaignUnlockText(
                                store,
                                stage.values['prerequisiteIds'],
                              ),
                              style: const TextStyle(color: _muted),
                            ),
                            OutlinedButton.icon(
                              onPressed:
                                  stage.canEdit &&
                                      !_campaignOperations.contains(stage.id)
                                  ? () => _editCampaignStage(store, stage)
                                  : null,
                              icon: const Icon(Icons.edit_outlined, size: 16),
                              label: const Text('Edit stage'),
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
    );
  }

  Widget _campaignUnlocks(_CampaignStore store) => _PlayerSurface(
    child: Column(
      children: [
        for (final stage in store.stages)
          ExpansionTile(
            title: Text(stage.name),
            subtitle: Text(
              '${stage.game.nameOnMenu} · ${_campaignUnlockText(store, stage.values['prerequisiteIds'])}',
            ),
            children: [
              for (final level in store.levels.where(
                (level) => level.current['stageId'] == stage.id,
              ))
                ListTile(
                  title: Text(
                    'Level ${level.number} · ${level.current['title']}',
                  ),
                  subtitle: Text(
                    _campaignUnlockText(
                      store,
                      level.current['prerequisiteIds'],
                    ),
                  ),
                ),
            ],
          ),
      ],
    ),
  );

  Future<void> _editCampaignStage(
    _CampaignStore store,
    _CampaignStageRecord stage,
  ) async {
    final values = await showDialog<_GameJson>(
      context: context,
      builder: (context) => _CampaignStageEditor(store: store, stage: stage),
    );
    if (!mounted || values == null || !_campaignOperations.add(stage.id)) {
      return;
    }
    _update(() {});
    try {
      final saved = await _writeCampaign(stage.game, {
        'stages': {stage.id: values},
      });
      if (!mounted) return;
      if (saved) _update(() => stage.values = values);
      _campaignMessage(
        saved ? 'Stage details saved.' : 'The stage update could not be saved.',
      );
    } finally {
      if (mounted) _update(() => _campaignOperations.remove(stage.id));
    }
  }

  Future<void> _openCampaignAction(
    _CampaignStore store,
    _CampaignLevelRecord level,
    _CampaignAction action,
  ) async {
    if (action == _CampaignAction.preview) {
      await _showCampaignPreview(context, store, level, level.working);
      return;
    }
    if (action == _CampaignAction.history) {
      await _showCampaignHistory(context, store, level);
      return;
    }
    if (action == _CampaignAction.validate) {
      final errors = await _validateCampaignLevel(store, level, level.working);
      if (mounted) await _showCampaignValidation(context, errors);
      return;
    }
    if (!level.canEdit || _campaignOperations.contains(level.id)) return;
    if (action == _CampaignAction.edit) {
      final result = await showDialog<(_GameJson, bool)>(
        context: context,
        builder: (context) => _CampaignEditor(store: store, level: level),
      );
      if (mounted && result != null) {
        await _commitCampaignLevel(
          store,
          level,
          result.$2 ? _CampaignAction.publish : _CampaignAction.draft,
          result.$1,
        );
      }
      return;
    }
    if (action == _CampaignAction.duplicate) {
      await _duplicateCampaignLevel(store, level);
      return;
    }
    await _commitCampaignLevel(store, level, action, level.working);
  }

  Future<void> _duplicateCampaignLevel(
    _CampaignStore store,
    _CampaignLevelRecord source,
  ) async {
    final candidates = store.levels
        .where(
          (target) =>
              target.game == source.game &&
              target.id != source.id &&
              target.draft == null &&
              target.canEdit &&
              !_campaignOperations.contains(target.id),
        )
        .toList();
    if (candidates.isEmpty) {
      _campaignMessage('No other campaign slot is available for a draft copy.');
      return;
    }
    var target = candidates.first;
    final choice = await showDialog<_CampaignLevelRecord>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Duplicate into an existing slot'),
        content: SizedBox(
          width: 400,
          child: DropdownButtonFormField<_CampaignLevelRecord>(
            initialValue: target,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Target level'),
            items: [
              for (final level in candidates)
                DropdownMenuItem(
                  value: level,
                  child: Text(
                    '${level.number}. ${level.title}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (value) {
              if (value != null) target = value;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(target),
            child: const Text('Copy as draft'),
          ),
        ],
      ),
    );
    if (!mounted || choice == null || choice.draft != null) return;
    await _commitCampaignLevel(store, choice, _CampaignAction.draft, {
      ...source.working,
      'stageId': choice.current['stageId'],
      'maxStars': choice.maxStars,
      'prerequisiteIds': choice.current['prerequisiteIds'],
    });
  }

  Future<void> _commitCampaignLevel(
    _CampaignStore store,
    _CampaignLevelRecord level,
    _CampaignAction action,
    _GameJson candidate,
  ) async {
    if (!_campaignOperations.add(level.id)) return;
    _update(() {});
    try {
      final publish = action == _CampaignAction.publish;
      final saveDraft = action == _CampaignAction.draft;
      if (publish) {
        final errors = await _validateCampaignLevel(store, level, candidate);
        if (!mounted) return;
        if (errors.isNotEmpty) {
          await _showCampaignValidation(context, errors);
          return;
        }
      }
      final status = switch (action) {
        _CampaignAction.archive => 'Archived',
        _CampaignAction.unpublish => 'Unpublished',
        _CampaignAction.publish => 'Published',
        _ => level.status,
      };
      final nextVersion = saveDraft ? level.version : level.version + 1;
      final snapshot = publish ? candidate : level.current;
      final history = {
        'version': nextVersion,
        'status': status,
        'snapshot': snapshot,
      };
      final saved = await _writeCampaign(level.game, {
        'levels': {
          level.id: {
            'expectedVersion': level.version,
            'expectedDraft': level.draft,
            if (saveDraft) ...{
              'draft': candidate,
            } else ...{
              'published': status == 'Published',
              'status': status,
              'version': nextVersion,
              'historyEntry': history,
              if (publish) ...{
                'campaign': snapshot,
                'settings': snapshot['settings'],
                'draft': null,
              },
            },
          },
        },
      });
      if (!mounted) return;
      if (!saved) {
        _campaignMessage(
          'The level update could not be saved. Reload the campaign before retrying conflicting changes.',
        );
        return;
      }
      _update(() {
        if (saveDraft) {
          level.draft = candidate;
        } else {
          level.status = status;
          level.version = nextVersion;
          level.history.insert(0, history);
          if (publish) {
            level.current = snapshot;
            level.draft = null;
            if (_gameService == null) {
              _gameLevelEdits[(level.game, level.id)] = _gameObject(
                snapshot['settings'],
              );
            }
          }
          if (_gameService == null) {
            _campaignPublication[(level.game, level.id)] =
                status == 'Published';
          }
        }
      });
      _campaignMessage(
        saveDraft
            ? 'Draft saved for ${level.id}.'
            : '$status · ${level.id} · Version $nextVersion',
      );
    } finally {
      if (mounted) _update(() => _campaignOperations.remove(level.id));
    }
  }

  void _campaignMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

enum _CampaignAction {
  edit('Edit level'),
  draft('Create draft'),
  duplicate('Duplicate level'),
  preview('Preview'),
  validate('Validate'),
  publish('Publish'),
  unpublish('Unpublish'),
  archive('Archive'),
  history('Version history');

  const _CampaignAction(this.label);
  final String label;
}

String _campaignUnlockText(_CampaignStore store, Object? ids) {
  final prerequisites = _campaignIds(ids);
  return prerequisites.isEmpty
      ? 'No prerequisites'
      : 'Complete ${prerequisites.map((id) => store.level(id)?.current['title'] ?? id).join(', ')}';
}

class _CampaignArt extends StatelessWidget {
  const _CampaignArt({required this.path});
  final String path;

  @override
  Widget build(BuildContext context) {
    const fallback = ColoredBox(
      color: _adminRail,
      child: Center(child: Icon(Icons.image_outlined, color: _adminRailText)),
    );
    return AspectRatio(
      aspectRatio: 2.2,
      child: !_campaignArtworkSyntax(path)
          ? fallback
          : path.startsWith('assets/')
          ? Image.asset(
              path,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallback,
            )
          : Image.network(
              path,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallback,
            ),
    );
  }
}

class _CampaignLevelList extends StatefulWidget {
  const _CampaignLevelList({required this.store, required this.onAction});
  final _CampaignStore store;
  final void Function(_CampaignLevelRecord, _CampaignAction) onAction;

  @override
  State<_CampaignLevelList> createState() => _CampaignLevelListState();
}

class _CampaignLevelListState extends State<_CampaignLevelList> {
  static const _pageSize = 12;
  String _search = '';
  _ManagedGame? _game;
  String _status = 'All statuses';
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final records = store.levels.where((level) {
      final text =
          '${level.id} ${level.title} ${store.stage(level.stageId)?.name} ${level.settings['difficulty']}';
      return (_game == null || _game == level.game) &&
          (_status == 'All statuses' ||
              (_status == 'Draft'
                  ? level.draft != null
                  : level.status == _status)) &&
          text.toLowerCase().contains(_search);
    }).toList();
    final pages = records.isEmpty
        ? 1
        : (records.length + _pageSize - 1) ~/ _pageSize;
    final page = _page.clamp(0, pages - 1);
    final visible = records.skip(page * _pageSize).take(_pageSize);
    return _PlayerSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 300,
                  child: TextField(
                    key: const ValueKey('level-search'),
                    decoration: const InputDecoration(
                      labelText: 'Search levels',
                      prefixIcon: Icon(Icons.search_rounded),
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (value) => setState(() {
                      _search = value.trim().toLowerCase();
                      _page = 0;
                    }),
                  ),
                ),
                SizedBox(
                  width: 190,
                  child: DropdownButtonFormField<String>(
                    initialValue: _game?.name ?? '',
                    decoration: const InputDecoration(
                      labelText: 'Game',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    isExpanded: true,
                    items: [
                      const DropdownMenuItem(
                        value: '',
                        child: Text('All games'),
                      ),
                      for (final game in _ManagedGame.values)
                        DropdownMenuItem(
                          value: game.name,
                          child: Text(game.nameOnMenu),
                        ),
                    ],
                    onChanged: (value) => setState(() {
                      _game = value == null || value.isEmpty
                          ? null
                          : _ManagedGame.values.byName(value);
                      _page = 0;
                    }),
                  ),
                ),
                SizedBox(
                  width: 160,
                  child: DropdownButtonFormField<String>(
                    initialValue: _status,
                    decoration: const InputDecoration(
                      labelText: 'Publication',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    isExpanded: true,
                    items: [
                      for (final option in [
                        'All statuses',
                        'Draft',
                        'Published',
                        'Unpublished',
                        'Archived',
                      ])
                        DropdownMenuItem(value: option, child: Text(option)),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _status = value;
                          _page = 0;
                        });
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
          if (records.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('No levels match these filters.'),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: const WidgetStatePropertyAll(_expeditionMint),
                columns: [
                  for (final label in [
                    'Level ID',
                    'No.',
                    'Name',
                    'Actions',
                    'Stage',
                    'Game',
                    'Difficulty',
                    'Content count',
                    'Publication',
                    'Version',
                    'Completion rate',
                  ])
                    DataColumn(label: Text(label)),
                ],
                rows: [
                  for (final level in visible)
                    DataRow(
                      key: ValueKey(level.id),
                      cells: [
                        DataCell(Text(level.id)),
                        DataCell(Text('${level.number}')),
                        DataCell(
                          TextButton(
                            key: ValueKey('campaign-open-${level.id}'),
                            onPressed: () => widget.onAction(
                              level,
                              level.canEdit
                                  ? _CampaignAction.edit
                                  : _CampaignAction.preview,
                            ),
                            child: Text(level.title),
                          ),
                        ),
                        DataCell(
                          PopupMenuButton<_CampaignAction>(
                            key: ValueKey('campaign-actions-${level.id}'),
                            tooltip: 'Actions for ${level.title}',
                            onSelected: (action) =>
                                widget.onAction(level, action),
                            itemBuilder: (context) => [
                              for (final action in _CampaignAction.values)
                                if ((level.canEdit ||
                                        action == _CampaignAction.preview ||
                                        action == _CampaignAction.history ||
                                        action == _CampaignAction.validate) &&
                                    (action != _CampaignAction.draft ||
                                        level.draft == null) &&
                                    (action != _CampaignAction.unpublish ||
                                        level.status == 'Published') &&
                                    (action != _CampaignAction.archive ||
                                        level.status != 'Archived') &&
                                    (action != _CampaignAction.publish ||
                                        level.draft != null ||
                                        level.status != 'Published'))
                                  PopupMenuItem(
                                    value: action,
                                    child: Text(action.label),
                                  ),
                            ],
                          ),
                        ),
                        DataCell(Text(store.stage(level.stageId)?.name ?? '—')),
                        DataCell(Text(level.game.nameOnMenu)),
                        DataCell(
                          Text(level.settings['difficulty']?.toString() ?? '—'),
                        ),
                        DataCell(
                          Text(
                            '${_gameList(level.settings[level.game == _ManagedGame.quiz ? 'slots' : 'itemIds']).length}',
                          ),
                        ),
                        DataCell(
                          Text(
                            level.draft == null
                                ? level.status
                                : '${level.status} · Draft',
                          ),
                        ),
                        DataCell(Text('v${level.version}')),
                        DataCell(
                          Text(
                            level.completionRate == null
                                ? '—'
                                : '${level.completionRate}%',
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          const Divider(height: 1, color: _border),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('${records.length} levels'),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Previous levels page',
                      onPressed: page == 0
                          ? null
                          : () => setState(() => _page = page - 1),
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Text('Page ${page + 1} of $pages'),
                    IconButton(
                      tooltip: 'Next levels page',
                      onPressed: page + 1 == pages
                          ? null
                          : () => setState(() => _page = page + 1),
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

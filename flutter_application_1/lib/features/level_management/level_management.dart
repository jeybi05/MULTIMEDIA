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
        final totalStars = store.levels.fold(
          0,
          (sum, level) => sum + level.maxStars,
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 18,
          children: [
            _GameCinematicHero(
              eyebrow: 'CAMPAIGN PROGRESSION & LEVEL CATALOG',
              title: 'Campaign management',
              description:
                  '${store.stages.length} stages · ${store.levels.length} levels · $totalStars maximum stars',
              gradientColors: const [
                Color(0xFF0E2B24),
                Color(0xFF174A3D),
                Color(0xFF236B56),
              ],
              accent: _playerJade,
              backdropAsset: 'assets/expedition/games/campaign-depot.webp',
              mascotAsset: 'assets/expedition/games/mascot-ocean-guardian.png',
              bannerArt: 'assets/expedition/games/campaign-depot.webp',
              badges: [
                _GameSourceBadge(
                  label: _gameService == null
                      ? 'Demo changes stay in this console session.'
                      : 'Remote campaign service connected',
                  color: _adminEmerald,
                  icon: _gameService == null
                      ? Icons.laptop_mac_rounded
                      : Icons.cloud_done_outlined,
                ),
              ],
              metrics: [
                ('Official games', '${_ManagedGame.values.length}'),
                ('Stages', '${store.stages.length}'),
                ('Levels', '${store.levels.length}'),
                ('Available stars', '$totalStars'),
              ],
              actions: [
                if (_gameService != null)
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: _adminEmerald,
                      foregroundColor: _adminRail,
                    ),
                    onPressed: _campaignOperations.isEmpty
                        ? () => _update(() {
                            _gameRemote.clear();
                            _gameOverviewRequest = null;
                            _campaignRequest = _loadCampaign();
                          })
                        : null,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Refresh campaign'),
                  ),
              ],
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

  Widget _campaignSummary(_CampaignStore store) => _GameEqualGrid(
    desktopColumns: 3,
    tabletColumns: 2,
    desktopBreakpoint: 920,
    tabletBreakpoint: 560,
    gap: 14,
    children: [
      for (final game in _ManagedGame.values)
        Builder(
          builder: (context) {
            final spec = _GameThemeSpec.of(game);
            final stageCount = store.stages
                .where((stage) => stage.game == game)
                .length;
            final gameLevels = store.levels
                .where((level) => level.game == game)
                .toList();
            final stars = gameLevels.fold(
              0,
              (sum, level) => sum + level.maxStars,
            );
            return _PlayerPanelSurface(
              tint: spec.accent,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  spacing: 12,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(11),
                      child: Image.asset(
                        spec.backdropAsset,
                        width: 68,
                        height: 68,
                        fit: BoxFit.cover,
                        excludeFromSemantics: true,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: 4,
                        children: [
                          Text(
                            game.nameOnMenu,
                            style: TextStyle(
                              color: spec.accent,
                              fontWeight: FontWeight.w800,
                              fontSize: 15.5,
                            ),
                          ),
                          Text(
                            '$stageCount stages · ${gameLevels.length} levels · $stars maximum stars',
                            style: const TextStyle(
                              color: _muted,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
    ],
  );

  Widget _campaignStages(_CampaignStore store) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 20,
      children: [
        for (final game in _ManagedGame.values)
          Builder(
            builder: (context) {
              final spec = _GameThemeSpec.of(game);
              final gameStages = store.stages
                  .where((stage) => stage.game == game)
                  .toList()
                ..sort(
                  (a, b) => (a.values['order'] as int).compareTo(
                    b.values['order'] as int,
                  ),
                );
              return _PlayerPanelSurface(
                tint: spec.accent,
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 14,
                    children: [
                      _PlayerPanelTitle(
                        '${game.nameOnMenu} stages',
                        spec.icon,
                        subtitle:
                            '${gameStages.length} campaign stages in sequential progression order',
                        color: spec.accent,
                      ),
                      _GameEqualGrid(
                        desktopColumns: 4,
                        tabletColumns: 2,
                        desktopBreakpoint: 1120,
                        tabletBreakpoint: 600,
                        gap: 14,
                        children: [
                          for (final stage in gameStages)
                            _campaignStageCard(store, stage, spec),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _campaignStageCard(
    _CampaignStore store,
    _CampaignStageRecord stage,
    _GameThemeSpec spec,
  ) {
    final stageLevels = store.levels
        .where((level) => level.current['stageId'] == stage.id)
        .toList();
    final stars = stageLevels.fold(0, (sum, l) => sum + l.maxStars);
    final levelNums = stageLevels.map((l) => l.number).toList();
    final rangeLabel = levelNums.isEmpty
        ? 'No levels'
        : 'Levels ${levelNums.first}–${levelNums.last}';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: spec.accent.withValues(alpha: .24)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              _CampaignArt(path: stage.values['banner'].toString()),
              Positioned(
                top: 8,
                left: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: .65),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Stage ${stage.values['order']}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
          _GameCardBody(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  Text(
                    stage.name,
                    style: const TextStyle(
                      color: _adminRail,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    '${stage.id} · Order ${stage.values['order']} · ${stage.published ? 'Published' : 'Unpublished'}',
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (stage.values['description'] case final String description
                      when description.isNotEmpty)
                    Text(
                      description,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 12.5,
                        height: 1.4,
                      ),
                    ),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _GameSourceBadge(
                        label: '$rangeLabel (${stageLevels.length})',
                        color: spec.accent,
                        icon: Icons.layers_outlined,
                      ),
                      _GameSourceBadge(
                        label: '$stars stars',
                        color: _playerGold,
                        icon: Icons.star_outline_rounded,
                      ),
                    ],
                  ),
                  Text(
                    _campaignUnlockText(
                      store,
                      stage.values['prerequisiteIds'],
                    ),
                    style: const TextStyle(color: _muted, fontSize: 12),
                  ),
                  const _GameCardSpacer(),
                  Row(
                    spacing: 8,
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed:
                              stage.canEdit &&
                                  !_campaignOperations.contains(stage.id)
                              ? () => _editCampaignStage(store, stage)
                              : null,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: spec.accent,
                            side: BorderSide(
                              color: spec.accent.withValues(alpha: .35),
                            ),
                          ),
                          icon: const Icon(Icons.edit_outlined, size: 16),
                          label: const Text('Edit stage'),
                        ),
                      ),
                      IconButton(
                        tooltip: 'View levels in ${stage.name}',
                        onPressed: () =>
                            _openAdminSection(_AdminModule.levels, 'Levels'),
                        icon: const Icon(Icons.open_in_new_rounded, size: 18),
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

  Widget _campaignUnlocks(_CampaignStore store) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 18,
    children: [
      _gameNotice(
        icon: Icons.admin_panel_settings_outlined,
        child: const Text(
          'Unlock requirements govern player campaign progression in the mobile app. Administrators can inspect and edit all stages and levels regardless of unlock status.',
        ),
      ),
      for (final game in _ManagedGame.values)
        Builder(
          builder: (context) {
            final spec = _GameThemeSpec.of(game);
            final gameStages = store.stages
                .where((stage) => stage.game == game)
                .toList()
              ..sort(
                (a, b) => (a.values['order'] as int).compareTo(
                  b.values['order'] as int,
                ),
              );
            return _PlayerPanelSurface(
              tint: spec.accent,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 14,
                  children: [
                    _PlayerPanelTitle(
                      '${game.nameOnMenu} progression path',
                      spec.icon,
                      subtitle:
                          'Sequential stage unlock chain and per-level prerequisite rules',
                      color: spec.accent,
                    ),
                    _GameEqualGrid(
                      desktopColumns: 4,
                      tabletColumns: 2,
                      desktopBreakpoint: 1120,
                      tabletBreakpoint: 600,
                      gap: 12,
                      children: [
                        for (final stage in gameStages)
                          Builder(
                            builder: (context) {
                              final stageLevels = store.levels
                                  .where(
                                    (level) =>
                                        level.current['stageId'] == stage.id,
                                  )
                                  .toList();
                              final stars = stageLevels.fold(
                                0,
                                (sum, l) => sum + l.maxStars,
                              );
                              final prereqs = _campaignIds(
                                stage.values['prerequisiteIds'],
                              );
                              return Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: spec.accent.withValues(alpha: .28),
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    _CampaignArt(
                                      path: stage.values['banner'].toString(),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        spacing: 6,
                                        children: [
                                          Row(
                                            spacing: 6,
                                            children: [
                                              Icon(
                                                prereqs.isEmpty
                                                    ? Icons.lock_open_rounded
                                                    : Icons.lock_outline_rounded,
                                                size: 16,
                                                color: prereqs.isEmpty
                                                    ? _playerJade
                                                    : spec.accent,
                                              ),
                                              Expanded(
                                                child: Text(
                                                  'Stage ${stage.values['order']} · ${stage.name}',
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w800,
                                                    color: _adminRail,
                                                    fontSize: 14,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          Text(
                                            prereqs.isEmpty
                                                ? 'Open at campaign start'
                                                : 'Gated by ${prereqs.length} prerequisite${prereqs.length == 1 ? '' : 's'}',
                                            style: const TextStyle(
                                              color: _muted,
                                              fontSize: 12,
                                            ),
                                          ),
                                          Text(
                                            '${stageLevels.length} levels · $stars stars',
                                            style: TextStyle(
                                              color: spec.accent,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                    const Divider(height: 1, color: _border),
                    for (final stage in gameStages)
                      ExpansionTile(
                        title: Text(
                          stage.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${stage.game.nameOnMenu} · Stage ${stage.values['order']} · ${_campaignUnlockText(store, stage.values['prerequisiteIds'])}',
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
                              trailing: Text(
                                '${level.maxStars} ★',
                                style: const TextStyle(
                                  color: _playerGold,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            );
          },
        ),
    ],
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
      await _showCampaignHistory(context, store, level, restore: _gameService?.database == null || !level.canEdit
          ? null
          : (entry) => _restorePublishedLevel(level, entry['version'] as int));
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

  Future<void> _restorePublishedLevel(_CampaignLevelRecord level, int version) async {
    final database = _gameService?.database;
    if (database == null) return;
    final reason = await _operationalReason(context, 'Restore level version $version');
    if (!mounted || reason == null) return;
    try {
      await database.rpc('ecosort_level_rollback', params: {
        'level_key': level.id,
        'expected_version': level.version,
        'source_version': version,
        'change_reason': reason,
      }).timeout(const Duration(seconds: 12));
      if (mounted) {
        _update(() => _campaignRequest = null);
        _campaignMessage('Level restored as a new published version.');
      }
    } on Exception catch (error) {
      if (mounted) _campaignMessage(_contentError(error));
    }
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
  String? _stageId;
  String _difficulty = 'All';
  String _status = 'All statuses';
  bool _gridView = false;
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final difficulties = {
      'All',
      ...store.levels
          .map((l) => l.settings['difficulty']?.toString())
          .whereType<String>(),
    };
    final stageOptions = store.stages
        .where((s) => _game == null || s.game == _game)
        .toList();
    final records = store.levels.where((level) {
      final text =
          '${level.id} ${level.title} ${store.stage(level.stageId)?.name} ${level.settings['difficulty']}';
      return (_game == null || _game == level.game) &&
          (_stageId == null || level.stageId == _stageId) &&
          (_difficulty == 'All' ||
              level.settings['difficulty']?.toString() == _difficulty) &&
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

    return _PlayerPanelSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.spaceBetween,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 260,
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
                      width: 175,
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
                          _stageId = null;
                          _page = 0;
                        }),
                      ),
                    ),
                    SizedBox(
                      width: 180,
                      child: DropdownButtonFormField<String>(
                        key: ValueKey(('stage', _game, _stageId)),
                        initialValue: stageOptions.any((s) => s.id == _stageId)
                            ? (_stageId ?? '')
                            : '',
                        decoration: const InputDecoration(
                          labelText: 'Stage',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        isExpanded: true,
                        items: [
                          const DropdownMenuItem(
                            value: '',
                            child: Text('All stages'),
                          ),
                          for (final s in stageOptions)
                            DropdownMenuItem(
                              value: s.id,
                              child: Text(s.name, overflow: TextOverflow.ellipsis),
                            ),
                        ],
                        onChanged: (value) => setState(() {
                          _stageId = value == null || value.isEmpty ? null : value;
                          _page = 0;
                        }),
                      ),
                    ),
                    SizedBox(
                      width: 150,
                      child: DropdownButtonFormField<String>(
                        initialValue: _difficulty,
                        decoration: const InputDecoration(
                          labelText: 'Difficulty',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        isExpanded: true,
                        items: [
                          for (final d in difficulties)
                            DropdownMenuItem(value: d, child: Text(d)),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setState(() {
                              _difficulty = value;
                              _page = 0;
                            });
                          }
                        },
                      ),
                    ),
                    SizedBox(
                      width: 155,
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
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                      value: false,
                      icon: Icon(Icons.table_rows_outlined, size: 17),
                      label: Text('Table'),
                    ),
                    ButtonSegment(
                      value: true,
                      icon: Icon(Icons.grid_view_rounded, size: 17),
                      label: Text('Grid'),
                    ),
                  ],
                  selected: {_gridView},
                  onSelectionChanged: (sel) =>
                      setState(() => _gridView = sel.first),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: _border),
          if (records.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('No levels match these filters.'),
            )
          else if (_gridView)
            Padding(
              padding: const EdgeInsets.all(16),
              child: _GameEqualGrid(
                desktopColumns: 3,
                tabletColumns: 2,
                desktopBreakpoint: 980,
                tabletBreakpoint: 580,
                gap: 12,
                children: [
                  for (final level in visible)
                    _levelGridCard(store, level),
                ],
              ),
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
                        DataCell(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            spacing: 6,
                            children: [
                              Icon(
                                _GameThemeSpec.of(level.game).icon,
                                size: 16,
                                color: _GameThemeSpec.of(level.game).accent,
                              ),
                              Text(level.game.nameOnMenu),
                            ],
                          ),
                        ),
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
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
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

  Widget _levelGridCard(
    _CampaignStore store,
    _CampaignLevelRecord level,
  ) {
    final spec = _GameThemeSpec.of(level.game);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: spec.accent.withValues(alpha: .26)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Row(
            spacing: 8,
            children: [
              _PlayerEmblem(spec.icon, spec.accent, size: 34),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Level ${level.number} · ${level.title}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: _adminRail,
                        fontSize: 14.5,
                      ),
                    ),
                    Text(
                      '${level.game.nameOnMenu} · ${store.stage(level.stageId)?.name ?? ''}',
                      style: const TextStyle(color: _muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _GameSourceBadge(
                label: level.settings['difficulty']?.toString() ?? '—',
                color: spec.accent,
                icon: Icons.speed_rounded,
              ),
              _GameSourceBadge(
                label: '${level.maxStars} stars',
                color: _playerGold,
                icon: Icons.star_outline_rounded,
              ),
              _GameSourceBadge(
                label: level.draft == null
                    ? level.status
                    : '${level.status} · Draft',
                color: _playerTeal,
                icon: Icons.verified_outlined,
              ),
            ],
          ),
          const _GameCardSpacer(),
          OutlinedButton.icon(
            onPressed: () => widget.onAction(
              level,
              level.canEdit ? _CampaignAction.edit : _CampaignAction.preview,
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: spec.accent,
              side: BorderSide(color: spec.accent.withValues(alpha: .35)),
            ),
            icon: Icon(
              level.canEdit ? Icons.edit_outlined : Icons.visibility_outlined,
              size: 16,
            ),
            label: Text(level.canEdit ? 'Edit level' : 'Preview level'),
          ),
        ],
      ),
    );
  }
}

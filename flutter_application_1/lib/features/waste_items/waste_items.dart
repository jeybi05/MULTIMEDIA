part of '../../main.dart';

const _wastePageSize = 10;

extension _WasteItemsPage on _AdminDashboardState {
  Widget _wasteItemsModule() {
    return FutureBuilder<_WasteLibrary?>(
      future: _wasteLibrary,
      builder: (context, result) {
        if (result.connectionState == ConnectionState.waiting) {
          return const LinearProgressIndicator(
            semanticsLabel: 'Loading waste library',
          );
        }
        final library = result.data;
        if (library == null) {
          return const Text('The waste library could not be loaded.');
        }
        return FutureBuilder<_CampaignStore?>(
          future: _campaignRequest ??= _loadCampaign(),
          builder: (context, campaign) =>
              campaign.connectionState == ConnectionState.waiting
              ? const LinearProgressIndicator(
                  semanticsLabel: 'Loading level assignments',
                )
              : _wasteRoster(library, campaign.data),
        );
      },
    );
  }

  Widget _wasteRoster(_WasteLibrary library, _CampaignStore? campaign) {
    final filters = _wasteItemCatalog;
    final query = filters.appliedSearch.trim().toLowerCase();
    final items =
        library.items.values
            .where(
              (item) =>
                  [
                    item.name,
                    item.id,
                    item.category,
                    item.material,
                    item.text('description'),
                    item.text('guidance'),
                    item.text('notes'),
                    _campaignIds(item.values['aliases']).join(' '),
                  ].join(' ').toLowerCase().contains(query) &&
                  (filters.appliedCategory == 'All Categories' ||
                      item.category == filters.appliedCategory) &&
                  (filters.appliedMaterial == 'All Materials' ||
                      item.material == filters.appliedMaterial) &&
                  (filters.appliedDifficulty == 'All Difficulties' ||
                      item.difficulty == filters.appliedDifficulty) &&
                  (filters.appliedStatus == 'All Statuses' ||
                      item.status == filters.appliedStatus),
            )
            .toList()
          ..sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
          );
    final pages = (items.length / _wastePageSize).ceil().clamp(1, 1000000);
    final page = filters.page.clamp(0, pages - 1);
    final start = page * _wastePageSize;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        _wasteHeader(library, campaign),
        if (_savingWaste)
          const LinearProgressIndicator(semanticsLabel: 'Saving waste library'),
        _wasteItemFilters(),
        _wasteResults(
          library,
          campaign,
          items.skip(start).take(_wastePageSize),
        ),
        if (items.isNotEmpty)
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                '${start + 1}–${(start + _wastePageSize).clamp(0, items.length)} of ${items.length}',
              ),
              IconButton(
                tooltip: 'Previous specimens',
                onPressed: page == 0
                    ? null
                    : () => _update(() => filters.page = page - 1),
                icon: const Icon(Icons.chevron_left),
              ),
              IconButton(
                tooltip: 'Next specimens',
                onPressed: page + 1 >= pages
                    ? null
                    : () => _update(() => filters.page = page + 1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
      ],
    );
  }

  Widget _wasteHeader(_WasteLibrary library, _CampaignStore? campaign) {
    final published = library.published.length;
    return _PlayerSurface(
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: const BoxDecoration(
          gradient: LinearGradient(colors: [Colors.white, Color(0xFFE9F5EC)]),
        ),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 20,
          runSpacing: 16,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 7,
              children: [
                const Text(
                  'Centralized waste library',
                  style: TextStyle(
                    color: _adminRail,
                    fontWeight: FontWeight.w800,
                    fontSize: 28,
                  ),
                ),
                Text(
                  '${library.items.length} specimens · $published published',
                  style: const TextStyle(
                    color: _adminRailSelected,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (_wasteEndpoint == null && _wasteDatabase == null)
                  const Text('Demo changes stay in this console session.')
                else if (!library.connected)
                  const Text(
                    'The library service is unavailable. Showing the bundled reference.',
                  )
                else if (library.catalogVersion case final version?)
                  Text('Published catalog v$version'),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (_wasteDatabase != null && library.catalogVersion != null)
                  OutlinedButton.icon(
                    onPressed: _savingWaste
                        ? null
                        : () => _showWasteCatalogHistory(library),
                    icon: const Icon(Icons.history_rounded),
                    label: const Text('Catalog History'),
                  ),
                if (_wasteEndpoint != null || _wasteDatabase != null)
                  OutlinedButton.icon(
                    onPressed: _savingWaste
                        ? null
                        : () => _update(_reloadWaste),
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Refresh library'),
                  ),
                FilledButton.icon(
                  onPressed: library.canEdit && !_savingWaste
                      ? () => _editWasteItem(library, campaign)
                      : null,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add Waste Item'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showWasteCatalogHistory(_WasteLibrary library) async {
    final database = _wasteDatabase!;
    final current = library.catalogVersion!;
    Future<List<_GameJson>> load({int? before}) async {
      final rows = await database.rpc('ecosort_waste_admin_history', params: {
        'before_version': before,
      }).timeout(const Duration(seconds: 12));
      return (rows as List).map(_gameObject).toList();
    }

    final previousPages = <Future<List<_GameJson>>>[];
    var request = load();
    final version = await showDialog<int>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('Waste Catalog History'),
          content: SizedBox(
            width: 540,
            child: FutureBuilder<List<_GameJson>>(
              future: request,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const LinearProgressIndicator();
                }
                final releases = snapshot.data;
                if (releases == null) {
                  return const Text('Catalog history could not be loaded.');
                }
                return SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (releases.isEmpty) const Text('No older catalog versions.'),
                      for (final release in releases)
                        ListTile(
                          title: Text('Version ${release['version']}'),
                          subtitle: Text(
                            '${release['itemCount']} specimens · '
                            '${_wasteTimestamp(release['publishedAt'])}',
                          ),
                          trailing: switch (release['version']) {
                            final int version when version < current => TextButton(
                              onPressed: library.canEdit
                                  ? () => Navigator.pop(dialogContext, version)
                                  : null,
                              child: const Text('Restore'),
                            ),
                            final int version when version == current =>
                              const Text('Current'),
                            _ => null,
                          },
                        ),
                      Row(
                        children: [
                          if (previousPages.isNotEmpty)
                            TextButton(
                              onPressed: () => update(() => request = previousPages.removeLast()),
                              child: const Text('Newer'),
                            ),
                          if (releases.length == 20)
                            TextButton(
                              onPressed: () => update(() {
                                previousPages.add(request);
                                request = load(before: releases.last['version'] as int);
                              }),
                              child: const Text('Older'),
                            ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || version == null) return;
    final reason = await _operationalReason(context, 'Restore catalog version $version');
    if (!mounted || reason == null || _savingWaste) return;
    _update(() => _savingWaste = true);
    try {
      final restored = await database.rpc('ecosort_waste_admin_restore', params: {
        'expected_version': current,
        'source_version': version,
        'change_reason': reason,
      }).timeout(const Duration(seconds: 15));
      if (mounted) {
        _update(_reloadWaste);
        _campaignMessage('Catalog restored as version $restored.');
      }
    } on Exception catch (error) {
      if (mounted) _campaignMessage(_contentError(error));
    } finally {
      if (mounted) _update(() => _savingWaste = false);
    }
  }

  Widget _wasteResults(
    _WasteLibrary library,
    _CampaignStore? campaign,
    Iterable<_WasteItem> items,
  ) {
    return _PlayerSurface(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 800;
          if (items.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(28),
              child: Column(
                spacing: 8,
                children: [
                  Icon(
                    Icons.search_off_rounded,
                    color: _adminRailSelected,
                    size: 30,
                  ),
                  Text(
                    'No specimens match these filters.',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            );
          }
          return Column(
            children: [
              if (!compact)
                const _WasteDesktopRow(
                  header: true,
                  children: [
                    Text('Specimen'),
                    Text('Classification'),
                    Text('Game bins'),
                    Text('Level usage'),
                    Text('Status'),
                    Text('Actions'),
                  ],
                ),
              for (final (index, item) in items.indexed) ...[
                if (index > 0) const Divider(height: 1, color: _border),
                _wasteResultRow(library, campaign, item, compact: compact),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _wasteResultRow(
    _WasteLibrary library,
    _CampaignStore? campaign,
    _WasteItem item, {
    required bool compact,
  }) {
    final canEdit = library.canEdit && !_savingWaste;
    final usage = _wasteUsage(campaign, item.id)?.length;
    final identity = InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => _showWasteItem(item, campaign),
      child: Row(
        spacing: 10,
        children: [
          _WasteThumbnail(path: item.text('image'), size: 46),
          Expanded(
            child: _WasteCell(title: item.name, detail: item.id),
          ),
        ],
      ),
    );
    final classification = _WasteCell(
      title: item.category,
      detail: item.material,
    );
    final bins = _WasteCell(
      title: 'Catcher · ${item.catcher ? item.category : 'Ineligible'}',
      detail: 'Maze · ${item.maze ? item.material : 'Ineligible'}',
    );
    final usageCell = _WasteCell(
      title: usage == null
          ? 'Unavailable'
          : '$usage ${usage == 1 ? 'level' : 'levels'}',
      detail: item.difficulty,
    );
    final status = Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [
        _WasteStatusBadge(status: item.status),
        if (item.live && !item.active)
          const _WasteStatusBadge(status: 'Published'),
      ],
    );
    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (canEdit)
          IconButton(
            tooltip: 'Edit ${item.name}',
            icon: const Icon(Icons.edit_outlined, size: 19),
            onPressed: () => _editWasteItem(library, campaign, item: item),
          ),
        PopupMenuButton<String>(
          tooltip: 'Actions for ${item.name}',
          onSelected: (action) => _wasteAction(action, item, library, campaign),
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'Preview', child: Text('Preview')),
            const PopupMenuItem(
              value: 'Inspect usage',
              child: Text('Inspect usage'),
            ),
            if (canEdit) ...[
              const PopupMenuItem(value: 'Edit', child: Text('Edit')),
              if (!item.active)
                const PopupMenuItem(value: 'Publish', child: Text('Publish')),
              if (item.live)
                const PopupMenuItem(
                  value: 'Unpublish',
                  child: Text('Unpublish'),
                ),
              if (item.status != 'Archived')
                const PopupMenuItem(value: 'Archive', child: Text('Archive')),
            ],
          ],
        ),
      ],
    );
    if (!compact) {
      return _WasteDesktopRow(
        children: [identity, classification, bins, usageCell, status, actions],
      );
    }
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Row(
            children: [
              Expanded(child: identity),
              actions,
            ],
          ),
          Wrap(
            spacing: 16,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [classification, bins, usageCell, status],
          ),
        ],
      ),
    );
  }

  Widget _wasteItemFilters() {
    final filters = _wasteItemCatalog;
    void apply() => _update(() {
      filters.appliedSearch = _wasteSearch.text;
      filters.appliedCategory = filters.categorySelection;
      filters.appliedMaterial = filters.materialSelection;
      filters.appliedDifficulty = filters.difficultySelection;
      filters.appliedStatus = filters.statusSelection;
      filters.page = 0;
    });
    return _featureFilterPanel(
      Wrap(
        spacing: 12,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 280,
            child: TextFormField(
              key: const ValueKey('waste-item-search'),
              controller: _wasteSearch,
              onFieldSubmitted: (_) => apply(),
              decoration: _featureSearchDecoration(
                'Name, item ID, or alternative name',
              ),
            ),
          ),
          SizedBox(
            width: 164,
            child: _FeatureFilterDropdown(
              key: const ValueKey('waste-item-category-filter'),
              value: filters.categorySelection,
              items: ['All Categories', ..._wasteCategories.values],
              onChanged: (value) =>
                  _update(() => filters.categorySelection = value),
            ),
          ),
          SizedBox(
            width: 144,
            child: _FeatureFilterDropdown(
              value: filters.materialSelection,
              items: ['All Materials', ..._wasteMaterials.values],
              onChanged: (value) =>
                  _update(() => filters.materialSelection = value),
            ),
          ),
          SizedBox(
            width: 150,
            child: _FeatureFilterDropdown(
              value: filters.difficultySelection,
              items: ['All Difficulties', ..._wasteDifficulties.values],
              onChanged: (value) =>
                  _update(() => filters.difficultySelection = value),
            ),
          ),
          SizedBox(
            width: 140,
            child: _FeatureFilterDropdown(
              value: filters.statusSelection,
              items: ['All Statuses', ..._wasteStatuses],
              onChanged: (value) =>
                  _update(() => filters.statusSelection = value),
            ),
          ),
          SizedBox(width: 92, child: _featureFilterButton(apply)),
          TextButton(
            onPressed: () => _update(() {
              filters.resetFilters();
              _wasteSearch.clear();
            }),
            child: const Text('Clear filters'),
          ),
        ],
      ),
    );
  }

  List<_CampaignLevelRecord>? _wasteUsage(
    _CampaignStore? campaign,
    String id,
  ) => campaign?.levels
      .where(
        (level) =>
            level.game != _ManagedGame.quiz &&
            _campaignIds(_wasteLevelRules(level)['itemIds']).contains(id),
      )
      .toList();

  _GameJson _wasteLevelRules(_CampaignLevelRecord level) => {
    ..._gameObject(level.current['settings']),
    if (_gameService == null) ...?_gameLevelEdits[(level.game, level.id)],
  };

  Future<void> _wasteAction(
    String action,
    _WasteItem item,
    _WasteLibrary library,
    _CampaignStore? campaign,
  ) async {
    switch (action) {
      case 'Preview':
      case 'Inspect usage':
        await _showWasteItem(
          item,
          campaign,
          usageOnly: action == 'Inspect usage',
        );
      case 'Edit':
        await _editWasteItem(library, campaign, item: item);
      case 'Publish':
        await _editWasteItem(library, campaign, item: item, publish: true);
      case 'Unpublish':
      case 'Archive':
        final confirm = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('$action ${item.name}?'),
            content: const Text(
              'The item keeps its stable ID and becomes unavailable for new game assignments.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(action),
              ),
            ],
          ),
        );
        if (mounted && confirm == true) {
          final error = await _commitWasteItem(
            library,
            campaign,
            _WasteItem({
              ...item.values,
              'status': action == 'Archive' ? 'Archived' : 'Draft',
            }),
            existing: item,
            operation: action == 'Archive' ? 'archive' : 'unpublish',
            selected: _wasteUsage(
              campaign,
              item.id,
            )?.map((level) => level.id).toSet(),
          );
          if (mounted && error != null) _wasteMessage(error);
        }
    }
  }

  Future<void> _showWasteItem(
    _WasteItem item,
    _CampaignStore? campaign, {
    bool usageOnly = false,
  }) => showDialog<void>(
    context: context,
    builder: (context) {
      final usage = _wasteUsage(campaign, item.id);
      return AlertDialog(
        title: Text(usageOnly ? 'Level usage · ${item.name}' : item.name),
        content: SizedBox(
          width: 510,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                if (!usageOnly) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F7F1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Wrap(
                      spacing: 16,
                      runSpacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _WasteThumbnail(path: item.text('image'), size: 80),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 7,
                          children: [
                            SelectableText(item.id),
                            Text(
                              '${item.category} · ${item.material} · ${item.difficulty}',
                            ),
                            _WasteStatusBadge(status: item.status),
                          ],
                        ),
                      ],
                    ),
                  ),
                  for (final (label, detail) in [
                    (
                      'Alternative names',
                      _campaignIds(item.values['aliases']).join(', '),
                    ),
                    ('Description', item.text('description')),
                    ('Condition notes', item.text('notes')),
                    ('Disposal guidance', item.text('guidance')),
                    ('Educational reference', item.text('reference')),
                    ('Created', _wasteTimestamp(item.values['createdAt'])),
                    ('Last updated', _wasteTimestamp(item.values['updatedAt'])),
                    (
                      'Waste Catcher bin',
                      item.catcher ? item.category : 'Ineligible',
                    ),
                    ('Maze bin', item.maze ? item.material : 'Ineligible'),
                    (
                      'Eco Archive',
                      item.values['guide'] == true
                          ? 'Visible when published'
                          : 'Hidden',
                    ),
                  ])
                    if (detail.isNotEmpty)
                      _WasteCell(title: label, detail: detail),
                  const Divider(color: _border),
                ],
                Text(
                  usage == null
                      ? 'Level usage unavailable.'
                      : usage.isEmpty
                      ? 'This item is not assigned to campaign levels.'
                      : '${usage.length} campaign level assignments',
                ),
                for (final level in usage ?? <_CampaignLevelRecord>[])
                  Text(
                    '${level.game.nameOnMenu} · ${level.current['title']} · ${level.status}',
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
      );
    },
  );

  Widget _wasteArchive() => FutureBuilder<_WasteLibrary?>(
    future: _wasteLibrary,
    builder: (context, snapshot) {
      final items =
          snapshot.data?.published.where(
            (item) => item.values['guide'] == true,
          ) ??
          const <_WasteItem>[];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          const _AdminSurface(
            padding: EdgeInsets.all(_adminInset),
            child: _AdminPanelHeading(
              'Specimen Library',
              'Browse published specimens and educational guidance for the mobile Eco Archive.',
              icon: Icons.auto_stories_rounded,
            ),
          ),
          if (snapshot.connectionState == ConnectionState.waiting)
            const LinearProgressIndicator()
          else if (items.isEmpty)
            const Text('No published specimens are visible in the guide.')
          else
            _ArchiveContentPanel(
              key: const ValueKey('archive-specimens'),
              client: widget.supabase,
              kind: _ArchiveKind.specimen,
              items: items.toList(),
              onPreview: (item) => _showWasteItem(item, null),
            ),
        ],
      );
    },
  );
}

class _WasteDesktopRow extends StatelessWidget {
  const _WasteDesktopRow({required this.children, this.header = false});
  final List<Widget> children;
  final bool header;
  static const flex = [30, 19, 24, 13, 14];

  @override
  Widget build(BuildContext context) => Container(
    color: header ? _adminTableHeader : null,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    child: DefaultTextStyle.merge(
      style: const TextStyle(
        color: _adminRailSelected,
        fontWeight: FontWeight.w700,
      ),
      child: Row(
        spacing: 10,
        children: [
          for (final (index, weight) in flex.indexed)
            Expanded(
              flex: weight,
              child: Align(
                alignment: Alignment.centerLeft,
                child: children[index],
              ),
            ),
          SizedBox(
            width: 96,
            child: Align(
              alignment: header ? Alignment.center : Alignment.centerRight,
              child: children.last,
            ),
          ),
        ],
      ),
    ),
  );
}

class _WasteCell extends StatelessWidget {
  const _WasteCell({required this.title, required this.detail});
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 3,
    children: [
      Text(
        title,
        style: const TextStyle(color: _adminRail, fontWeight: FontWeight.w700),
      ),
      Text(
        detail,
        style: const TextStyle(
          color: Color(0xFF4E655A),
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    ],
  );
}

class _WasteStatusBadge extends StatelessWidget {
  const _WasteStatusBadge({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final tone = switch (status) {
      'Published' => _AdminTone.positive,
      'Draft' => _AdminTone.caution,
      _ => _AdminTone.neutral,
    };
    return _AdminStatus(status, tone);
  }
}

class _WasteThumbnail extends StatelessWidget {
  const _WasteThumbnail({required this.path, this.size = 42});
  final String path;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fallback = Icon(
      Icons.recycling_rounded,
      color: _muted,
      size: size * .55,
    );
    Widget onError(BuildContext context, Object error, StackTrace? trace) =>
        fallback;
    final Widget image;
    if (_isWasteUpload(path)) {
      try {
        image = Image.memory(
          base64Decode(path.substring(path.indexOf(',') + 1)),
          fit: BoxFit.contain,
          errorBuilder: onError,
        );
      } on FormatException {
        return fallback;
      }
    } else if (path.startsWith('assets/expedition/games/')) {
      image = Image.asset(path, fit: BoxFit.contain, errorBuilder: onError);
    } else if (_campaignArtworkSyntax(path)) {
      image = Image.network(path, fit: BoxFit.contain, errorBuilder: onError);
    } else {
      image = fallback;
    }
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF4ED),
        borderRadius: BorderRadius.circular(8),
      ),
      child: image,
    );
  }
}

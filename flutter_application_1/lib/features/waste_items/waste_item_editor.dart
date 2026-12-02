part of '../../main.dart';

extension _WasteEditorActions on _AdminDashboardState {
  Future<void> _addWasteFromDashboard() async {
    final library = await _wasteLibrary;
    final campaign = await (_campaignRequest ??= _loadCampaign());
    if (!mounted) return;
    if (library?.canEdit != true) {
      _wasteMessage('Editing is unavailable for this waste library.');
      return;
    }
    await _editWasteItem(library!, campaign);
  }

  Future<void> _editWasteItem(
    _WasteLibrary library,
    _CampaignStore? campaign, {
    _WasteItem? item,
    bool publish = false,
  }) => showDialog<void>(
    context: context,
    builder: (context) => _WasteItemEditor(
      database: _wasteDatabase,
      item: item,
      campaign: campaign,
      levelRules: _wasteLevelRules,
      assigned: _wasteUsage(
        campaign,
        item?.id ?? '',
      )?.map((level) => level.id).toSet(),
      publish: publish,
      onSave: (specimen, selected) => _commitWasteItem(
        library,
        campaign,
        specimen,
        existing: item,
        selected: selected,
      ),
    ),
  );

  Future<String?> _commitWasteItem(
    _WasteLibrary library,
    _CampaignStore? campaign,
    _WasteItem item, {
    required _WasteItem? existing,
    required Set<String>? selected,
    String? operation,
  }) async {
    String? rejection;
    if (!library.canEdit || _savingWaste) {
      rejection = 'The library is read-only or another change is being saved.';
    } else if (!RegExp(r'^[a-z0-9][a-z0-9_-]{0,63}$').hasMatch(item.id) ||
        (existing == null && library.items.containsKey(item.id))) {
      rejection = 'Use a unique, lowercase item ID with letters, numbers, underscores, or hyphens.';
    } else if (item.name.isEmpty) {
      rejection = 'Enter an item name.';
    }
    if (rejection != null) return rejection;

    if (item.active) {
      if (item.text('description').isEmpty || item.text('guidance').isEmpty) {
        return 'Add an educational description and disposal guidance before publishing.';
      }
      if (item.values['maze'] == true && !item.maze) {
        return 'Choose a Maze destination that matches the material and category.';
      }
      if (!await _verifyWasteImage(item.text('image'))) {
        return 'Provide a valid bundled image, verified HTTPS image, or uploaded sprite before publishing.';
      }
      if (!mounted) return 'The console was closed.';
    }

    final usage = _wasteUsage(campaign, item.id);
    final wanted =
        selected ?? _campaignIds(existing?.values['levelIds']).toSet();
    if (_wasteDatabase case final database?) {
      final action =
          operation ??
          switch (item.status) {
            'Published' => 'publish',
            'Archived' => 'archive',
            _ => 'draft',
          };
      final error = await _saveHostedWasteItem(
        database,
        item,
        existing?.values['revision'] as int?,
        action,
        wanted.toList()..sort(),
      );
      if (mounted && error == null) {
        _wasteMessage('${item.name} · ${item.status}');
      }
      return error;
    }
    final assignments = <String, List<String>>{};
    if (!item.active && usage != null && usage.isNotEmpty) {
      rejection = 'Remove this item from all assigned levels before unpublishing or archiving.';
    } else if (item.active && campaign != null && selected != null) {
      for (final level in campaign.levels) {
        if (level.game == _ManagedGame.quiz) continue;
        final rules = _wasteLevelRules(level);
        final ids = _campaignIds(rules['itemIds']);
        final includes = ids.contains(item.id);
        final requested = wanted.contains(level.id);
        if (!includes && !requested) continue;
        if (requested && !item.eligible(level.game)) {
          return '${level.title} requires a valid ${level.game.nameOnMenu} mapping.';
        }
        final next = ids.where((id) => id != item.id || requested).toList();
        if (requested && !includes) next.add(item.id);
        if (level.status == 'Published' && next.isEmpty) {
          return '${level.title} needs at least one eligible waste item.';
        }
        if (requested &&
            level.game == _ManagedGame.maze &&
            !_campaignIds(rules['materials']).contains(item.text('mazeBin'))) {
          return '${level.title} does not support the ${item.material} destination.';
        }
        if (level.game == _ManagedGame.maze && level.status == 'Published') {
          final nextMaterials = {
            for (final id in next)
              if ((id == item.id ? item : library.items[id]) case final entry?)
                if (entry.active && entry.maze) entry.text('mazeBin'),
          };
          if (!_campaignIds(rules['materials']).every(nextMaterials.contains)) {
            return '${level.title} needs an eligible item for every destination.';
          }
        }
        if (requested != includes) assignments[level.id] = next;
      }
    }
    if (rejection != null) return rejection;

    final savedItem = _WasteItem({
      ...item.values,
      'revision': ((existing?.values['revision'] as int?) ?? 0) + 1,
      'levelIds': wanted.toList()..sort(),
    });
    final saved = await _saveWaste(
      {
        'items': {
          item.id: {
            'expectedRevision': existing?.values['revision'],
            'record': savedItem.values,
          },
        },
        'levelAssignments': {
          for (final entry in assignments.entries)
            entry.key: entry.value.contains(item.id),
        },
      },
      () {
        library.items[item.id] = savedItem;
        for (final entry in assignments.entries) {
          final level = campaign!.level(entry.key)!;
          final settings = {..._wasteLevelRules(level), 'itemIds': entry.value};
          _gameLevelEdits[(level.game, level.id)] = settings;
          level.current = {...level.current, 'settings': settings};
          level.version++;
          level.history.insert(0, {
            'version': level.version,
            'status': level.status,
            'snapshot': level.current,
          });
        }
      },
    );
    if (!saved) {
      return 'The change could not be saved. Refresh the library and try again.';
    }
    if (mounted) _wasteMessage('${item.name} · ${item.status}');
    return null;
  }

  void _wasteMessage(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
}

class _WasteItemEditor extends StatefulWidget {
  const _WasteItemEditor({
    this.database,
    required this.item,
    required this.campaign,
    required this.levelRules,
    required this.assigned,
    required this.publish,
    required this.onSave,
  });
  final _WasteItem? item;
  final SupabaseClient? database;
  final _CampaignStore? campaign;
  final _GameJson Function(_CampaignLevelRecord) levelRules;
  final Set<String>? assigned;
  final bool publish;
  final Future<String?> Function(_WasteItem, Set<String>?) onSave;

  @override
  State<_WasteItemEditor> createState() => _WasteItemEditorState();
}

class _WasteItemEditorState extends State<_WasteItemEditor> {
  static const sections = ['Specimen', 'Education', 'Games and visibility'];
  static const sectionIcons = [
    Icons.inventory_2_outlined,
    Icons.menu_book_outlined,
    Icons.sports_esports_outlined,
  ];
  final _id = TextEditingController();
  late final _GameJson _draft = {
    'category': 'recyclable',
    'material': 'other',
    'difficulty': 1,
    'catcher': true,
    'maze': false,
    'guide': true,
    'status': 'Draft',
    ...?widget.item?.values,
    if (widget.publish) 'status': 'Published',
  };
  late final Set<String> _assigned =
      widget.item?.active != true && _draft['levelIds'] is List
      ? _campaignIds(_draft['levelIds']).toSet()
      : {...?widget.assigned};
  late final _image = TextEditingController(
    text: _draft['image']?.toString() ?? '',
  );
  var _section = 0;
  var _busy = false;
  String? _error;

  @override
  void dispose() {
    _id.dispose();
    _image.dispose();
    super.dispose();
  }

  Widget _text(String key, String label, {int lines = 1}) => TextFormField(
    key: ValueKey('waste-item-$key'),
    initialValue: _draft[key]?.toString() ?? '',
    onChanged: (value) {
      _draft[key] = value;
      if (key == 'name' && widget.item == null && _id.text.isEmpty) {
        setState(() {});
      }
    },
    maxLines: lines,
    decoration: InputDecoration(
      labelText: label,
      alignLabelWithHint: lines > 1,
    ),
  );

  Widget _editorGrid(List<Widget> fields) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth >= 480
          ? (constraints.maxWidth - 14) / 2
          : constraints.maxWidth;
      return Wrap(
        spacing: 14,
        runSpacing: 14,
        children: [
          for (final field in fields) SizedBox(width: width, child: field),
        ],
      );
    },
  );

  Widget _select<T>(String key, String label, Map<T, String> options) {
    final selected = options.containsKey(_draft[key]) ? _draft[key] as T : null;
    return DropdownButtonFormField<T>(
      key: ValueKey((key, selected)),
      initialValue: selected,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      items: [
        for (final entry in options.entries)
          DropdownMenuItem(value: entry.key, child: Text(entry.value)),
      ],
      onChanged: (value) => setState(() => _draft[key] = value),
    );
  }

  Future<void> _upload() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final source = await pickWasteImage(maxBytes: cosmeticSourceLimit);
      if (source == null || !mounted) return;
      final bytes = base64Decode(source.substring(source.indexOf(',') + 1));
      final info = inspectCosmeticSource(bytes);
      final sprite = await showDialog<Uint8List>(
        context: context,
        builder: (_) => WasteSpriteWorkbench(
          photo: bytes,
          info: info,
          database: widget.database,
        ),
      );
      if (mounted && sprite != null) {
        final mime = inspectCosmeticSource(sprite).mimeType;
        setState(() {
          _draft['image'] = 'data:$mime;base64,${base64Encode(sprite)}';
          _image.clear();
        });
      }
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on Exception {
      if (mounted) {
        setState(
          () => _error = 'The image could not be prepared. Try another photo.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await widget.onSave(
      _WasteItem({
        // The last hosted visibility describes the list row. The editor's
        // status describes the requested change, including draft → published.
        ...Map.of(_draft)..remove('live'),
        'id':
            widget.item?.id ??
            (_id.text.trim().isEmpty ? _suggestedId : _id.text.trim()),
        for (final key in [
          'name',
          'description',
          'notes',
          'guidance',
          'reference',
          'image',
        ])
          key: _draft[key]?.toString().trim() ?? '',
      }),
      widget.campaign == null ? null : _assigned,
    );
    if (!mounted) return;
    if (result == null) {
      Navigator.pop(context);
    } else {
      setState(() {
        _busy = false;
        _error = result;
      });
    }
  }

  String get _suggestedId => (_draft['name']?.toString() ?? '')
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: Colors.white,
    insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
    title: Text(
      widget.item == null ? 'Add Waste Item' : 'Edit ${widget.item!.name}',
      style: const TextStyle(color: _adminRail, fontWeight: FontWeight.w800),
    ),
    content: SizedBox(
      width: 620,
      child: Theme(
        data: Theme.of(context).copyWith(
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: const Color(0xFFF8FAF8),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: _border),
            ),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 15,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final (index, section) in sections.indexed)
                  ChoiceChip(
                    avatar: Icon(
                      sectionIcons[index],
                      size: 17,
                      color: _adminRailSelected,
                    ),
                    showCheckmark: false,
                    selectedColor: const Color(0xFFE0F2E6),
                    side: const BorderSide(color: _border),
                    label: Text(section),
                    selected: _section == index,
                    onSelected: _busy
                        ? null
                        : (_) => setState(() => _section = index),
                  ),
              ],
            ),
            Flexible(
              child: SingleChildScrollView(
                key: ValueKey(_section),
                padding: const EdgeInsets.only(top: 4, bottom: 4),
                child: IgnorePointer(
                  ignoring: _busy,
                  child: switch (_section) {
                    0 => _specimen(),
                    1 => _education(),
                    _ => _gameOptions(),
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    ),
    actions: [
      if (_error case final error?)
        Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              error,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ),
      if (_busy) const LinearProgressIndicator(),
      TextButton(
        onPressed: _busy ? null : () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _busy ? null : _save,
        child: Text(widget.publish ? 'Publish item' : 'Save item'),
      ),
    ],
  );

  Widget _specimen() => Column(
    spacing: 13,
    children: [
      _editorGrid([
        _text('name', 'Item name'),
        TextFormField(
          key: const ValueKey('waste-item-id'),
          controller: widget.item == null ? _id : null,
          initialValue: widget.item?.id,
          readOnly: widget.item != null,
          decoration: InputDecoration(
            labelText: 'Waste item ID',
            hintText: _suggestedId,
            helperText: widget.item == null
                ? 'Leave blank to use the suggested ID.'
                : 'Permanent item ID',
          ),
        ),
      ]),
      TextFormField(
        initialValue: _campaignIds(_draft['aliases']).join(', '),
        onChanged: (value) => _draft['aliases'] = value
            .split(',')
            .map((alias) => alias.trim())
            .where((alias) => alias.isNotEmpty)
            .toSet()
            .toList(),
        decoration: const InputDecoration(
          labelText: 'Alternative names',
          helperText: 'Separate names with commas.',
        ),
      ),
      _editorGrid([
        _select('category', 'Main category', _wasteCategories),
        _select('material', 'Material type', _wasteMaterials),
        _select('difficulty', 'Difficulty', _wasteDifficulties),
      ]),
      _PlayerSurface(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Wrap(
                spacing: 14,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _WasteThumbnail(
                    path: _draft['image']?.toString() ?? '',
                    size: 68,
                  ),
                  const Text(
                    'Item image',
                    style: TextStyle(
                      color: _adminRail,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (kIsWeb)
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _upload,
                      icon: const Icon(Icons.upload_outlined),
                      label: const Text('Prepare game sprite'),
                    ),
                ],
              ),
              if (kIsWeb)
                const Text(
                  'Preview and approve an automatic or traced cutout before saving.',
                ),
              TextField(
                controller: _image,
                onChanged: (value) => setState(() => _draft['image'] = value),
                decoration: const InputDecoration(
                  labelText: 'Item image URL or bundled asset path',
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );

  Widget _education() => Column(
    spacing: 13,
    children: [
      _text('description', 'Educational description', lines: 3),
      _text('notes', 'Condition notes', lines: 2),
      _text('guidance', 'Disposal guidance', lines: 3),
      _text('reference', 'Educational reference'),
    ],
  );

  Widget _assignmentTile(_ManagedGame game, _WasteItem item) {
    final isMaze = game == _ManagedGame.maze;
    bool canAssign(_CampaignLevelRecord level) =>
        item.eligible(game) &&
        (!isMaze ||
            _campaignIds(widget.levelRules(level)['materials'])
                .contains(item.text('mazeBin')));

    final levels = widget.campaign!.levels
        .where(
          (level) =>
              level.game == game &&
              (canAssign(level) || _assigned.contains(level.id)),
        )
        .toList();
    final String emptyMessage;
    if (item.values[isMaze ? 'maze' : 'catcher'] != true) {
      emptyMessage =
          'Turn on Available in ${game.nameOnMenu} above to assign levels.';
    } else if (isMaze && !item.maze) {
      emptyMessage =
          'In Specimen, select Biodegradable + Organic, or '
          'Recyclable + Paper, Plastic, Glass, or Metal. Then choose the same '
          'material under Maze bin.';
    } else {
      emptyMessage = isMaze
          ? 'No Maze levels have a ${item.material} destination.'
          : 'No Waste Catcher levels are available.';
    }
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text('Assign levels · ${game.nameOnMenu}'),
      children: [
        if (levels.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(emptyMessage),
          ),
        for (final level in levels)
          CheckboxListTile(
            dense: true,
            value: _assigned.contains(level.id),
            title: Text('${level.number}. ${level.title}'),
            subtitle: !canAssign(level)
                ? const Text('Incompatible assignment. Uncheck to remove.')
                : level.status == 'Published'
                ? null
                : Text(level.status),
            onChanged: (value) => setState(() {
              if (value == true) {
                _assigned.add(level.id);
              } else {
                _assigned.remove(level.id);
              }
            }),
          ),
      ],
    );
  }

  Widget _gameOptions() {
    final category = _wasteCategories[_draft['category']];
    final item = _WasteItem(_draft);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Available in Waste Catcher'),
          subtitle: Text(
            'Catcher bin · ${item.catcher ? category : 'Ineligible'}',
          ),
          value: item.catcher,
          onChanged: (value) => setState(() => _draft['catcher'] = value),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Available in Maze Waste Sorting'),
          value: _draft['maze'] == true,
          onChanged: (value) => setState(() => _draft['maze'] = value),
        ),
        if (_draft['maze'] == true)
          _select('mazeBin', 'Maze bin', {..._wasteMaterials}..remove('other')),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Show in Eco Archive'),
          value: _draft['guide'] == true,
          onChanged: (value) => setState(() => _draft['guide'] = value),
        ),
        _select('status', 'Publication status', {
          for (final value in _wasteStatuses) value: value,
        }),
        if (widget.campaign == null)
          const Text('Campaign level assignments are unavailable.')
        else
          for (final game in [_ManagedGame.catcher, _ManagedGame.maze])
            _assignmentTile(game, item),
      ],
    );
  }
}

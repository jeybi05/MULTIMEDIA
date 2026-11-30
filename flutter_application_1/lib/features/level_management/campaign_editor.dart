part of '../../main.dart';

class _CampaignEditor extends StatefulWidget {
  const _CampaignEditor({required this.store, required this.level});
  final _CampaignStore store;
  final _CampaignLevelRecord level;

  @override
  State<_CampaignEditor> createState() => _CampaignEditorState();
}

class _CampaignEditorState extends State<_CampaignEditor> {
  static const _sections = [
    'General Information',
    'Gameplay Content',
    'Gameplay Rules',
    'Progression',
    'Publication',
  ];
  late final _draft = _GameJson.of(widget.level.working);
  late final _rules = _GameJson.of(_gameObject(_draft['settings']));
  late final _requirements = _campaignIds(_draft['prerequisiteIds']).toSet();
  late final _thresholds = _gameList(_draft['starThresholds'])
      .map((row) => _GameJson.of(_gameObject(row)))
      .toList();
  int _section = 0;
  bool _validating = false;

  _GameJson _snapshot() => {
    ..._draft,
    'settings': _GameJson.of(_rules),
    'prerequisiteIds': _requirements.toList(),
    if (widget.level.game != _ManagedGame.quiz)
      'starThresholds': _thresholds.map(_GameJson.of).toList(),
  };

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Edit level · ${widget.level.id}'),
    content: SizedBox(
      width: 620,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            Wrap(
              spacing: 7,
              runSpacing: 4,
              children: [
                for (final (index, title) in _sections.indexed)
                  ChoiceChip(
                    label: Text(title),
                    selected: index == _section,
                    onSelected: (_) => setState(() => _section = index),
                  ),
              ],
            ),
            switch (_section) {
              0 => _general(),
              1 => _gameplay(true),
              2 => _gameplay(false),
              3 => _progression(),
              _ => _publication(),
            },
            if (_validating)
              const LinearProgressIndicator(semanticsLabel: 'Validating level'),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _validating ? null : () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      OutlinedButton(
        onPressed: _validating
            ? null
            : () => Navigator.of(context).pop((_snapshot(), false)),
        child: const Text('Save draft'),
      ),
      FilledButton(
        onPressed: _validating ? null : _publish,
        child: const Text('Publish'),
      ),
    ],
  );

  Widget _general() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: [
      _field(_draft, 'title', 'Level name'),
      _field(_draft, 'description', 'Description', lines: 2),
      _field(_draft, 'instructions', 'Instructions', lines: 3),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Available in Android'),
        subtitle: const Text('Applies to new runs after publication and sync.'),
        value: _draft['mobileAvailable'] != false,
        onChanged: (value) => setState(() => _draft['mobileAvailable'] = value),
      ),
      DropdownButtonFormField<String>(
        initialValue: _draft['stageId'] as String?,
        isExpanded: true,
        decoration: const InputDecoration(
          labelText: 'Stage',
          border: OutlineInputBorder(),
        ),
        items: [
          for (final stage in widget.store.stages.where(
            (stage) => stage.game == widget.level.game,
          ))
            DropdownMenuItem(value: stage.id, child: Text(stage.name)),
        ],
        onChanged: null,
      ),
      DropdownButtonFormField<String>(
        initialValue: _rules['difficulty'] as String?,
        isExpanded: true,
        decoration: const InputDecoration(
          labelText: 'Difficulty',
          border: OutlineInputBorder(),
        ),
        items: [
          for (final difficulty in {
            if (_rules['difficulty'] case final String value) value,
            ...widget.store.catalog
                .levels(widget.level.game)
                .map((level) => level.settings['difficulty'])
                .whereType<String>(),
          })
            DropdownMenuItem(value: difficulty, child: Text(difficulty)),
        ],
        onChanged: (value) => setState(() => _rules['difficulty'] = value),
      ),
    ],
  );

  Widget _gameplay(bool content) {
    final game = widget.level.game;
    final count = _gameList(
      _rules[game == _ManagedGame.quiz ? 'slots' : 'itemIds'],
    ).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        if (content) ...[
          Text(
            game == _ManagedGame.quiz
                ? '$count question slots'
                : '$count assigned waste items',
          ),
          if (game == _ManagedGame.maze)
            Text('Tested maze template: ${_rules['templateId']}'),
        ] else ...[
          Text(
            'Timer: ${_rules['seconds'] == null ? 'Untimed' : "${_rules['seconds']} s"}',
          ),
          if (_rules['lives'] != null)
            Text('Starting lives: ${_rules['lives']}'),
          Text('Correct points: ${_rules['correctPoints']}'),
          Text('Incorrect penalty: ${_rules['incorrectPenalty']}'),
        ],
        FilledButton.tonalIcon(
          onPressed: () => _editGameplay(content: content),
          icon: const Icon(Icons.tune_rounded, size: 17),
          label: Text(
            content ? 'Assign gameplay content' : 'Edit gameplay rules',
          ),
        ),
      ],
    );
  }

  Future<void> _editGameplay({required bool content}) async {
    final source = widget.store.catalog
        .levels(widget.level.game)
        .firstWhere((level) => level.id == widget.level.id);
    final stage = widget.store.stage(_draft['stageId'].toString());
    final values = await showDialog<_GameJson>(
      context: context,
      builder: (context) => _GameConfigurationDialog(
        game: widget.level.game,
        catalog: widget.store.catalog,
        values: _rules,
        level: (
          id: source.id,
          title: _draft['title'].toString(),
          stage: (stage?.values['order'] as int?) ?? source.stage,
          published: source.published,
          settings: source.settings,
        ),
        contentOnly: content,
      ),
    );
    if (!mounted || values == null) return;
    setState(() => _rules.addAll(values));
  }

  Widget _progression() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 10,
    children: [
      ExpansionTile(
        title: const Text('Required levels'),
        subtitle: const Text('Uses the built-in campaign order'),
        children: [
          for (final candidate in widget.store.levels.where(
            (row) => row.game == widget.level.game && row.id != widget.level.id,
          ))
            CheckboxListTile(
              title: Text('${candidate.number}. ${candidate.current['title']}'),
              value: _requirements.contains(candidate.id),
              onChanged: null,
            ),
        ],
      ),
      _field(_rules, 'targetScore', 'Completion target score', numeric: true),
      _field(
        _rules,
        'minimumAccuracy',
        'Completion accuracy (%)',
        numeric: true,
        decimal: widget.level.game == _ManagedGame.catcher,
      ),
      _field(_draft, 'xpReward', 'XP reward', numeric: true),
      if (widget.level.game == _ManagedGame.quiz)
        const Text(
          'Quiz stars follow the bundled mobile rules for accuracy, correct answers, and energy.',
        )
      else
        for (final (index, row) in _thresholds.indexed)
          ExpansionTile(
            title: Text('${index + 1}-star threshold'),
            childrenPadding: const EdgeInsets.only(bottom: 8),
            children: [
              _field(
                row,
                'score',
                'Minimum score',
                numeric: true,
                keyPrefix: '$index-',
              ),
              const SizedBox(height: 8),
              _field(
                row,
                'accuracy',
                'Minimum accuracy (%)',
                numeric: true,
                decimal: true,
                keyPrefix: '$index-',
              ),
              const SizedBox(height: 8),
              _field(
                row,
                'lives',
                'Remaining lives',
                numeric: true,
                keyPrefix: '$index-',
              ),
            ],
          ),
    ],
  );

  Widget _publication() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 10,
    children: [
      Text(
        '${widget.level.status} · Published revision v${widget.level.version}',
      ),
      const Text('Drafts and revisions keep the same level ID.'),
      Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          OutlinedButton(
            onPressed: () => _showCampaignPreview(
              context,
              widget.store,
              widget.level,
              _snapshot(),
            ),
            child: const Text('Preview draft'),
          ),
          OutlinedButton(
            onPressed: _validating ? null : _validate,
            child: const Text('Validate draft'),
          ),
          OutlinedButton(
            onPressed: () =>
                _showCampaignHistory(context, widget.store, widget.level),
            child: const Text('Version history'),
          ),
        ],
      ),
    ],
  );

  Future<List<String>> _check() async {
    setState(() => _validating = true);
    final errors = await _validateCampaignLevel(
      widget.store,
      widget.level,
      _snapshot(),
    );
    if (mounted) setState(() => _validating = false);
    return errors;
  }

  Future<void> _validate() async {
    final errors = await _check();
    if (mounted) await _showCampaignValidation(context, errors);
  }

  Future<void> _publish() async {
    final errors = await _check();
    if (!mounted) return;
    if (errors.isEmpty) {
      Navigator.of(context).pop((_snapshot(), true));
    } else {
      await _showCampaignValidation(context, errors);
    }
  }

  Widget _field(
    _GameJson data,
    String field,
    String label, {
    int lines = 1,
    bool numeric = false,
    bool decimal = false,
    String keyPrefix = '',
  }) {
    return TextFormField(
      key: ValueKey('campaign-field-$keyPrefix$field'),
      initialValue: data[field]?.toString() ?? '',
      maxLines: lines,
      keyboardType: numeric
          ? TextInputType.numberWithOptions(decimal: decimal)
          : lines > 1
          ? TextInputType.multiline
          : TextInputType.text,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      onChanged: (value) => data[field] = numeric
          ? (decimal ? num.tryParse(value.trim()) : int.tryParse(value.trim()))
          : value.trim(),
    );
  }
}

class _CampaignStageEditor extends StatefulWidget {
  const _CampaignStageEditor({required this.store, required this.stage});
  final _CampaignStore store;
  final _CampaignStageRecord stage;

  @override
  State<_CampaignStageEditor> createState() => _CampaignStageEditorState();
}

class _CampaignStageEditorState extends State<_CampaignStageEditor> {
  late final _values = _GameJson.of(widget.stage.values);
  late final _required = _campaignIds(_values['prerequisiteIds']).toSet();
  String? _error;
  bool _checking = false;

  @override
  Widget build(BuildContext context) {
    final earlier = widget.store.levels.where((level) {
      final stage = widget.store.stage(level.current['stageId'].toString());
      return level.game == widget.stage.game &&
          level.status == 'Published' &&
          stage != null &&
          (stage.values['order'] as int) <
              (widget.stage.values['order'] as int);
    });
    return AlertDialog(
      title: Text('Edit ${widget.stage.name}'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: [
              for (final (name, label) in [
                ('description', 'Stage description'),
                ('banner', 'Banner artwork'),
              ])
                TextFormField(
                  initialValue: _values[name]?.toString() ?? '',
                  decoration: InputDecoration(
                    labelText: label,
                    border: const OutlineInputBorder(),
                  ),
                  maxLines: name == 'description' ? 3 : 1,
                  onChanged: (value) => _values[name] = value.trim(),
                ),
              if (earlier.isNotEmpty)
                ExpansionTile(
                  title: const Text('Unlock conditions'),
                  subtitle: const Text('Uses the built-in campaign order'),
                  children: [
                    for (final level in earlier)
                      CheckboxListTile(
                        title: Text(level.current['title'].toString()),
                        value: _required.contains(level.id),
                        onChanged: null,
                      ),
                  ],
                ),
              if (_error case final message?)
                Text(
                  message,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _checking ? null : _save,
          child: const Text('Save stage'),
        ),
      ],
    );
  }

  Future<void> _save() async {
    setState(() => _checking = true);
    final valid = await _campaignArtworkAvailable(
      _values['banner']?.toString() ?? '',
    );
    if (!mounted) return;
    if (!valid) {
      setState(() {
        _checking = false;
        _error = 'Choose bundled artwork or a reachable HTTPS image.';
      });
      return;
    }
    Navigator.of(context)
        .pop({..._values, 'prerequisiteIds': _required.toList()});
  }
}

Future<void> _showCampaignValidation(
  BuildContext context,
  List<String> errors,
) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(errors.isEmpty ? 'Validation passed' : 'Publication blocked'),
      content: SingleChildScrollView(
        child: Text(
          errors.isEmpty
              ? 'This level passed the campaign checks.'
              : errors.join('\n\n'),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}

Future<void> _showCampaignPreview(
  BuildContext context,
  _CampaignStore store,
  _CampaignLevelRecord level,
  _GameJson values,
) {
  final stage = store.stage(values['stageId'].toString());
  final rules = _gameObject(values['settings']);
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(values['title'].toString()),
      content: SizedBox(
        width: 470,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              if (stage != null)
                _CampaignArt(path: stage.values['banner'].toString()),
              Text(
                '${level.game.nameOnMenu} · Level ${level.number} · ${level.id}',
              ),
              Text(values['description']?.toString() ?? ''),
              Text(values['instructions']?.toString() ?? ''),
              Text(
                '${rules['difficulty'] ?? 'Campaign difficulty'} · '
                '${values['mobileAvailable'] == false ? 'Unavailable in Android' : 'Available in Android'}',
              ),
              Text(_campaignUnlockText(store, values['prerequisiteIds'])),
              Text(
                'Target score: ${rules['targetScore']} · XP reward: ${values['xpReward']}',
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}

Future<void> _showCampaignHistory(
  BuildContext context,
  _CampaignStore store,
  _CampaignLevelRecord level, {
  Future<void> Function(_GameJson snapshot)? restore,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Version history'),
      content: SizedBox(
        width: 430,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final entry in level.history)
                ListTile(
                  title: Text(
                    'Version ${entry['version']} · ${entry['status']}',
                  ),
                  subtitle: Text(
                    _gameObject(entry['snapshot'])['title']?.toString() ??
                        level.id,
                  ),
                  trailing: restore != null && entry['status'] == 'Published' &&
                          entry['version'] is int && (entry['version'] as int) < level.version
                      ? TextButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                            unawaited(restore(entry));
                          },
                          child: const Text('Restore this version'),
                        )
                      : null,
                  onTap: entry['snapshot'] is _GameJson
                      ? () => _showCampaignPreview(
                          context,
                          store,
                          level,
                          _gameObject(entry['snapshot']),
                        )
                      : null,
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}

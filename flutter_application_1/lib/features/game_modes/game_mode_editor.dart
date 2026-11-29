part of '../../main.dart';

class _GameConfigurationDialog extends StatefulWidget {
  const _GameConfigurationDialog({
    required this.game,
    required this.catalog,
    required this.values,
    this.level,
    this.contentOnly = false,
  });

  final _ManagedGame game;
  final _GameCatalog catalog;
  final _GameJson values;
  final _GameLevelRecord? level;
  final bool contentOnly;

  @override
  State<_GameConfigurationDialog> createState() =>
      _GameConfigurationDialogState();
}

class _GameConfigurationDialogState extends State<_GameConfigurationDialog> {
  final _form = GlobalKey<FormState>();
  late final _draft = _GameJson.of(widget.values);
  late final _items = _gameList(_draft['itemIds']).whereType<String>().toSet();
  late final _slots = _gameList(_draft['slots'])
      .map((value) => _GameJson.of(_gameObject(value)))
      .toList();
  late final _combo = _GameJson.of(_gameObject(_draft['comboMultipliers']));
  String? _error;

  _ManagedGame get _game => widget.game;
  _GameCatalog get _catalog => widget.catalog;
  _GameLevelRecord? get _template => _catalog
      .levels(_ManagedGame.maze)
      .where((level) => level.id == _draft['templateId'])
      .firstOrNull;

  @override
  Widget build(BuildContext context) {
    final general = widget.level == null;
    return AlertDialog(
      title: Text(
        general ? 'Edit game information' : 'Configure ${widget.level!.title}',
      ),
      content: SizedBox(
        width: 570,
        child: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                if (general)
                  ..._generalFields()
                else if (widget.contentOnly)
                  ..._contentFields()
                else
                  ..._levelFields(),
                if (_error case final message?)
                  Text(
                    message,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save changes')),
      ],
    );
  }

  List<Widget> _contentFields() => [
    if (_game == _ManagedGame.maze)
      _select(
        'templateId',
        'Tested maze template',
        {
          for (final level in _catalog.levels(_ManagedGame.maze))
            level.id: level.title,
        },
        onChanged: (_) {
          _items
            ..clear()
            ..addAll(
              _gameList(_template?.settings['itemIds']).whereType<String>(),
            );
        },
      ),
    if (_game == _ManagedGame.quiz) _quizSlots() else _itemPool(),
  ];

  List<Widget> _generalFields() => [
    _text('title', 'Game title'),
    _text('description', 'Description', multiline: true),
    _text('instructions', 'Instructions', multiline: true),
    _text('thumbnail', 'Thumbnail artwork', artwork: true),
    _text('banner', 'Banner artwork', artwork: true),
    _text(
      'learningObjectives',
      'Learning objectives',
      multiline: true,
      initial: _gameList(_draft['learningObjectives']).join('\n'),
    ),
    _number('displayOrder', 'Display order', minimum: 1),
    _switch('available', 'Available for new sessions'),
    _text(
      'maintenanceMessage',
      'Maintenance message',
      multiline: true,
      requiredField: false,
    ),
  ];

  List<Widget> _levelFields() {
    final difficulties = {
      for (final level in _catalog.levels(_game))
        if (level.settings['difficulty'] case final String value) value: value,
    };
    return [
      if (_game != _ManagedGame.catcher)
        _select('difficulty', 'Difficulty', difficulties),
      if (_game == _ManagedGame.maze) ...[
        _select(
          'templateId',
          'Tested maze template',
          {
            for (final level in _catalog.levels(_ManagedGame.maze))
              level.id: level.title,
          },
          onChanged: (value) {
            final template = _template;
            _items
              ..clear()
              ..addAll(
                _gameList(template?.settings['itemIds']).whereType<String>(),
              );
          },
        ),
        _select('theme', 'Theme assets', _catalog.themes),
        _number('requiredMatches', 'Required matches', minimum: 1),
      ],
      if (_game == _ManagedGame.quiz) ...[
        _switch('showExplanations', 'Show answer explanations'),
        _switch('allowReview', 'Allow post-round review'),
        _number('minimumCorrect', 'Minimum correct answers', minimum: 1),
      ],
      _number(
        'seconds',
        'Timer (seconds)',
        minimum: 1,
        optional: _game == _ManagedGame.quiz,
      ),
      if (_game == _ManagedGame.catcher) ...[
        _number('lives', 'Starting lives', minimum: 1),
        _number(
          'fallingSpeed',
          'Falling speed (board heights per second)',
          minimum: 0.001,
          decimal: true,
        ),
        _number('spawnIntervalMs', 'Spawn interval (ms)', minimum: 1),
        _number('minimumProcessed', 'Minimum processed items', minimum: 1),
      ],
      _number('correctPoints', 'Correct classification points', minimum: 1),
      _number(
        'incorrectPenalty',
        _game == _ManagedGame.maze
            ? 'Incorrect destination penalty'
            : 'Incorrect answer penalty',
      ),
      if (_game == _ManagedGame.catcher)
        _number('missedPenalty', 'Missed item penalty'),
      _number('targetScore', 'Target score'),
      _number(
        'minimumAccuracy',
        'Minimum accuracy (%)',
        maximum: 100,
        decimal: _game == _ManagedGame.catcher,
      ),
      if (_game == _ManagedGame.catcher) ...[
        const Text(
          'Combo multipliers',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        for (final threshold in ['3', '5', '10'])
          _number(
            threshold,
            'Multiplier at $threshold correct',
            minimum: 1,
            decimal: true,
            optional: true,
            source: _combo,
          ),
      ],
      if (_game == _ManagedGame.quiz) _quizSlots() else _itemPool(),
    ];
  }

  Widget _text(
    String key,
    String label, {
    bool multiline = false,
    bool artwork = false,
    bool requiredField = true,
    String? initial,
  }) => TextFormField(
    key: ValueKey('mode-info-$key'),
    initialValue: initial ?? _draft[key]?.toString() ?? '',
    maxLines: multiline ? 3 : 1,
    decoration: InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
    ),
    onChanged: (value) => _draft[key] = value.trim(),
    validator: (raw) {
      final value = raw?.trim() ?? '';
      if (requiredField && value.isEmpty) return 'Enter $label.';
      if (artwork && !_gameArtworkAllowed(value)) {
        return 'Use bundled artwork or an HTTPS image URL.';
      }
      return null;
    },
  );

  Widget _number(
    String key,
    String label, {
    num minimum = 0,
    num? maximum,
    bool decimal = false,
    bool optional = false,
    _GameJson? source,
  }) {
    final target = source ?? _draft;
    num? parse(String value) =>
        decimal ? double.tryParse(value) : int.tryParse(value);
    return TextFormField(
      key: ValueKey('mode-rule-$label'),
      initialValue: target[key]?.toString() ?? '',
      keyboardType: TextInputType.numberWithOptions(decimal: decimal),
      decoration: InputDecoration(
        labelText: label,
        hintText: optional
            ? (_game == _ManagedGame.quiz ? 'Untimed' : 'Off')
            : null,
        border: const OutlineInputBorder(),
      ),
      onChanged: (value) => target[key] = parse(value.trim()),
      validator: (raw) {
        final value = raw?.trim() ?? '';
        if (optional && value.isEmpty) return null;
        final parsed = parse(value);
        if (parsed == null ||
            !parsed.isFinite ||
            parsed < minimum ||
            (maximum != null && parsed > maximum)) {
          return maximum == null
              ? 'Enter a value of at least $minimum.'
              : 'Enter a value from $minimum to $maximum.';
        }
        return null;
      },
    );
  }

  Widget _switch(String key, String label) => SwitchListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(label),
    value: _draft[key] == true,
    onChanged: (value) => setState(() => _draft[key] = value),
  );

  Widget _select(
    String key,
    String label,
    _GameJson options, {
    ValueChanged<String>? onChanged,
  }) {
    final current = _draft[key];
    return DropdownButtonFormField<String>(
      initialValue: current is String && options.containsKey(current)
          ? current
          : null,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      isExpanded: true,
      items: [
        for (final option in options.entries)
          DropdownMenuItem(
            value: option.key,
            child: Text(option.value.toString()),
          ),
      ],
      validator: (value) => value == null ? 'Choose $label.' : null,
      onChanged: (value) {
        if (value == null) return;
        setState(() {
          _draft[key] = value;
          onChanged?.call(value);
        });
      },
    );
  }

  Iterable<_GameJson> _eligibleItems() {
    final items = _catalog.itemsFor(_game);
    if (_game != _ManagedGame.maze) return items;
    final materials = _gameList(_template?.settings['materials']).toSet();
    return items.where((item) => materials.contains(item['material']));
  }

  Widget _itemPool() {
    final items = _eligibleItems().toList();
    return ExpansionTile(
      title: Text(
        _game == _ManagedGame.maze ? 'Assigned waste items' : 'Waste item pool',
      ),
      subtitle: Text('${_items.length} selected'),
      children: [
        for (final item in items)
          if (item case {'id': final String id, 'label': final String label})
            CheckboxListTile(
              title: Text(label),
              value: _items.contains(id),
              onChanged: (selected) => setState(() {
                if (selected == true) {
                  _items.add(id);
                } else {
                  _items.remove(id);
                }
              }),
            ),
      ],
    );
  }

  Widget _quizSlots() {
    return ExpansionTile(
      title: const Text('Question selection and order'),
      subtitle: Text('${_slots.length} questions per round'),
      children: [
        for (final (index, slot) in _slots.indexed)
          Padding(
            key: ObjectKey(slot),
            padding: const EdgeInsets.only(bottom: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<String>(
                  key: ValueKey('quiz-slot-format-$index'),
                  initialValue: _catalog.formats.containsKey(slot['kind'])
                      ? slot['kind'] as String
                      : null,
                  decoration: InputDecoration(
                    labelText: 'Question ${index + 1} format',
                  ),
                  isExpanded: true,
                  items: [
                    for (final format in _catalog.formats.entries)
                      DropdownMenuItem(
                        value: format.key,
                        child: Text(format.value.toString()),
                      ),
                  ],
                  validator: (value) =>
                      value == null ? 'Choose a supported format.' : null,
                  onChanged: (value) => setState(() {
                    slot['kind'] = value;
                    slot.remove('topic');
                    slot.remove('tag');
                  }),
                ),
                _slotFilter(slot, 'topic', 'Any topic'),
                _slotFilter(slot, 'tag', 'Any selection tag'),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    IconButton(
                      tooltip: 'Move question up',
                      onPressed: index == 0
                          ? null
                          : () => setState(
                              () => _slots.insert(
                                index - 1,
                                _slots.removeAt(index),
                              ),
                            ),
                      icon: const Icon(Icons.arrow_upward_rounded),
                    ),
                    IconButton(
                      tooltip: 'Move question down',
                      onPressed: index + 1 == _slots.length
                          ? null
                          : () => setState(
                              () => _slots.insert(
                                index + 1,
                                _slots.removeAt(index),
                              ),
                            ),
                      icon: const Icon(Icons.arrow_downward_rounded),
                    ),
                    IconButton(
                      tooltip: 'Remove question',
                      onPressed: _slots.length == 1
                          ? null
                          : () => setState(() => _slots.removeAt(index)),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ],
            ),
          ),
        TextButton.icon(
          onPressed: _slots.length >= _catalog.questions.length
              ? null
              : () => setState(
                  () => _slots.add({'kind': _catalog.formats.keys.first}),
                ),
          icon: const Icon(Icons.add_rounded),
          label: const Text('Add question slot'),
        ),
      ],
    );
  }

  Widget _slotFilter(_GameJson slot, String key, String defaultLabel) {
    final stage = widget.level!.stage;
    final eligible = _catalog.questions.where(
      (question) =>
          _quizAssigned(question, widget.level!.id) &&
          _slotMatchesQuestion(
            {'kind': slot['kind'], if (key == 'tag') 'topic': slot['topic']},
            question,
            stage,
          ),
    );
    final available = eligible
        .map((question) => question[key])
        .whereType<String>()
        .toSet();
    final selected = slot[key];
    return DropdownButtonFormField<String>(
      key: ValueKey((key, slot['kind'], key == 'tag' ? slot['topic'] : null)),
      initialValue: available.contains(selected) ? selected as String : '',
      isExpanded: true,
      items: [
        DropdownMenuItem(value: '', child: Text(defaultLabel)),
        for (final value in available)
          DropdownMenuItem(
            value: value,
            child: Text(
              key == 'topic'
                  ? (_catalog.topics[value] ?? value).toString()
                  : value,
            ),
          ),
      ],
      onChanged: (value) => setState(() {
        slot[key] = value == '' ? null : value;
        if (key == 'topic') slot.remove('tag');
      }),
    );
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    String? error;
    if (widget.level == null) {
      if (_draft['learningObjectives'] case final String objectives) {
        _draft['learningObjectives'] = objectives
            .split('\n')
            .map((line) => line.trim())
            .where((line) => line.isNotEmpty)
            .toList();
      }
    } else if (_game == _ManagedGame.quiz) {
      final correct = _draft['minimumCorrect'] as int;
      final points = _draft['correctPoints'] as int;
      if (_slots.isEmpty ||
          correct > _slots.length ||
          (_draft['targetScore'] as int) > _slots.length * points) {
        error =
            'Completion requirements must fit the number of question slots.';
      } else if (!_hasEligibleQuizQuestions(
        _catalog,
        _slots,
        widget.level!.stage,
        levelId: widget.level!.id,
      )) {
        error = 'The mobile question bank has too few distinct eligible questions for these slots.';
      }
      _draft['slots'] = _slots;
    } else {
      final chosen = _eligibleItems()
          .where((item) => _items.contains(item['id']))
          .toList();
      if (chosen.isEmpty) {
        error = 'Select at least one waste item.';
      } else if (_game == _ManagedGame.maze) {
        final materials = _gameList(_template?.settings['materials']).toSet();
        if (materials
            .difference(chosen.map((item) => item['material']).toSet())
            .isNotEmpty) {
          error =
              'Select an item for every destination in the tested template.';
        }
        _draft['materials'] = materials.toList();
      }
      _draft['itemIds'] = chosen.map((item) => item['id']).toList();
      if (_game == _ManagedGame.catcher) {
        _draft['comboMultipliers'] = _GameJson.of(_combo)
          ..removeWhere((key, value) => value == null);
      }
    }
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).pop(_draft);
  }
}

bool _gameArtworkAllowed(String value) {
  const local = {
    'assets/expedition/games/catcher.jpg',
    'assets/expedition/games/maze.jpg',
    'assets/expedition/games/quiz.jpg',
  };
  final url = Uri.tryParse(value);
  return local.contains(value) ||
      (url != null &&
          url.scheme == 'https' &&
          url.host.isNotEmpty &&
          url.userInfo.isEmpty);
}

bool _slotMatchesQuestion(_GameJson slot, _GameJson question, int stage) {
  return question['kind'] == slot['kind'] &&
      (slot['topic'] == null || question['topic'] == slot['topic']) &&
      (slot['tag'] == null || question['tag'] == slot['tag']) &&
      (stage >= 2 ||
          question['kind'] == 'sequence' ||
          (question['difficulty'] as int? ?? 1) <= 2);
}

bool _hasEligibleQuizQuestions(
  _GameCatalog catalog,
  List<_GameJson> slots,
  int stage, {
  String? levelId,
  List<_GameJson>? eligibleQuestions,
}) {
  final questions = eligibleQuestions ?? catalog.questions;
  final occupied = <int, int>{};
  bool assign(int slotIndex, Set<int> visited) {
    for (final (index, question) in questions.indexed) {
      if ((levelId != null && !_quizAssigned(question, levelId)) ||
          !_slotMatchesQuestion(slots[slotIndex], question, stage) ||
          !visited.add(index)) {
        continue;
      }
      final previous = occupied[index];
      if (previous == null || assign(previous, visited)) {
        occupied[index] = slotIndex;
        return true;
      }
    }
    return false;
  }

  return slots.indexed.every((entry) => assign(entry.$1, {}));
}

bool _quizAssigned(_GameJson question, String levelId) =>
    question['levelIds'] == null ||
    _campaignIds(question['levelIds']).contains(levelId);

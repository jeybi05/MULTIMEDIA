part of '../../main.dart';

class _QuizQuestionEditor extends StatefulWidget {
  const _QuizQuestionEditor({
    required this.initial,
    required this.existing,
    required this.campaign,
    required this.waste,
    required this.onSave,
    required this.initialTab,
    this.database,
  });
  final _GameJson initial;
  final bool existing;
  final _CampaignStore? campaign;
  final _WasteLibrary? waste;
  final int initialTab;
  final Future<String?> Function(_GameJson, _EducationArtwork?) onSave;
  final SupabaseClient? database;

  @override
  State<_QuizQuestionEditor> createState() => _QuizQuestionEditorState();
}

class _QuizQuestionEditorState extends State<_QuizQuestionEditor> {
  late final _GameJson _draft = {
    'kind': 'truth',
    'topic': 'sorting',
    'difficulty': 1,
    'status': 'Draft',
    ...widget.initial,
  };
  late final initialTask = _gameObject(_draft['task']);
  late List<_GameJson> _choices = _quizOptions(initialTask['options'])
      .map((entry) => {...entry})
      .toList();
  late List<_GameJson> _steps = _orderedSteps();
  late _GameJson _matches = {..._gameObject(initialTask['answers'])};
  late String? _answer = initialTask['answer'] as String?;
  late bool _materials =
      initialTask['materials'] == true ||
      (_kind == 'material' &&
          _choices.any((option) => _mazeMaterials.containsKey(option['id'])));
  late bool _limitLevels = _draft['levelIds'] != null;
  late final _levels = _campaignIds(_draft['levelIds']).toSet();
  var _serial = 0;
  late var _tab = widget.initialTab;
  var _busy = false;
  String? _error;
  _EducationArtwork? _artwork;
  String get _kind => _quizText(_draft, 'kind');
  Map<String, _WasteItem> get _specimens => widget.waste?.items ?? const {};
  static final _mazeMaterials = Map.of(_wasteMaterials)..remove('other');
  Map<String, String> get _destinations =>
      _materials ? _mazeMaterials : _wasteCategories;

  List<_GameJson> _orderedSteps() {
    final steps = _quizOptions(initialTask['steps']);
    final order = _campaignIds(
      _gameList(initialTask['acceptedOrders']).firstOrNull,
    );
    final byId = {
      for (final step in steps) step['id']: {...step},
    };
    return [
      for (final id in order)
        if (byId.containsKey(id)) byId.remove(id)!,
      ...byId.values,
    ];
  }

  Widget _field(
    String key,
    String label, {
    int lines = 1,
    bool readOnly = false,
  }) => TextFormField(
    key: ValueKey('quiz-question-$key'),
    initialValue: _quizText(_draft, key),
    readOnly: readOnly,
    maxLines: lines,
    onChanged: (value) => _draft[key] = value,
    decoration: InputDecoration(
      labelText: label,
      alignLabelWithHint: lines > 1,
    ),
  );

  Widget _select<T>(
    String label,
    T? value,
    Map<T, String> values,
    ValueChanged<T?> change, {
    Key? key,
  }) => DropdownButtonFormField<T>(
    key: key ?? ValueKey((label, value)),
    initialValue: values.containsKey(value) ? value : null,
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: [
      for (final entry in values.entries)
        DropdownMenuItem(
          value: entry.key,
          child: Text(entry.value, overflow: TextOverflow.ellipsis),
        ),
    ],
    onChanged: change,
  );

  void _changeFormat(String? value) {
    if (value == null || value == _kind) return;
    setState(() {
      _draft['kind'] = value;
      _draft.remove('tag');
      if (value != 'visual' && value != 'material') _draft.remove('itemId');
      _choices = [];
      _steps = [];
      _matches = {};
      _answer = null;
      _materials = value == 'material';
    });
  }

  List<_GameJson> _cleanOptions(List<_GameJson> values) => [
    for (final value in values)
      if (_quizText(value, 'label').trim().isNotEmpty)
        {...value, 'label': _quizText(value, 'label').trim()},
  ];

  _GameJson _task() {
    final destinations = [
      for (final entry in _destinations.entries)
        {'id': entry.key, 'label': entry.value},
    ];
    final specimen = _specimens[_draft['itemId']];
    if (_kind == 'material') {
      return {
        'options': destinations,
        'answer': specimen?.text(_materials ? 'material' : 'category'),
      };
    }
    if (_kind == 'matching') {
      return {
        'options': destinations,
        'answers': _matches,
        'materials': _materials,
      };
    }
    if (_kind == 'sequence') {
      final steps = _cleanOptions(_steps);
      final order = steps.map((step) => step['id']).toList();
      return {
        'steps': steps,
        'acceptedOrders': [
          order,
          for (final previous in _gameList(
            initialTask['acceptedOrders'],
          ).skip(1).map(_gameList))
            if (previous.length == order.length &&
                previous.toSet().containsAll(order))
              previous,
        ],
      };
    }
    return {
      'options': _kind == 'truth' ? _quizBoolChoices : _cleanOptions(_choices),
      'answer': _answer,
    };
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final prompt = _quizText(_draft, 'prompt').trim();
    final enteredId = _quizText(_draft, 'id').trim();
    final slug = prompt
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    final task = _task();
    final specimen = _specimens[_draft['itemId']];
    final error = await widget.onSave({
      ..._draft,
      'id': enteredId.isEmpty
          ? (slug.length > 80 ? slug.substring(0, 80) : slug)
          : enteredId,
      'prompt': prompt,
      'task': task,
      for (final key in ['explanation', 'reference', 'image'])
        key: _quizText(_draft, key).trim(),
      'itemId': _draft['itemId'],
      'tag': _kind == 'material'
          ? task['answer']
          : _kind == 'visual' &&
                specimen != null &&
                task['answer'] == specimen.text('category')
          ? task['answer']
          : _draft['tag'],
      'levelIds': _limitLevels ? (_levels.toList()..sort()) : null,
    }, _artwork);
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context);
    } else {
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
    title: Text(
      widget.existing ? 'Edit Question' : 'Add Question',
      style: const TextStyle(color: _adminRail, fontWeight: FontWeight.w800),
    ),
    content: SizedBox(
      width: 650,
      child: Theme(
        data: Theme.of(context).copyWith(
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: const Color(0xFFF7FAF8),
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
          spacing: 12,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final (i, title) in [
                  'Question',
                  'Answer key',
                  'Levels and publication',
                ].indexed)
                  ChoiceChip(
                    label: Text(title),
                    selected: _tab == i,
                    selectedColor: const Color(0xFFE0F2E6),
                    onSelected: _busy ? null : (_) => setState(() => _tab = i),
                  ),
              ],
            ),
            Flexible(
              child: SingleChildScrollView(
                key: ValueKey(_tab),
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: IgnorePointer(
                  ignoring: _busy,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 14,
                    children: switch (_tab) {
                      0 => _questionFields(),
                      1 => _answerFields(),
                      _ => _levelFields(),
                    },
                  ),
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
          child: Text(
            error,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      if (_busy) const LinearProgressIndicator(),
      TextButton(
        onPressed: _busy ? null : () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _busy ? null : _submit,
        child: Text(
          _draft['status'] == 'Published'
              ? 'Save published question'
              : 'Save question',
        ),
      ),
    ],
  );

  List<Widget> _questionFields() => [
    _select(
      'Question format',
      _kind,
      _quizFormats,
      _changeFormat,
      key: const ValueKey('quiz-question-format'),
    ),
    _field(
      'prompt',
      _kind == 'truth'
          ? 'Statement'
          : _kind == 'scenario'
          ? 'Scenario and question'
          : 'Question prompt',
      lines: 3,
    ),
    _field(
      'id',
      widget.existing ? 'Permanent question ID' : 'Question ID (optional)',
      readOnly: widget.existing,
    ),
    _select(
      'Topic',
      _draft['topic'] as String?,
      _quizTopics,
      (value) => setState(() => _draft['topic'] = value),
    ),
    _select(
      'Difficulty',
      _draft['difficulty'] as int?,
      _wasteDifficulties,
      (value) => setState(() => _draft['difficulty'] = value),
    ),
    if (widget.database case final database?)
      _EducationArtworkField(
        client: database,
        role: _EducationArtworkRole.question,
        current: _quizText(_draft, 'image'),
        staged: _artwork,
        enabled: !_busy,
        onChange: (artwork) => setState(() => _artwork = artwork),
      ),
    if (_artwork == null) _field('image', 'Image URL or bundled asset path'),
    _field('explanation', 'Answer explanation', lines: 2),
    _field('reference', 'Educational reference'),
  ];

  Widget _specimenPicker(
    String label,
    String? value,
    ValueChanged<String?> onChanged, {
    Set<String> exclude = const {},
  }) => _select(label, value, {
    for (final specimen in _specimens.values)
      if ((specimen.active && !exclude.contains(specimen.id)) ||
          specimen.id == value)
        specimen.id: specimen.name,
  }, onChanged);

  List<Widget> _answerFields() => switch (_kind) {
    'truth' => [
      _select('Correct answer', _answer, const {
        'true': 'True',
        'false': 'False',
      }, (value) => setState(() => _answer = value)),
    ],
    'material' => [
      _specimenPicker(
        'Waste specimen',
        _draft['itemId'] as String?,
        (value) => setState(() => _draft['itemId'] = value),
      ),
      _destinationMode(),
      Text(
        'Correct answer · ${_destinations[_task()['answer']] ?? 'Choose a specimen with a supported destination'}',
      ),
      Text('Player choices · ${_destinations.values.join(', ')}'),
    ],
    'matching' => [_destinationMode(), _matchingFields()],
    'sequence' => [
      const Text('Arrange the steps from first to last.'),
      _optionRows(_steps, 'Step', reorder: true),
    ],
    _ => [
      if (_kind == 'visual')
        _specimenPicker(
          'Waste specimen (optional)',
          _draft['itemId'] as String?,
          (value) => setState(() => _draft['itemId'] = value),
        ),
      if (_kind == 'visual' && _draft['itemId'] != null)
        TextButton(
          onPressed: () => setState(() => _draft.remove('itemId')),
          child: const Text('Clear specimen'),
        ),
      _optionRows(_choices, _kind == 'scenario' ? 'Response' : 'Choice'),
      _select('Correct answer', _answer, {
        for (final entry in _cleanOptions(_choices))
          _quizText(entry, 'id'): _quizText(entry, 'label'),
      }, (value) => setState(() => _answer = value)),
    ],
  };

  Widget _destinationMode() => _select(
    'Answer choices',
    _materials ? 'materials' : 'categories',
    const {'materials': 'Materials', 'categories': 'Waste categories'},
    (value) => setState(() {
      _materials = value == 'materials';
      _matches = {for (final id in _matches.keys) id: null};
    }),
  );

  Widget _matchingFields() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: [
      for (final (index, entry) in _matches.entries.indexed)
        _PlayerSurface(
          key: ValueKey(entry.key),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              spacing: 10,
              children: [
                _specimenPicker('Specimen ${index + 1}', entry.key, (value) {
                  if (value != null) {
                    setState(() {
                      _matches = {
                        for (final pair in _matches.entries)
                          if (pair.key == entry.key)
                            value: null
                          else
                            pair.key: pair.value,
                      };
                    });
                  }
                }, exclude: _matches.keys.toSet()),
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: _select(
                        'Matching destination',
                        entry.value as String?,
                        _destinations,
                        (value) => setState(() => _matches[entry.key] = value),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Remove match',
                      onPressed: () =>
                          setState(() => _matches.remove(entry.key)),
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      OutlinedButton.icon(
        onPressed: () {
          final next = _specimens.values
              .where((item) => item.active && !_matches.containsKey(item.id))
              .firstOrNull;
          if (next != null) setState(() => _matches[next.id] = null);
        },
        icon: const Icon(Icons.add),
        label: const Text('Add match'),
      ),
    ],
  );

  Widget _optionRows(
    List<_GameJson> entries,
    String noun, {
    bool reorder = false,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 10,
    children: [
      for (final (index, entry) in entries.indexed)
        Row(
          key: ValueKey(entry['id']),
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: TextFormField(
                initialValue: _quizText(entry, 'label'),
                decoration: InputDecoration(labelText: '$noun ${index + 1}'),
                onChanged: (value) => setState(() => entry['label'] = value),
              ),
            ),
            if (reorder) ...[
              IconButton(
                tooltip: 'Move step up',
                onPressed: index == 0
                    ? null
                    : () => setState(() {
                        entries.insert(index - 1, entries.removeAt(index));
                      }),
                icon: const Icon(Icons.arrow_upward),
              ),
              IconButton(
                tooltip: 'Move step down',
                onPressed: index + 1 == entries.length
                    ? null
                    : () => setState(() {
                        entries.insert(index + 1, entries.removeAt(index));
                      }),
                icon: const Icon(Icons.arrow_downward),
              ),
            ],
            IconButton(
              tooltip: 'Remove ${noun.toLowerCase()}',
              onPressed: () => setState(() => entries.remove(entry)),
              icon: const Icon(Icons.remove_circle_outline),
            ),
          ],
        ),
      OutlinedButton.icon(
        onPressed: () => setState(() {
          String id;
          do {
            id = 'custom-${++_serial}';
          } while (entries.any((entry) => entry['id'] == id));
          entries.add({'id': id, 'label': ''});
        }),
        icon: const Icon(Icons.add),
        label: Text('Add ${noun.toLowerCase()}'),
      ),
    ],
  );

  List<Widget> _levelFields() => [
    _select('Publication status', _draft['status'] as String?, {
      for (final value in _wasteStatuses) value: value,
    }, (value) => setState(() => _draft['status'] = value)),
    if (widget.campaign == null)
      const Text('Campaign levels are unavailable.')
    else ...[
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Restrict to selected levels'),
        subtitle: const Text(
          'Otherwise, compatible quiz slots may use this question.',
        ),
        value: _limitLevels,
        onChanged: (value) => setState(() => _limitLevels = value),
      ),
      if (_limitLevels)
        for (final level in widget.campaign!.levels.where(
          (level) => level.game == _ManagedGame.quiz,
        ))
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text('${level.number}. ${level.title}'),
            value: _levels.contains(level.id),
            onChanged: (value) => setState(() {
              if (value == true) {
                _levels.add(level.id);
              } else {
                _levels.remove(level.id);
              }
            }),
          ),
    ],
  ];
}

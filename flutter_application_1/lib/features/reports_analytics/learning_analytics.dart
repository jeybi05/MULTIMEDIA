part of '../../main.dart';

const _learningCategories = {
  'biodegradable': 'Biodegradable',
  'recyclable': 'Recyclable',
  'residual': 'Residual',
  'special': 'Special Waste',
};
const _learningMaterials = {
  'organic': 'Organic',
  'paper': 'Paper',
  'plastic': 'Plastic',
  'glass': 'Glass',
  'metal': 'Metal',
  'other': 'Other',
};
const _learningRules = {
  'category': 'Category practice',
  'specimen': 'Specimen review',
  'article': 'Archive article',
  'quiz': 'Targeted Eco Quiz',
  'level': 'Campaign level replay',
};

List<_GameJson> _learningRows(Object? data) =>
    data is List ? data.map(_gameObject).toList() : const [];

String _learningLabel(Object? value) {
  final id = value?.toString() ?? '';
  return _learningCategories[id] ??
      _learningMaterials[id] ??
      switch (id) {
        'catcher' => 'Waste Catcher',
        'maze' => 'Maze Waste Sorting',
        'quiz' => 'Eco Quiz',
        _ => id,
      };
}

Future<_GameJson> _learningRequest(
  SupabaseClient client,
  String rpc, [
  _GameJson params = const {},
]) async =>
    (await client.rpc(rpc, params: params).timeout(const Duration(seconds: 20)))
        as _GameJson;

class _LearningWorkspace extends StatefulWidget {
  const _LearningWorkspace({
    super.key,
    required this.client,
    required this.openSection,
    required this.openArchive,
  });

  final SupabaseClient client;
  final ValueChanged<String> openSection;
  final VoidCallback openArchive;

  @override
  State<_LearningWorkspace> createState() => _LearningWorkspaceState();
}

class _LearningWorkspaceState extends State<_LearningWorkspace> {
  String _tab = 'Overview';
  String? _subject;

  @override
  Widget build(BuildContext context) => Column(
    spacing: 14,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _ReportNavigation(section: 'Learning Reports', open: widget.openSection),
      const _ReportingHero(
        title: 'Learning Analytics',
        description: 'Track classification mastery and guide the next practice activity.',
        economy: false,
        mascotAsset: 'assets/expedition/games/mascot-scientist.png',
      ),
      _ReportControlGroup(
        children: [
          for (final tab in [
            'Overview',
            'Evidence reports',
            'Recommendation policy',
          ])
            _AdminTabChip(
              identifier: 'learning-$tab',
              chipKey: ValueKey('learning-$tab'),
              label: tab,
              selected: _tab == tab,
              secondary: true,
              onSelected: () => setState(() => _tab = tab),
            ),
        ],
      ),
      switch (_tab) {
        'Evidence reports' => _LiveReports(
          client: widget.client,
          section: 'Learning Reports',
          openSection: widget.openSection,
          openArchive: widget.openArchive,
          embedded: true,
        ),
        'Recommendation policy' => _LearningPolicyEditor(
          client: widget.client,
          initialSubject: _subject,
        ),
        _ => _LearningOverview(
          client: widget.client,
          onReview: (id) => setState(() {
            _subject = id;
            _tab = 'Recommendation policy';
          }),
        ),
      },
    ],
  );
}

class _LearningOverview extends StatefulWidget {
  const _LearningOverview({required this.client, required this.onReview});
  final SupabaseClient client;
  final ValueChanged<String> onReview;

  @override
  State<_LearningOverview> createState() => _LearningOverviewState();
}

class _LearningOverviewState extends State<_LearningOverview> {
  final _player = TextEditingController();
  DateTimeRange? _range;
  String? _game, _level, _category, _material;
  _GameJson _applied = const {};
  late Future<_GameJson> _report = _request();
  late Future<List<_GameJson>> _levels = _loadLevels();

  Future<List<_GameJson>> _loadLevels() async => _learningRows(
    await widget.client
        .rpc('ecosort_admin_report_levels')
        .timeout(const Duration(seconds: 15)),
  );

  Future<_GameJson> _request() => _learningRequest(
    widget.client,
    'ecosort_learning_admin_report',
    {'filters': _applied},
  );

  void _apply() => setState(() {
    _applied = {
      if (_range case final range?) ...{
        'from': _dashboardDate(range.start),
        'to': _dashboardDate(range.end),
      },
      if (_player.text.trim().isNotEmpty) 'player': _player.text.trim(),
      'game': ?_game,
      'level': ?_level,
      'category': ?_category,
      'material': ?_material,
    };
    _report = _request();
  });

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    spacing: 14,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _AdminSurface(
        raised: true,
        padding: const EdgeInsets.all(14),
        child: Wrap(
          spacing: 10,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            OutlinedButton.icon(
              icon: const Icon(Icons.date_range_outlined),
              label: Text(switch (_range) {
                final range? =>
                  '${_dashboardDate(range.start)} – ${_dashboardDate(range.end)}',
                _ => 'Date range · All time',
              }),
              onPressed: () async {
                final now = DateTime.now().toUtc();
                final selected = await showDateRangePicker(
                  context: context,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(now.year, now.month, now.day),
                  initialDateRange: _range,
                );
                if (mounted && selected != null) {
                  setState(() => _range = selected);
                }
              },
            ),
            SizedBox(
              width: 220,
              child: TextField(
                controller: _player,
                maxLength: 100,
                onSubmitted: (_) => _apply(),
                decoration: const InputDecoration(
                  isDense: true,
                  counterText: '',
                  labelText: 'Player username or ID',
                ),
              ),
            ),
            _adminChoiceField(
              'Game mode',
              _game,
              {
                for (final game in _ManagedGame.values)
                  game.name: game.nameOnMenu,
              },
              (next) => setState(() {
                _game = next;
                _level = null;
              }),
            ),
            FutureBuilder<List<_GameJson>>(
              future: _levels,
              builder: (_, snapshot) {
                if (snapshot.hasError) {
                  return TextButton.icon(
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry level list'),
                    onPressed: () => setState(() {
                      _levels = _loadLevels();
                    }),
                  );
                }
                return _adminChoiceField('Campaign level', _level, {
                  for (final row in snapshot.data ?? const <_GameJson>[])
                    if (_game == null || row['game'] == _game)
                      row['id'] as String: row['title'] as String,
                }, (next) => setState(() => _level = next));
              },
            ),
            _adminChoiceField(
              'Category',
              _category,
              _learningCategories,
              (next) => setState(() => _category = next),
            ),
            _adminChoiceField(
              'Material',
              _material,
              _learningMaterials,
              (next) => setState(() => _material = next),
            ),
            FilledButton.icon(
              icon: const Icon(Icons.filter_list),
              label: const Text('Apply Filters'),
              onPressed: _apply,
            ),
            TextButton(
              onPressed: () {
                _player.clear();
                _range = null;
                _game = _level = _category = _material = null;
                _apply();
              },
              child: const Text('Reset'),
            ),
          ],
        ),
      ),
      Text(
        _applied.isEmpty
            ? 'All recorded classifications · UTC'
            : _applied.entries
                  .map((e) => '${e.key}: ${_learningLabel(e.value)}')
                  .join(' · '),
        style: const TextStyle(color: _muted),
      ),
      _LearningResult(
        future: _report,
        retry: () => setState(() {
          _report = _request();
        }),
        content: (data) =>
            _LearningReport(data: data, onReview: widget.onReview),
      ),
    ],
  );
}

class _LearningResult extends StatelessWidget {
  const _LearningResult({
    required this.future,
    required this.retry,
    required this.content,
  });
  final Future<_GameJson> future;
  final VoidCallback retry;
  final Widget Function(_GameJson) content;

  @override
  Widget build(BuildContext context) => FutureBuilder<_GameJson>(
    future: future,
    builder: (_, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const LinearProgressIndicator();
      }
      return snapshot.hasData
          ? content(snapshot.data!)
          : _ReportUnavailable(
              'Learning data is unavailable.',
              action: TextButton(onPressed: retry, child: const Text('Retry')),
            );
    },
  );
}

class _LearningReport extends StatelessWidget {
  const _LearningReport({
    required this.data,
    this.profile = false,
    this.onReview,
  });
  final _GameJson data;
  final bool profile;
  final ValueChanged<String>? onReview;

  @override
  Widget build(BuildContext context) {
    final summary = _gameObject(data['summary']);
    final dimensions = _gameObject(data['breakdowns']);
    final byCategory = {
      for (final row in _learningRows(dimensions['categories'])) row['id']: row,
    };
    final categories = [
      for (final entry in _learningCategories.entries)
        byCategory[entry.key] ??
            {'id': entry.key, 'attempts': 0, 'status': 'insufficient'},
    ];
    final materials = _learningRows(
      dimensions[profile ? 'mazeMaterials' : 'materials'],
    );
    final monthly = _learningRows(dimensions['trend']);
    final assessments = _learningRows(data['assessments']);
    return Column(
      spacing: 14,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ReportMetrics(
          children: [
            _AnalyticsMetric(
              'Classification accuracy',
              summary['accuracy'] as num?,
              percent: true,
              icon: Icons.track_changes,
              color: _playerViolet,
            ),
            if (!profile)
              _AnalyticsMetric(
                'Assessed players',
                summary['players'] as num?,
                icon: Icons.groups_outlined,
              ),
            _AnalyticsMetric(
              'Classification attempts',
              summary['attempts'] as num?,
              icon: Icons.fact_check_outlined,
              color: _playerTeal,
            ),
            _AnalyticsMetric(
              'Correct',
              summary['correct'] as num?,
              icon: Icons.check_circle_outline,
            ),
            _AnalyticsMetric(
              'Incorrect',
              summary['incorrect'] as num?,
              icon: Icons.rule_outlined,
              color: _playerGold,
            ),
          ],
        ),
        if (summary['attempts'] == 0)
          const _AdminNotice(
            'No recorded classifications match this selection.',
            inline: true,
          )
        else if (summary['status'] == 'insufficient')
          const _AdminNotice(
            'Too few recorded classifications to assess mastery.',
            inline: true,
          ),
        _PlayerPanels([
          _LearningTable(
            'Category mastery',
            Icons.category_outlined,
            categories,
          ),
          _LearningTable(
            profile ? 'Maze material performance' : 'Material mastery',
            Icons.recycling_rounded,
            materials,
          ),
        ]),
        _LearningTable(
          'Learning improvement by month',
          Icons.show_chart,
          monthly,
          trend: true,
        ),
        _LearningTable(
          'Frequently missed specimens',
          Icons.rule_outlined,
          _learningRows(data['items']),
          showMistakes: true,
        ),
        if (!profile) ...[
          _PlayerPanels([
            _LearningTable(
              'Performance by game',
              Icons.sports_esports_outlined,
              _learningRows(dimensions['games']),
            ),
            _LearningTable(
              'Performance by level',
              Icons.layers_outlined,
              _learningRows(dimensions['levels']),
            ),
          ]),
          _LearningTable(
            'Players requiring practice',
            Icons.groups_outlined,
            _learningRows(data['practicePlayers']),
            onReview: onReview,
          ),
        ] else ...[
          _LearningRecommendations(_learningRows(data['recommendations'])),
          _LearningTable(
            'Recent learning activities and assessment history',
            Icons.history,
            assessments,
            assessments: true,
          ),
        ],
      ],
    );
  }
}

class _LearningTable extends StatelessWidget {
  const _LearningTable(
    this.title,
    this.icon,
    this.rows, {
    this.showMistakes = false,
    this.trend = false,
    this.assessments = false,
    this.onReview,
  });

  final String title;
  final IconData icon;
  final List<_GameJson> rows;
  final bool showMistakes, trend, assessments;
  final ValueChanged<String>? onReview;

  @override
  Widget build(BuildContext context) => _AdminSurface(
    raised: true,
    child: _ReportBody(
      title: title,
      subtitle: switch (title) {
        'Frequently missed specimens' => 'Top 25 by incorrect classifications',
        'Players requiring practice' =>
          'Up to 50 assessed players below the published threshold',
        'Recent learning activities and assessment history' =>
          'Latest 25 assessments with classification evidence',
        _ => '',
      },
      icon: icon,
      child: rows.isEmpty
          ? const _AdminNotice('No matching evidence.', inline: true)
          : _ReportTable(
              minimum: assessments ? 530 : 360,
              labels: [
                if (assessments) 'Recorded (UTC)',
                if (trend) 'Month (UTC)' else 'Name',
                if (assessments) 'Game',
                'Attempts',
                if (showMistakes) 'Incorrect',
                'Accuracy',
                if (!showMistakes && !trend && !assessments && onReview == null)
                  'Mastery',
                if (onReview != null) 'Recommendations',
              ],
              flex: [
                if (assessments) 2,
                2,
                if (assessments) 2,
                1,
                if (showMistakes) 1,
                1,
                if (!showMistakes && !trend && !assessments && onReview == null)
                  2,
                if (onReview != null) 2,
              ],
              rows: [
                for (final row in rows)
                  [
                    if (assessments)
                      Text(
                        (DateTime.tryParse('${row['at']}')
                                    ?.toUtc()
                                    .toIso8601String() ??
                                '')
                            .split('.')
                            .first
                            .replaceFirst('T', ' '),
                      ),
                    Text(_learningLabel(row['label'] ?? row['id'])),
                    if (assessments) Text(_learningLabel(row['game'])),
                    Text(_reportValue(row['attempts'] as num?)),
                    if (showMistakes)
                      Text(_reportValue(row['incorrect'] as num?)),
                    if (trend && row['accuracy'] is num)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 5,
                        children: [
                          Text(
                            _reportValue(row['accuracy'] as num, percent: true),
                          ),
                          LinearProgressIndicator(
                            value: ((row['accuracy'] as num) / 100).clamp(
                              0.0,
                              1.0,
                            ),
                            minHeight: 4,
                          ),
                        ],
                      )
                    else
                      Text(
                        _reportValue(row['accuracy'] as num?, percent: true),
                      ),
                    if (!showMistakes &&
                        !trend &&
                        !assessments &&
                        onReview == null)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: _ReportBadge(
                          switch (row['status']) {
                            'mastered' => 'Mastered',
                            'practice' => 'Needs practice',
                            _ => 'Insufficient evidence',
                          },
                          switch (row['status']) {
                            'mastered' => _playerJade,
                            'practice' => _playerGold,
                            _ => _muted,
                          },
                        ),
                      ),
                    if (onReview case final open?)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton(
                          onPressed: () => open(row['id'] as String),
                          child: const Text('Review'),
                        ),
                      ),
                  ],
              ],
            ),
    ),
  );
}

class _LearningRecommendations extends StatelessWidget {
  const _LearningRecommendations(this.rows);
  final List<_GameJson> rows;

  @override
  Widget build(BuildContext context) => _AdminSurface(
    child: _ReportBody(
      icon: Icons.tips_and_updates_outlined,
      title: 'Recommended practice',
      subtitle: 'Based on recent classifications and the selected policy',
      child: rows.isEmpty
          ? const _AdminNotice(
              'No recommendation qualifies under the current rules. A player may need more evidence.',
              inline: true,
            )
          : Column(
              children: [
                for (final row in rows)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('${row['title']}'),
                    subtitle: Text(
                      [
                        _learningRules[row['kind']] ?? '',
                        _learningLabel(row['category']),
                        '${row['reason']}',
                      ].where((value) => value.isNotEmpty).join(' · '),
                    ),
                    leading: const Icon(
                      Icons.lightbulb_outline,
                      color: _playerGold,
                    ),
                  ),
              ],
            ),
    ),
  );
}

class _LearningPlayerProfile extends StatefulWidget {
  const _LearningPlayerProfile({
    super.key,
    required this.client,
    required this.playerId,
  });
  final SupabaseClient client;
  final String playerId;

  @override
  State<_LearningPlayerProfile> createState() => _LearningPlayerProfileState();
}

class _LearningPlayerProfileState extends State<_LearningPlayerProfile> {
  late Future<_GameJson> _profile = _load();

  Future<_GameJson> _load() => _learningRequest(
    widget.client,
    'ecosort_learning_admin_profile',
    {'player_id': widget.playerId},
  );

  @override
  Widget build(BuildContext context) => _LearningResult(
    future: _profile,
    retry: () => setState(() {
      _profile = _load();
    }),
    content: (data) => _LearningReport(data: data, profile: true),
  );
}

class _LearningPolicyEditor extends StatefulWidget {
  const _LearningPolicyEditor({required this.client, this.initialSubject});
  final SupabaseClient client;
  final String? initialSubject;

  @override
  State<_LearningPolicyEditor> createState() => _LearningPolicyEditorState();
}

class _LearningPolicyEditorState extends State<_LearningPolicyEditor> {
  late Future<_GameJson> _policy = _load();

  Future<_GameJson> _load() =>
      _learningRequest(widget.client, 'ecosort_learning_admin_policy');

  void _reload() => setState(() {
    _policy = _load();
  });

  @override
  Widget build(BuildContext context) => _LearningResult(
    future: _policy,
    retry: _reload,
    content: (data) {
      final history = _learningRows(data['history']);
      if (history.isEmpty) {
        return const _ReportUnavailable('No learning policy is available.');
      }
      return _LearningPolicyForm(
        key: ValueKey(history.first['revision']),
        client: widget.client,
        history: history,
        articles: {
          for (final row in _learningRows(data['articles']))
            row['id'] as String: row['label'] as String,
        },
        initialSubject: widget.initialSubject,
        reload: _reload,
      );
    },
  );
}

class _LearningPolicyForm extends StatefulWidget {
  const _LearningPolicyForm({
    super.key,
    required this.client,
    required this.history,
    required this.articles,
    required this.initialSubject,
    required this.reload,
  });

  final SupabaseClient client;
  final List<_GameJson> history;
  final Map<String, String> articles;
  final String? initialSubject;
  final VoidCallback reload;

  @override
  State<_LearningPolicyForm> createState() => _LearningPolicyFormState();
}

class _LearningPolicyFormState extends State<_LearningPolicyForm> {
  final _form = GlobalKey<FormState>();
  late final _GameJson _current = _gameObject(
    widget.history.first['configuration'],
  );
  late final _minimum = TextEditingController(
    text: '${_current['minimumAttempts']}',
  );
  late final _threshold = TextEditingController(
    text: '${_current['masteryThreshold']}',
  );
  late final _subject = TextEditingController(text: widget.initialSubject);
  late final _rules = Set<String>.from(_current['rules'] as List);
  late final _articles = _gameObject(_current['articles'])
      .map((key, value) => MapEntry(key, value as String));
  _GameJson? _sample;
  Future<_GameJson>? _sampleRequest;
  String? _error;
  bool _publishing = false;

  _GameJson get _draft => {
    'minimumAttempts': int.parse(_minimum.text),
    'masteryThreshold': int.parse(_threshold.text),
    'rules': [
      for (final rule in _learningRules.keys)
        if (_rules.contains(rule)) rule,
    ],
    'articles': Map<String, String>.of(_articles),
  };

  String? _boundedInteger(String? value, int low, int high) {
    final parsed = int.tryParse(value ?? '');
    return parsed == null || parsed < low || parsed > high
        ? 'Enter a whole number from $low to $high'
        : null;
  }

  void _invalidate() => setState(() {
    _sampleRequest = null;
    _sample = null;
    _error = null;
  });

  void _preview({required bool draft}) {
    if (draft && !_form.currentState!.validate()) return;
    final player = _subject.text.trim();
    if (!RegExp(r'^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$')
        .hasMatch(player)) {
      setState(() {
        _sample = null;
        _sampleRequest = null;
        _error = 'Enter the player’s account UUID.';
      });
      return;
    }
    final args = <String, dynamic>{
      'player_id': player,
      if (draft) 'preview': _draft,
    };
    setState(() {
      _error = null;
      _sample = args;
      _sampleRequest = _learningRequest(
        widget.client,
        'ecosort_learning_admin_profile',
        args,
      );
    });
  }

  Future<void> _publish() async {
    if (_publishing || !_form.currentState!.validate()) return;
    setState(() {
      _publishing = true;
      _error = null;
    });
    try {
      final next = await widget.client
          .rpc(
            'ecosort_learning_admin_publish',
            params: {
              'expected_revision': widget.history.first['revision'],
              'config': _draft,
            },
          )
          .timeout(const Duration(seconds: 20));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Published learning policy revision $next.')),
      );
      widget.reload();
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _publishing = false;
        _error = switch (error) {
          PostgrestException(code: '40001') => 'Another administrator published a revision. Reload the active policy before publishing.',
          PostgrestException(code: '22023') => 'The server rejected this policy. Check the rules and selected articles.',
          _ => 'Publication could not be confirmed. Reload the active policy to check its current revision.',
        };
      });
    }
  }

  @override
  void dispose() {
    _minimum.dispose();
    _threshold.dispose();
    _subject.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 14,
    children: [
      _AdminSurface(
        raised: true,
        child: _ReportBody(
          title: 'Recommendation policy',
          subtitle:
              'Published revision ${widget.history.first['revision']} · Draft edits are local until published',
          icon: Icons.tune_rounded,
          child: Form(
            key: _form,
            onChanged: _invalidate,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    SizedBox(
                      width: 230,
                      child: TextFormField(
                        controller: _minimum,
                        enabled: !_publishing,
                        maxLength: 3,
                        decoration: const InputDecoration(
                          labelText: 'Minimum recorded attempts',
                          counterText: '',
                        ),
                        keyboardType: TextInputType.number,
                        validator: (value) => _boundedInteger(value, 3, 100),
                      ),
                    ),
                    SizedBox(
                      width: 230,
                      child: TextFormField(
                        controller: _threshold,
                        enabled: !_publishing,
                        maxLength: 3,
                        decoration: const InputDecoration(
                          labelText: 'Mastery threshold (%)',
                          counterText: '',
                        ),
                        keyboardType: TextInputType.number,
                        validator: (value) => _boundedInteger(value, 1, 100),
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final rule in _learningRules.entries)
                      FilterChip(
                        label: Text(rule.value),
                        selected: _rules.contains(rule.key),
                        onSelected: _publishing
                            ? null
                            : (enabled) {
                                if (enabled) {
                                  _rules.add(rule.key);
                                } else {
                                  _rules.remove(rule.key);
                                }
                                _invalidate();
                              },
                      ),
                  ],
                ),
                if (_rules.contains('article')) ...[
                  const Text(
                    'Archive articles by category',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final category in _learningCategories.entries)
                        _adminChoiceField(
                          category.value,
                          _articles[category.key],
                          widget.articles,
                          (id) {
                            if (_publishing) return;
                            if (id == null) {
                              _articles.remove(category.key);
                            } else {
                              _articles[category.key] = id;
                            }
                            _invalidate();
                          },
                          empty: 'No article',
                        ),
                    ],
                  ),
                ],
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: _publishing ? null : _publish,
                      icon: const Icon(Icons.publish_rounded),
                      label: Text(
                        _publishing ? 'Publishing…' : 'Publish Policy',
                      ),
                    ),
                    OutlinedButton(
                      onPressed: _publishing ? null : widget.reload,
                      child: const Text('Reload Published Policy'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      _AdminSurface(
        child: _ReportBody(
          title: 'Review and preview recommendations',
          subtitle: 'Use a player account UUID from Player Management or the practice list.',
          icon: Icons.person_search_outlined,
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 300,
                child: TextField(
                  controller: _subject,
                  decoration: const InputDecoration(
                    labelText: 'Player account UUID',
                  ),
                  onChanged: (_) => _invalidate(),
                ),
              ),
              OutlinedButton(
                onPressed: () => _preview(draft: false),
                child: const Text('View Published Recommendations'),
              ),
              OutlinedButton(
                onPressed: () => _preview(draft: true),
                child: const Text('Preview Draft'),
              ),
            ],
          ),
        ),
      ),
      if (_error case final error?) _ReportUnavailable(error),
      if (_sampleRequest case final request?)
        _LearningResult(
          future: request,
          retry: () => setState(() {
            _sampleRequest = _learningRequest(
              widget.client,
              'ecosort_learning_admin_profile',
              _sample!,
            );
          }),
          content: (data) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Text(
                data['preview'] == true
                    ? 'Draft preview · unpublished'
                    : 'Published revision ${data['revision']}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              _LearningRecommendations(_learningRows(data['recommendations'])),
            ],
          ),
        ),
      _AdminSurface(
        child: _ReportBody(
          title: 'Policy history',
          subtitle: 'Latest 50 published revisions',
          icon: Icons.history_rounded,
          child: _ReportTable(
            labels: const [
              'Revision',
              'Published (UTC)',
              'Minimum attempts',
              'Mastery',
              'Enabled rules',
              'Article mappings',
            ],
            flex: const [1, 2, 1, 1, 3, 3],
            minimum: 760,
            rows: [
              for (final entry in widget.history)
                [
                  Text('${entry['revision']}'),
                  Text(
                    (DateTime.tryParse('${entry['published_at']}')
                                ?.toUtc()
                                .toIso8601String() ??
                            '')
                        .split('.')
                        .first
                        .replaceFirst('T', ' '),
                  ),
                  Text(
                    '${_gameObject(entry['configuration'])['minimumAttempts']}',
                  ),
                  Text(
                    '${_gameObject(entry['configuration'])['masteryThreshold']}%',
                  ),
                  Text(
                    (_gameObject(entry['configuration'])['rules'] as List)
                        .map((rule) => _learningRules[rule])
                        .join(', '),
                  ),
                  Text(
                    _gameObject(_gameObject(entry['configuration'])['articles'])
                        .entries
                        .map(
                          (pair) =>
                              '${_learningLabel(pair.key)}: ${widget.articles[pair.value] ?? pair.value}',
                        )
                        .join(', '),
                  ),
                ],
            ],
          ),
        ),
      ),
    ],
  );
}

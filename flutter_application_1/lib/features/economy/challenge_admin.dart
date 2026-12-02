part of '../../main.dart';

const _challengeModes = {
  'catcher': 'Waste Catcher',
  'maze': 'Living Maze',
  'quiz': 'Eco Quiz',
};
const _challengeObjectives = {
  'clear': 'Complete campaign sessions',
  'correct': 'Correct actions or quiz answers',
  'accurate': 'Complete sessions at a minimum accuracy',
  'flawless': 'Complete flawless sessions',
  'level': 'Complete a specific level',
  'stars': 'Earn best stars per distinct level',
};

class _ChallengeAdmin extends StatefulWidget {
  const _ChallengeAdmin({
    super.key,
    required this.client,
    required this.section,
  });
  final SupabaseClient client;
  final String section;

  @override
  State<_ChallengeAdmin> createState() => _ChallengeAdminState();
}

class _ChallengeAdminState extends State<_ChallengeAdmin> {
  late Future<_GameJson> _data = _load();
  late Future<_PlayerRoster?>? _claimRoster = _loadClaimRoster();
  bool _writing = false;

  Future<_PlayerRoster?>? _loadClaimRoster() => widget.section == 'Rewards'
      ? _PlayerService.supabase(widget.client).roster()
      : null;

  Future<_GameJson> _load() async =>
      await widget.client
              .rpc('ecosort_progress_admin')
              .timeout(const Duration(seconds: 15))
          as _GameJson;

  void _refresh() {
    final data = _load();
    final roster = _loadClaimRoster();
    setState(() {
      _data = data;
      _claimRoster = roster;
    });
  }

  List<_GameJson> _rows(_GameJson data, String name) =>
      (data[name] as List? ?? const []).map(_gameObject).toList();

  Future<void> _write(String rpc, _GameJson params, String success) async {
    if (_writing) return;
    setState(() => _writing = true);
    try {
      final result = await widget.client
          .rpc(rpc, params: params)
          .timeout(const Duration(seconds: 30));
      if (!mounted) return;
      _refresh();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result == false
                ? 'The schedule changed. Review the refreshed entries.'
                : success,
          ),
        ),
      );
    } on Exception catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is PostgrestException ? error.message : 'The change could not be confirmed. Refresh before retrying.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _writing = false);
    }
  }

  Future<void> _edit(
    _GameJson data, {
    _GameJson? row,
    bool honor = false,
  }) async {
    final draft = await showDialog<_GameJson>(
      context: context,
      builder: (_) => _ChallengeRuleEditor(
        row: row,
        levels: _rows(data, 'levels'),
        honor: honor,
      ),
    );
    if (!mounted || draft == null) return;
    await _write(
      honor ? 'ecosort_honors_admin_save' : 'ecosort_daily_admin_template',
      {
        if (honor) 'honor': draft['id'] else 'template_id': draft['id'],
        'expected_revision': row?['revision'],
        'config': draft,
      },
      honor ? 'Honor saved.' : 'Challenge template saved.',
    );
  }

  Future<void> _schedule(_GameJson row, DateTime today) async {
    final day = await showDatePicker(
      context: context,
      firstDate: today.add(const Duration(days: 1)),
      lastDate: today.add(const Duration(days: 365)),
      initialDate: today.add(const Duration(days: 1)),
      helpText: 'Choose the Manila challenge date',
    );
    if (!mounted || day == null) return;
    final date = day.toIso8601String().substring(0, 10);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Publish to schedule?'),
        content: Text(
          '${row['title']} will occupy the ${_challengeModes[row['mode']]} slot on $date (Manila time).',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Publish schedule'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    await _write('ecosort_daily_admin_schedule', {
      'template_id': row['id'],
      'expected_revision': row['revision'],
      'board_day': date,
    }, 'Challenge scheduled.');
  }

  @override
  Widget build(BuildContext context) => _PlayerSurface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          leading: const Icon(Icons.military_tech_outlined),
          title: Text(
            widget.section == 'Rewards' ? 'Reward Claims' : widget.section,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          subtitle: const Text(
            'Validated campaign progress and confirmed EcoCoins rewards.',
          ),
          trailing: IconButton(
            tooltip: 'Refresh progress',
            onPressed: _writing ? null : _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ),
        if (_writing) const LinearProgressIndicator(),
        FutureBuilder<_GameJson>(
          future: _data,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const LinearProgressIndicator();
            }
            if (snapshot.hasError) {
              return ListTile(
                title: Text(switch (snapshot.error) {
                  PostgrestException(code: 'PGRST202') =>
                    'Apply the Phase 18G migration to open this workspace.',
                  _ => 'Challenge and honor records could not load.',
                }),
              );
            }
            final data = snapshot.data!;
            if (widget.section != 'Rewards') {
              return Column(children: _content(data));
            }
            return FutureBuilder<_PlayerRoster?>(
              future: _claimRoster,
              builder: (context, roster) => Column(
                children: _content(
                  data,
                  playerNames: {
                    for (final player in roster.data?.players ?? const <_Player>[])
                      player.id: player.name,
                  },
                ),
              ),
            );
          },
        ),
      ],
    ),
  );

  List<Widget> _content(
    _GameJson data, {
    Map<String, String> playerNames = const {},
  }) {
    final today = data['today'] as String;
    final templates = _rows(data, 'templates');
    final schedule = _rows(data, 'schedule');
    final honors = _rows(data, 'honors');
    final rewardTitles = {
      for (final row in templates) row['id']: row['title'] as String?,
      for (final row in honors) row['id']: row['title'] as String?,
    };
    return switch (widget.section) {
      'Scheduling' => [
        const ListTile(
          title: Text('Daily reset at midnight in Manila'),
          subtitle: Text(
            'Future schedules use a fixed copy of the published template.',
          ),
        ),
        for (final row in templates.where(
          (row) => row['status'] == 'published',
        ))
          ListTile(
            title: Text(row['title'] as String),
            subtitle: Text(_challengeModes[row['mode']] ?? ''),
            trailing: TextButton(
              onPressed: _writing
                  ? null
                  : () => _schedule(row, DateTime.parse(today)),
              child: const Text('Schedule'),
            ),
          ),
        for (final row in schedule.where(
          (row) => (row['day'] as String).compareTo(today) > 0,
        ))
          _scheduled(row, canRemove: true),
      ],
      'Active Challenges' || 'History' => [
        ..._records(
          schedule.where(
            (row) => widget.section == 'History'
                ? (row['day'] as String).compareTo(today) < 0
                : row['day'] == today,
          ),
          (row) => _scheduled(row),
          'No scheduled challenges in this view.',
        ),
        const ListTile(title: Text('Player progress')),
        ..._records(
          _rows(data, 'progress').where(
            (row) => widget.section == 'History'
                ? (row['day'] as String).compareTo(today) < 0
                : row['day'] == today,
          ),
          (row) => ListTile(
            title: Text(
              '${row['day']} · ${_challengeModes[row['mode']]} · ${row['current']} / ${row['target']}',
            ),
            subtitle: _EconomyPlayerReference(row['player_id']),
          ),
          'No confirmed progress yet.',
        ),
      ],
      'Achievements' || 'Categories' => [
        for (final row in honors)
          ListTile(
            title: Text('${row['id']} · ${row['title']}'),
            subtitle: Text(
              '${row['status']} · ${row['unlocked']} unlocked · ${row['claimed']} claimed',
            ),
            trailing: IconButton(
              tooltip: 'Edit ${row['title']}',
              onPressed: _writing
                  ? null
                  : () => _edit(data, row: row, honor: true),
              icon: const Icon(Icons.edit_outlined),
            ),
          ),
        const ListTile(title: Text('Recent unlocks')),
        ..._records(
          _rows(data, 'unlocks'),
          (row) => ListTile(
            title: Text(rewardTitles[row['honor_id']] ?? 'Achievement unlocked'),
            subtitle: _claimDetails(row['player_id'], row['unlocked_at']),
          ),
          'No verified honors have been unlocked yet.',
        ),
      ],
      'Rewards' => _records(
        _rows(data, 'claims'),
        (row) => _rewardClaimRow(
          row,
          title: rewardTitles[row['source']] ??
              _economyRecordKinds[row['kind']] ??
              'Reward claim',
          playerName: playerNames[row['player_id']],
        ),
        'No rewards have been claimed yet.',
      ),
      _ => [
        ListTile(
          trailing: FilledButton.icon(
            onPressed: _writing ? null : () => _edit(data),
            icon: const Icon(Icons.add),
            label: const Text('Create template'),
          ),
        ),
        for (final row in templates)
          ListTile(
            title: Text(row['title'] as String),
            subtitle: Text(
              '${_challengeModes[row['mode']]} · ${row['status']} · ${row['coins']} EcoCoins',
            ),
            trailing: IconButton(
              tooltip: 'Edit ${row['title']}',
              onPressed: _writing ? null : () => _edit(data, row: row),
              icon: const Icon(Icons.edit_outlined),
            ),
          ),
      ],
    };
  }

  Widget _claimDetails(Object? player, Object? timestamp) {
    final date = _adminManilaDate(context, timestamp);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _EconomyPlayerReference(player),
        if (date != null) Text(date),
      ],
    );
  }

  Widget _rewardClaimRow(
    _GameJson row, {
    required String title,
    required String? playerName,
  }) {
    final theme = Theme.of(context).textTheme;
    final date = _adminManilaDate(context, row['claimed_at']);
    final kind = _economyRecordKinds[row['kind']];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: _border)),
      ),
      child: Row(
        spacing: 10,
        children: [
          const Icon(Icons.stars_outlined, color: _playerJade, size: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 5,
              children: [
                Text(
                  title,
                  style: theme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    if (kind != null && kind != title)
                      Text(kind, style: theme.bodySmall),
                    _EconomyPlayerReference(row['player_id'], name: playerName),
                    if (date != null) Text(date, style: theme.bodySmall),
                  ],
                ),
              ],
            ),
          ),
          if (row['amount'] case final num amount)
            DecoratedBox(
              decoration: BoxDecoration(
                color: _AdminTone.positive.background,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                child: Text(
                  '$amount EcoCoins',
                  style: theme.labelMedium?.copyWith(
                    color: _AdminTone.positive.foreground,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _records(
    Iterable<_GameJson> records,
    Widget Function(_GameJson) build,
    String empty,
  ) => records.isEmpty
      ? [ListTile(title: Text(empty))]
      : records.map(build).toList();

  Widget _scheduled(_GameJson row, {bool canRemove = false}) {
    final definition = _gameObject(row['definition']);
    return ListTile(
      title: Text('${row['day']} · ${definition['title']}'),
      subtitle: Text(
        '${_challengeModes[row['mode']]} · ${row['participants']} participated · ${row['completed']} completed · ${row['claimed']} claimed',
      ),
      trailing: !canRemove
          ? null
          : IconButton(
              tooltip: 'Remove future schedule',
              onPressed: _writing
                  ? null
                  : () => _write('ecosort_daily_admin_unschedule', {
                      'board_day': row['day'],
                      'station': row['mode'],
                      'expected_template': row['template_id'],
                      'expected_revision': definition['revision'],
                    }, 'Future schedule removed.'),
              icon: const Icon(Icons.event_busy_outlined),
            ),
    );
  }
}

class _ChallengeRuleEditor extends StatefulWidget {
  const _ChallengeRuleEditor({
    required this.row,
    required this.levels,
    required this.honor,
  });
  final _GameJson? row;
  final List<_GameJson> levels;
  final bool honor;

  @override
  State<_ChallengeRuleEditor> createState() => _ChallengeRuleEditorState();
}

class _ChallengeRuleEditorState extends State<_ChallengeRuleEditor> {
  final _form = GlobalKey<FormState>();
  late final _draft = <String, Object?>{
    'mode': 'catcher',
    'objective': 'clear',
    'target': 1,
    'min_accuracy': 80,
    'coins': 65,
    'status': 'draft',
    ...?widget.row,
  };

  Widget _field(
    String key,
    String label, {
    String? Function(String?)? validate,
    int lines = 1,
  }) => TextFormField(
    initialValue: _draft[key]?.toString() ?? '',
    decoration: InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
    ),
    onChanged: (value) => _draft[key] = value.trim(),
    validator: validate,
    maxLines: lines,
  );

  Widget _number(String key, String label, {int max = 10000}) => _field(
    key,
    label,
    validate: (input) {
      final number = int.tryParse(input ?? '');
      return number == null || number < 1 || number > max
          ? 'Enter a number from 1 to $max.'
          : null;
    },
  );

  Widget _select(String key, String label, Map<String, String> choices) =>
      DropdownButtonFormField<String>(
        key: ValueKey((key, _draft[key])),
        initialValue: choices.containsKey(_draft[key])
            ? _draft[key] as String
            : null,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        items: [
          for (final option in choices.entries)
            DropdownMenuItem(value: option.key, child: Text(option.value)),
        ],
        validator: (value) => value == null ? 'Choose an option.' : null,
        onChanged: (value) => setState(() {
          _draft[key] = value;
          if (key == 'mode') _draft['level_id'] = null;
        }),
      );

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.honor
          ? 'Edit honor'
          : widget.row == null
          ? 'New challenge template'
          : 'Edit challenge template',
    ),
    scrollable: true,
    content: SizedBox(
      width: 545,
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            if (widget.row == null)
              _field(
                'id',
                'Stable identifier',
                validate: (value) =>
                    RegExp(r'^[a-z0-9][a-z0-9_-]{0,63}$')
                        .hasMatch(value?.trim() ?? '')
                    ? null
                    : 'Use up to 64 lowercase letters, numbers, dashes, or underscores.',
              ),
            _field(
              'title',
              'Title',
              validate: (value) =>
                  value == null || value.trim().isEmpty || value.length > 120
                  ? 'Enter a title up to 120 characters.'
                  : null,
            ),
            _field(
              'description',
              'Description',
              lines: 3,
              validate: (value) => (value?.length ?? 0) > 1500
                  ? 'Use up to 1,500 characters.'
                  : null,
            ),
            if (widget.honor)
              Text(
                'Evidence rule · ${_draft['rule']}${_draft['parameter'] == null ? '' : ' · ${_draft['parameter']}'}',
              )
            else ...[
              _select('mode', 'Game mode', _challengeModes),
              _select('objective', 'Objective', _challengeObjectives),
              if (_draft['objective'] == 'level')
                _select('level_id', 'Campaign level', {
                  for (final level in widget.levels.where(
                    (level) => level['mode'] == _draft['mode'],
                  ))
                    level['id'] as String: level['title'] as String,
                }),
              if (_draft['objective'] == 'accurate')
                _number('min_accuracy', 'Minimum accuracy (%)', max: 100),
            ],
            _number('target', 'Target'),
            if (!widget.honor || _draft['reward_id'] != null)
              _number('coins', 'EcoCoins reward'),
            _select('status', 'Status', {
              if (!widget.honor) 'draft': 'Draft',
              'published': 'Published',
              'archived': 'Archived',
            }),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () {
          if (!_form.currentState!.validate()) return;
          Navigator.pop(context, {
            ..._draft,
            if (_draft['objective'] != 'level') 'level_id': null,
          });
        },
        child: const Text('Save'),
      ),
    ],
  );
}

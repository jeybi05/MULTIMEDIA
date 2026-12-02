part of '../../main.dart';

const _rewardFields = {
  'first_clear': 'First clear',
  'star': 'New star',
  'flawless': 'First flawless clear',
  'stage': 'Stage completion',
  'replay': 'Eligible replay',
  'replays_per_day': 'Daily rewarded replay limit',
  'level_up': 'Level up',
};

class _EconomyRulesPanel extends StatefulWidget {
  const _EconomyRulesPanel({
    super.key,
    required this.client,
    required this.section,
  });

  final SupabaseClient client;
  final String section;

  @override
  State<_EconomyRulesPanel> createState() => _EconomyRulesPanelState();
}

class _EconomyRulesPanelState extends State<_EconomyRulesPanel> {
  late Future<_GameJson> _rules = _load();

  Future<_GameJson> _load() =>
      _contentRpc(widget.client, 'ecosort_eco_admin_rules');

  void _refresh() {
    final request = _load();
    setState(() {
      _rules = request;
    });
  }

  Future<void> _edit(_GameJson rules) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _RewardRulesEditor(client: widget.client, rules: rules),
    );
    if (mounted && saved == true) _refresh();
  }

  Future<void> _rename(_GameJson row) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _RankNameEditor(client: widget.client, rank: row),
    );
    if (mounted && saved == true) _refresh();
  }

  @override
  Widget build(BuildContext context) => _workspaceCard(
    icon: Icons.rule_outlined,
    title: widget.section,
    description: switch (widget.section) {
      'Reward Rules' =>
        'EcoCoin amounts apply to campaign receipts accepted after the change.',
      'Ranks' => 'Edit display names. Level requirements follow the Android progression rules.',
      'Stars' => 'Stars come from validated campaign results.',
      _ => 'The current progression rules and cosmetic milestones.',
    },
    child: FutureBuilder<_GameJson>(
      future: _rules,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LinearProgressIndicator();
        }
        if (!snapshot.hasData) {
          return _ReportUnavailable(
            switch (snapshot.error) {
              PostgrestException(code: 'PGRST202') =>
                'Apply the economy rules migration to load this section.',
              _ => 'Economy rules could not be loaded.',
            },
            action: TextButton(onPressed: _refresh, child: const Text('Retry')),
          );
        }
        final data = snapshot.data!;
        final rewards = _gameObject(data['rewards']);
        final xp = data['xpPerLevel'];
        final rows = switch (widget.section) {
          'Reward Rules' => [
            for (final field in _rewardFields.entries)
              ListTile(
                title: Text(field.value),
                trailing: Text(
                  field.key == 'replays_per_day'
                      ? '${rewards[field.key]} per Manila day'
                      : '${rewards[field.key]} EcoCoins',
                ),
              ),
          ],
          'Ranks' => [
            for (final row in _contentRows(data['ranks']))
              ListTile(
                title: Text(_contentLabel(row['name'])),
                subtitle: Text('Level ${row['level']}'),
                trailing: row['revision'] is int
                    ? IconButton(
                        tooltip: 'Rename ${row['name']}',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _rename(row),
                      )
                    : null,
              ),
            if (_contentRows(data['ranks'])
                .any((row) => row['revision'] is! int))
              const ListTile(
                title: Text('Apply the rank names migration to edit labels.'),
              ),
          ],
          'Player Levels' => [
            for (final row in _contentRows(data['milestones']))
              ListTile(
                title: Text(_contentLabel(row['name'])),
                trailing: Text('Level ${row['level']}'),
              ),
          ],
          'Stars' => [
            const ListTile(
              title: Text(
                'Each mission records the player’s best star result.',
              ),
            ),
            ListTile(
              title: Text(
                'Each newly earned star awards ${rewards['star']} EcoCoins.',
              ),
            ),
          ],
          _ => [
            ListTile(title: Text('$xp XP per player level')),
            const ListTile(
              title: Text(
                'The first validated campaign clear awards the mission’s configured XP.',
              ),
            ),
          ],
        };
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Wrap(
                children: [
                  IconButton(
                    tooltip: 'Refresh rules',
                    onPressed: _refresh,
                    icon: const Icon(Icons.refresh),
                  ),
                  if (widget.section == 'Reward Rules')
                    FilledButton(
                      onPressed: () => _edit(rewards),
                      child: const Text('Edit Reward Rules'),
                    ),
                ],
              ),
            ),
            ...rows,
          ],
        );
      },
    ),
  );
}

class _RankNameEditor extends StatefulWidget {
  const _RankNameEditor({required this.client, required this.rank});
  final SupabaseClient client;
  final _GameJson rank;

  @override
  State<_RankNameEditor> createState() => _RankNameEditorState();
}

class _RankNameEditorState extends State<_RankNameEditor> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: _contentLabel(widget.rank['name']),
  );
  final _reason = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.client
          .rpc(
            'ecosort_eco_admin_rank_name_save',
            params: {
              'rank_level': widget.rank['level'],
              'expected_revision': widget.rank['revision'],
              'rank_name': _name.text.trim(),
              'change_reason': _reason.text.trim(),
            },
          )
          .timeout(const Duration(seconds: 12));
      if (mounted) Navigator.pop(context, true);
    } on Exception catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = _contentError(error);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Rename rank'),
    scrollable: true,
    content: Form(
      key: _form,
      child: SizedBox(
        width: 360,
        child: Column(
          spacing: 12,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Level ${widget.rank['level']}'),
            TextFormField(
              controller: _name,
              enabled: !_busy,
              maxLength: 32,
              decoration: const InputDecoration(labelText: 'Rank name'),
              validator: (text) {
                final name = text?.trim() ?? '';
                return name.runes.length < 2 ||
                        name.runes.length > 32 ||
                        RegExp(r'[\x00-\x1f\x7f<>]').hasMatch(name)
                    ? 'Enter a plain-text rank name from 2 to 32 characters.'
                    : null;
              },
            ),
            TextFormField(
              controller: _reason,
              enabled: !_busy,
              maxLength: 500,
              decoration: const InputDecoration(labelText: 'Reason for change'),
              validator: (text) => (text?.trim().length ?? 0) < 5
                  ? 'Enter a reason with at least five characters.'
                  : null,
            ),
            if (_error case final error?) Text(error),
            if (_busy) const LinearProgressIndicator(),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _busy ? null : () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _busy ? null : _save,
        child: const Text('Save Rank Name'),
      ),
    ],
  );
}

class _RewardRulesEditor extends StatefulWidget {
  const _RewardRulesEditor({required this.client, required this.rules});

  final SupabaseClient client;
  final _GameJson rules;

  @override
  State<_RewardRulesEditor> createState() => _RewardRulesEditorState();
}

class _RewardRulesEditorState extends State<_RewardRulesEditor> {
  final _form = GlobalKey<FormState>();
  late final _values = {
    for (final key in _rewardFields.keys)
      key: TextEditingController(text: widget.rules[key]?.toString() ?? ''),
  };
  final _reason = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final controller in _values.values) {
      controller.dispose();
    }
    _reason.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.client
          .rpc(
            'ecosort_eco_admin_reward_rules_save',
            params: {
              'expected_revision': widget.rules['revision'],
              'rules': {
                for (final entry in _values.entries)
                  entry.key: int.parse(entry.value.text.trim()),
              },
              'change_reason': _reason.text.trim(),
            },
          )
          .timeout(const Duration(seconds: 12));
      if (mounted) Navigator.pop(context, true);
    } on Exception catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = _contentError(error);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Edit Reward Rules'),
    scrollable: true,
    content: Form(
      key: _form,
      child: SizedBox(
        width: 420,
        child: Column(
          spacing: 10,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final field in _rewardFields.entries)
              TextFormField(
                controller: _values[field.key],
                enabled: !_busy,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: field.value),
                validator: (text) {
                  final value = int.tryParse(text?.trim() ?? '');
                  final replayLimit = field.key == 'replays_per_day';
                  final min = replayLimit ? 0 : 1;
                  final max = replayLimit ? 100 : 10000;
                  return value == null || value < min || value > max
                      ? 'Enter a whole number from $min to $max.'
                      : null;
                },
              ),
            TextFormField(
              controller: _reason,
              enabled: !_busy,
              maxLength: 500,
              decoration: const InputDecoration(labelText: 'Reason for change'),
              validator: (text) => (text?.trim().length ?? 0) < 5
                  ? 'Enter a reason with at least five characters.'
                  : null,
            ),
            if (_error case final error?) Text(error),
            if (_busy) const LinearProgressIndicator(),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _busy ? null : () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _busy ? null : _save,
        child: const Text('Save Reward Rules'),
      ),
    ],
  );
}

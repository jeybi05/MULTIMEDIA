part of '../../main.dart';

enum _SupportKind {
  feedback('Player Feedback', 'Send Feedback', Icons.forum_outlined),
  bug('Bug Reports', 'Report a Bug', Icons.bug_report_outlined);

  const _SupportKind(this.queue, this.action, this.icon);
  final String queue, action;
  final IconData icon;
}

const _supportStatuses = {
  'new': 'New',
  'reviewing': 'In Review',
  'resolved': 'Resolved',
  'closed': 'Closed',
};

Future<_GameJson> _supportRead(
  SupabaseClient client,
  String name,
  _GameJson args,
) async =>
    (await client.rpc(name, params: args).timeout(const Duration(seconds: 15)))
        as _GameJson;

String _supportTime(Object? raw) =>
    (DateTime.tryParse('$raw')?.toUtc().toIso8601String() ?? '')
        .split('.')
        .first
        .replaceFirst('T', ' ');

String _supportGame(Object? value) =>
    _ManagedGame.values
        .where((game) => game.name == value)
        .firstOrNull
        ?.nameOnMenu ??
    'General';

String? _supportLength(String? value, int min, int max) {
  final length = (value ?? '').trim().runes.length;
  return length >= min && length <= max ? null : 'Enter $min–$max characters.';
}

Widget _supportField(
  TextEditingController controller,
  String label, {
  int lines = 1,
  int? limit,
  String? hint,
  bool enabled = true,
  String? Function(String?)? validate,
}) => TextFormField(
  controller: controller,
  minLines: lines,
  maxLines: lines,
  maxLength: limit,
  enabled: enabled,
  validator: validate,
  decoration: InputDecoration(
    labelText: label,
    hintText: hint,
    alignLabelWithHint: lines > 1,
  ),
);

Widget _supportStatus(Object? status) => Align(
  alignment: AlignmentDirectional.centerStart,
  child: _AdminStatus(
    _supportStatuses[status] ?? 'Unavailable',
    switch (status) {
      'resolved' => _AdminTone.positive,
      'reviewing' => _AdminTone.caution,
      _ => _AdminTone.neutral,
    },
  ),
);

class _SupportQueue extends StatefulWidget {
  const _SupportQueue({super.key, required this.client, required this.kind});
  final SupabaseClient? client;
  final _SupportKind kind;

  @override
  State<_SupportQueue> createState() => _SupportQueueState();
}

class _SupportQueueState extends State<_SupportQueue> {
  final _search = TextEditingController();
  String _appliedSearch = '';
  String? _status;
  int _offset = 0;
  static const _pageSize = 25;
  late Future<_GameJson>? _queue = widget.client == null ? null : _read();

  Future<_GameJson> _read() =>
      _supportRead(widget.client!, 'ecosort_support_admin_queue', {
        'queue_kind': widget.kind.name,
        'filter_status': _status,
        'search_term': _appliedSearch,
        'page_offset': _offset,
      });

  void _load({int? offset}) => setState(() {
    if (offset != null) _offset = offset;
    _queue = _read();
  });

  void _applySearch() {
    _appliedSearch = _search.text.trim();
    _load(offset: 0);
  }

  Future<void> _conversation(String id) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          _SupportConversationDialog(client: widget.client!, reportId: id),
    );
    if (mounted) _load(offset: 0);
  }

  Future<void> _review(String id) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _SupportReviewDialog(
        client: widget.client!,
        id: id,
        onSaved: () {
          if (mounted) _load(offset: 0);
        },
      ),
    );
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _AdminSurface(
    raised: true,
    child: _ReportBody(
      title: widget.kind.queue,
      subtitle: switch (widget.kind) {
        _SupportKind.feedback =>
          'Review suggestions submitted by signed-in players.',
        _SupportKind.bug =>
          'Review reported gameplay issues and record the outcome.',
      },
      icon: widget.kind.icon,
      child: _queue == null
          ? const _AdminNotice(
              'Connect Supabase to manage player reports.',
              inline: true,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 285,
                      child: TextField(
                        controller: _search,
                        textInputAction: TextInputAction.search,
                        maxLength: 100,
                        onSubmitted: (_) => _applySearch(),
                        decoration: const InputDecoration(
                          labelText: 'Subject, username, or report ID',
                          prefixIcon: Icon(Icons.search),
                          counterText: '',
                          isDense: true,
                        ),
                      ),
                    ),
                    _adminChoiceField('Status', _status, _supportStatuses, (
                      value,
                    ) {
                      _status = value;
                      _load(offset: 0);
                    }),
                    FilledButton.icon(
                      onPressed: _applySearch,
                      icon: const Icon(Icons.search, size: 18),
                      label: const Text('Search reports'),
                    ),
                    IconButton(
                      onPressed: _load,
                      tooltip: 'Refresh report queue',
                      icon: const Icon(Icons.refresh),
                    ),
                  ],
                ),
                FutureBuilder<_GameJson>(
                  future: _queue,
                  builder: (_, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const LinearProgressIndicator();
                    }
                    if (!snapshot.hasData) {
                      return _ReportUnavailable(
                        switch (snapshot.error) {
                          PostgrestException(code: 'PGRST202') =>
                            'This project needs the Support Center migration.',
                          _ => 'The support queue is unavailable.',
                        },
                        action: TextButton(
                          onPressed: _load,
                          child: const Text('Retry'),
                        ),
                      );
                    }
                    final page = snapshot.data!;
                    final rows = _gameList(page['rows'])
                        .map(_gameObject)
                        .toList();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 8,
                      children: [
                        if (rows.isEmpty)
                          const _AdminNotice(
                            'No reports match the selected filters.',
                            inline: true,
                          )
                        else
                          _ReportTable(
                            labels: const [
                              'Subject',
                              'Reporter',
                              'Game',
                              'Status',
                              'Activity (UTC)',
                              '',
                            ],
                            flex: const [3, 2, 2, 2, 2, 2],
                            minimum: 810,
                            rows: [
                              for (final row in rows)
                                [
                                  Text(
                                    '${row['title']}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text('${row['reporter']}'),
                                  Text(_supportGame(row['game'])),
                                  _supportStatus(row['status']),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _supportTime(
                                          row['last_reply_at'] ??
                                              row['submitted_at'],
                                        ),
                                      ),
                                      Text(
                                        switch (row['last_sender']) {
                                          'player' => 'Player replied',
                                          'support' => 'Support replied',
                                          _ => 'Report submitted',
                                        },
                                        style: const TextStyle(
                                          color: _muted,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Wrap(
                                    children: [
                                      IconButton(
                                        tooltip: 'Open conversation',
                                        icon: const Icon(
                                          Icons.chat_bubble_outline,
                                        ),
                                        onPressed: () =>
                                            _conversation(row['id'] as String),
                                      ),
                                      TextButton(
                                        onPressed: () =>
                                            _review(row['id'] as String),
                                        child: const Text('Review'),
                                      ),
                                    ],
                                  ),
                                ],
                            ],
                          ),
                        if (_offset > 0 || page['hasMore'] == true)
                          Wrap(
                            alignment: WrapAlignment.end,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            children: [
                              TextButton(
                                onPressed: _offset == 0
                                    ? null
                                    : () => _load(offset: _offset - _pageSize),
                                child: const Text('Previous'),
                              ),
                              Text('Page ${_offset ~/ _pageSize + 1}'),
                              TextButton(
                                onPressed: page['hasMore'] != true
                                    ? null
                                    : () => _load(offset: _offset + _pageSize),
                                child: const Text('Next'),
                              ),
                            ],
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
    ),
  );
}

class _SupportReviewDialog extends StatefulWidget {
  const _SupportReviewDialog({
    required this.client,
    required this.id,
    required this.onSaved,
  });
  final SupabaseClient client;
  final String id;
  final VoidCallback onSaved;

  @override
  State<_SupportReviewDialog> createState() => _SupportReviewDialogState();
}

class _SupportReviewDialogState extends State<_SupportReviewDialog> {
  final _form = GlobalKey<FormState>();
  final _note = TextEditingController();
  late Future<_GameJson> _detail = _read();
  String? _next, _error;
  bool _saving = false;
  bool _needsRefresh = false;

  Future<_GameJson> _read() => _supportRead(
    widget.client,
    'ecosort_support_admin_detail',
    {'report_id': widget.id},
  );

  void _reload() => setState(() {
    _error = null;
    _next = null;
    _needsRefresh = false;
    _detail = _read();
  });

  Map<String, String> _moves(String status) => {
    if (status == 'reviewing')
      'resolved': 'Resolve'
    else
      'reviewing': status == 'new' ? 'Start Review' : 'Reopen for Review',
    if (status != 'closed') 'closed': 'Close',
  };

  Future<void> _save(_GameJson report) async {
    if (_saving ||
        _needsRefresh ||
        _next == null ||
        !_form.currentState!.validate()) {
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.client
          .rpc(
            'ecosort_support_admin_review',
            params: {
              'report_id': widget.id,
              'expected_revision': report['revision'],
              'next_status': _next,
              'review_note': _note.text.trim(),
            },
          )
          .timeout(const Duration(seconds: 15));
      if (!mounted) return;
      widget.onSaved();
      _note.clear();
      setState(() {
        _saving = false;
      });
      _reload();
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _needsRefresh = true;
        _error = error is PostgrestException && error.code == '40001'
            ? 'Another admin updated this report. Reload it before saving your note.'
            : 'The review could not be confirmed. Reload the report to check its status.';
      });
    }
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: AlertDialog(
      title: const Text('Review player report'),
      scrollable: true,
      content: SizedBox(
        width: 590,
        child: FutureBuilder<_GameJson>(
          future: _detail,
          builder: (_, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const LinearProgressIndicator();
            }
            if (!snapshot.hasData) {
              return _ReportUnavailable(
                'This report is unavailable.',
                action: TextButton(
                  onPressed: _reload,
                  child: const Text('Retry'),
                ),
              );
            }
            final data = snapshot.data!;
            final report = _gameObject(data['report']);
            final history = _gameList(data['history'])
                .map(_gameObject)
                .toList();
            final status = report['status'] as String;
            return Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  Text(
                    '${report['title']}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  _supportStatus(status),
                  SelectableText('${report['details']}'),
                  Text(
                    '${report['reporter']} · ${_supportGame(report['game'])} · ${_supportTime(report['submitted_at'])} UTC',
                  ),
                  if (report['app_version'] case final String version)
                    Text('App version $version'),
                  SelectableText(
                    widget.id,
                    style: const TextStyle(color: _muted, fontSize: 12),
                  ),
                  const Divider(),
                  _adminChoiceField(
                    'Next status',
                    _next,
                    _moves(status),
                    (value) => setState(() => _next = value),
                    enabled: !_saving && !_needsRefresh,
                    empty: 'Choose action',
                  ),
                  _supportField(
                    _note,
                    'Internal review note',
                    lines: 3,
                    limit: 500,
                    enabled: !_saving,
                    validate: (value) => _supportLength(value, 5, 500),
                  ),
                  if (_error case final message?)
                    _ReportUnavailable(
                      message,
                      action: TextButton(
                        onPressed: _reload,
                        child: const Text('Reload report'),
                      ),
                    ),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: FilledButton.icon(
                      onPressed: _saving || _needsRefresh || _next == null
                          ? null
                          : () => _save(report),
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: Text(_saving ? 'Saving…' : 'Save review'),
                    ),
                  ),
                  const Divider(),
                  Text(
                    'Review history',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (history.isEmpty) const Text('No reviews yet.'),
                  for (final entry in history)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.history, color: _accent),
                      title: Text(
                        '${_supportStatuses[entry['from_status']]} → ${_supportStatuses[entry['to_status']]}',
                      ),
                      subtitle: SelectableText(
                        '${entry['note']}\n${_supportTime(entry['recorded_at'])} UTC · Admin ${entry['actor'] ?? 'account removed'}',
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Done'),
        ),
      ],
    ),
  );
}

class _PlayerSupportDialog extends StatefulWidget {
  const _PlayerSupportDialog({required this.client, required this.kind});
  final SupabaseClient client;
  final _SupportKind kind;

  @override
  State<_PlayerSupportDialog> createState() => _PlayerSupportDialogState();
}

class _PlayerSupportDialogState extends State<_PlayerSupportDialog> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _title = TextEditingController();
  final _details = TextEditingController();
  final _version = TextEditingController();
  late String? _player = widget.client.auth.currentUser?.id;
  late final StreamSubscription<AuthState> _auth;
  _GameJson? _pending;
  bool _busy = false;
  String? _game, _error, _reference;

  @override
  void initState() {
    super.initState();
    _auth = widget.client.auth.onAuthStateChange.listen((event) {
      final player = event.session?.user.id;
      if (!mounted || player == _player) return;
      _title.clear();
      _details.clear();
      _version.clear();
      setState(() {
        _player = player;
        _game = _error = _reference = null;
        _pending = null;
      });
    });
  }

  @override
  void dispose() {
    unawaited(_auth.cancel());
    for (final field in [_email, _password, _title, _details, _version]) {
      field.dispose();
    }
    super.dispose();
  }

  void _begin() => setState(() {
    _busy = true;
    _error = null;
  });

  Future<void> _signIn() async {
    if (_busy || !_form.currentState!.validate()) return;
    _begin();
    try {
      final password = _password.text;
      _password.clear();
      await widget.client.auth
          .signInWithPassword(email: _email.text.trim(), password: password)
          .timeout(const Duration(seconds: 15));
      await _recordAccess('sign_in');
    } on Exception {
      if (mounted) {
        setState(
          () => _error = 'Could not sign in. Check your confirmed EcoSort player account and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signOut() async {
    if (_busy) return;
    _begin();
    try {
      await _recordAccess('sign_out');
      await widget.client.auth
          .signOut(scope: SignOutScope.local)
          .timeout(const Duration(seconds: 15));
    } on Exception {
      if (mounted) {
        setState(() => _error = 'Could not confirm sign-out. Try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _recordAccess(String event) async {
    if (widget.client.auth.currentSession == null) return;
    try {
      await widget.client.rpc('ecosort_player_access_event', params: {
        'event_name': event, 'app_source': 'Website',
      }).timeout(const Duration(seconds: 2));
    } on Exception {
      // An unavailable audit endpoint must not block account access.
    }
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    final player = _player;
    if (player == null) return;
    final args = _pending ??= {
      'expected_player': player,
      'request_key': _supportRequestId(),
      'report_kind': widget.kind.name,
      'subject': _title.text.trim(),
      'description': _details.text.trim(),
      'game_mode': _game,
      'version_label': _version.text.trim(),
    };
    _begin();
    try {
      final id = await widget.client
          .rpc('ecosort_support_submit', params: args)
          .timeout(const Duration(seconds: 15));
      if (id is! String || id.isEmpty) {
        throw const FormatException('Missing support report reference');
      }
      if (mounted && _player == player) setState(() => _reference = id);
    } on Exception catch (error) {
      if (!mounted || _player != player) return;
      setState(() {
        final code = error is PostgrestException ? error.code : null;
        if (code == '42501' || code == '22023' || code == '54000') {
          _pending = null;
        }
        _error = switch (code) {
          '42501' =>
            'Sign in with a confirmed EcoSort player account to send a report.',
          '54000' =>
            'You have reached the hourly report limit. Try again later.',
          '22023' => 'Check the report fields and try again.',
          'PGRST202' => 'Online support is not available on this project yet.',
          _ => 'Submission could not be confirmed. Retry to check or send the same report.',
        };
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = _player != null;
    final editable = !_busy && _pending == null;
    final sent = _reference != null;
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        icon: Icon(widget.kind.icon, color: _accent),
        title: Text(widget.kind.action),
        scrollable: true,
        content: SizedBox(
          width: 480,
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                if (sent) ...[
                  const _AdminNotice(
                    'Your report was sent to EcoSort support.',
                    inline: true,
                  ),
                  const Text('Report reference'),
                  SelectableText(_reference!),
                ] else if (signedIn) ...[
                  const Text(
                    'Your submission is shared with EcoSort support. Leave out passwords and personal information.',
                  ),
                  _supportField(
                    _title,
                    'Subject',
                    limit: 100,
                    enabled: editable,
                    validate: (value) => _supportLength(value, 5, 100),
                  ),
                  _supportField(
                    _details,
                    widget.kind == _SupportKind.bug
                        ? 'What happened?'
                        : 'Your feedback',
                    hint: widget.kind == _SupportKind.bug
                        ? 'Include the level and steps to reproduce, if known.'
                        : null,
                    lines: 4,
                    limit: 2000,
                    enabled: editable,
                    validate: (value) => _supportLength(value, 15, 2000),
                  ),
                  _adminChoiceField(
                    'Game',
                    _game,
                    {
                      for (final game in _ManagedGame.values)
                        game.name: game.nameOnMenu,
                    },
                    (value) => setState(() => _game = value),
                    enabled: editable,
                    empty: 'General',
                  ),
                  _supportField(
                    _version,
                    'App version (optional)',
                    limit: 40,
                    enabled: editable,
                  ),
                ] else ...[
                  const Text(
                    'Sign in with the same EcoSort player account you use on Android.',
                  ),
                  TextFormField(
                    controller: _email,
                    enabled: !_busy,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    decoration: const InputDecoration(
                      labelText: 'Player email',
                    ),
                    validator: (value) => value?.trim().contains('@') == true
                        ? null
                        : 'Enter your player email.',
                  ),
                  TextFormField(
                    controller: _password,
                    enabled: !_busy,
                    obscureText: true,
                    autofillHints: const [AutofillHints.password],
                    decoration: const InputDecoration(labelText: 'Password'),
                    validator: (value) => value?.isNotEmpty == true
                        ? null
                        : 'Enter your password.',
                    onFieldSubmitted: (_) => _signIn(),
                  ),
                ],
                if (_busy) const LinearProgressIndicator(),
                if (_error case final message?) _ReportUnavailable(message),
              ],
            ),
          ),
        ),
        actions: [
          if (signedIn)
            TextButton(
              onPressed: _busy ? null : _signOut,
              child: const Text('Sign out of web'),
            ),
          TextButton(
            onPressed: _busy ? null : () => Navigator.of(context).pop(),
            child: Text(sent ? 'Done' : 'Cancel'),
          ),
          if (!sent)
            FilledButton(
              onPressed: _busy
                  ? null
                  : signedIn
                  ? _submit
                  : _signIn,
              child: Text(
                signedIn
                    ? (_pending == null ? 'Send report' : 'Retry submission')
                    : 'Sign in',
              ),
            ),
        ],
      ),
    );
  }
}

String _supportRequestId() {
  final random = math.Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-'
      '${hex.substring(16, 20)}-${hex.substring(20)}';
}

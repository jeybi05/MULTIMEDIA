part of '../../main.dart';

Future<String?> _operationalReason(BuildContext context, String title) async {
  var reason = '';
  return showDialog<String>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text(title),
      content: TextField(
        autofocus: true,
        maxLength: 500,
        decoration: const InputDecoration(labelText: 'Reason'),
        onChanged: (text) => reason = text.trim(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (reason.isNotEmpty) Navigator.pop(dialog, reason);
          },
          child: const Text('Confirm'),
        ),
      ],
    ),
  );
}

class _LiveOperations extends StatefulWidget {
  const _LiveOperations({
    super.key,
    required this.client,
    required this.openDownloads,
    required this.versionsOnly,
  });
  final SupabaseClient client;
  final VoidCallback openDownloads;
  final bool versionsOnly;

  @override
  State<_LiveOperations> createState() => _LiveOperationsState();
}

class _LiveOperationsState extends State<_LiveOperations> {
  late Future<_GameJson> _request = _read();

  Future<_GameJson> _read() =>
      _contentRpc(widget.client, 'ecosort_operations_admin');

  void _refresh() {
    final request = _read();
    setState(() {
      _request = request;
    });
  }

  @override
  Widget build(BuildContext context) => _workspaceCard(
    icon: widget.versionsOnly ? Icons.system_update : Icons.settings_outlined,
    title: widget.versionsOnly ? 'Android Release' : 'Global Settings',
    description: widget.versionsOnly
        ? 'View the published APK and minimum Android version.'
        : 'Manage maintenance and Android release information.',
    child: FutureBuilder<_GameJson>(
      future: _request,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const LinearProgressIndicator();
        }
        if (snapshot.data case final data?) {
          final settings = _gameObject(data['settings']);
          final release = _gameObject(data['release']);
          if (widget.versionsOnly) {
            final minimum = _contentLabel(settings['minimum_android_version']);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                _AndroidReleaseDetails(
                  release: release,
                  openDownloads: widget.openDownloads,
                  minimum: minimum,
                ),
                TextButton.icon(
                  onPressed: _refresh,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Refresh'),
                ),
              ],
            );
          }
          return _OperationsForm(
            key: ValueKey(settings['revision']),
            client: widget.client,
            settings: settings,
            release: release,
            refresh: _refresh,
            openDownloads: widget.openDownloads,
          );
        }
        return _ReportUnavailable(
          widget.versionsOnly
              ? 'Android release information is unavailable.'
              : 'Operational settings are unavailable.',
          action: TextButton(onPressed: _refresh, child: const Text('Retry')),
        );
      },
    ),
  );
}

class _OperationsForm extends StatefulWidget {
  const _OperationsForm({
    super.key,
    required this.client,
    required this.settings,
    required this.release,
    required this.refresh,
    required this.openDownloads,
  });
  final SupabaseClient client;
  final _GameJson settings, release;
  final VoidCallback refresh, openDownloads;

  @override
  State<_OperationsForm> createState() => _OperationsFormState();
}

class _OperationsFormState extends State<_OperationsForm> {
  late bool _maintenance = widget.settings['maintenance'] == true;
  late final _notice = TextEditingController(
    text: _contentLabel(widget.settings['maintenance_message']),
  );
  late final _minimum = TextEditingController(
    text: _contentLabel(widget.settings['minimum_android_version']),
  );
  final _reason = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _notice.dispose();
    _minimum.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_reason.text.trim().isEmpty || _notice.text.trim().isEmpty) {
      setState(
        () => _error =
            'Enter a maintenance message and a reason for this change.',
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _contentRpc(widget.client, 'ecosort_operations_save', {
        'expected_revision': widget.settings['revision'],
        'enabled': _maintenance,
        'notice': _notice.text,
        'minimum_version': _minimum.text,
        'change_reason': _reason.text,
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Settings saved.')));
      widget.refresh();
    } on Exception catch (error) {
      if (mounted) setState(() => _error = _contentError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: [
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Maintenance mode'),
        subtitle: const Text(
          'Pauses new pilot quizzes, campaign uploads, Shop purchases, and reward claims.',
        ),
        value: _maintenance,
        onChanged: _busy
            ? null
            : (value) => setState(() => _maintenance = value),
      ),
      TextField(
        controller: _notice,
        enabled: !_busy,
        maxLength: 500,
        maxLines: 2,
        decoration: const InputDecoration(
          labelText: 'Player maintenance message',
        ),
      ),
      TextField(
        controller: _minimum,
        enabled: !_busy,
        maxLength: 32,
        decoration: const InputDecoration(
          labelText: 'Minimum Android version (optional)',
          helperText: 'Advisory version information',
          hintText: '0.1.0',
        ),
      ),
      TextField(
        controller: _reason,
        enabled: !_busy,
        maxLength: 500,
        decoration: const InputDecoration(labelText: 'Reason for change'),
      ),
      if (_error case final error?)
        Text(
          error,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      Wrap(
        spacing: 10,
        runSpacing: 8,
        children: [
          FilledButton(
            onPressed: _busy ? null : _save,
            child: const Text('Save Settings'),
          ),
          TextButton(
            onPressed: _busy ? null : widget.refresh,
            child: const Text('Refresh'),
          ),
        ],
      ),
      const Divider(),
      _AndroidReleaseDetails(
        release: widget.release,
        openDownloads: widget.openDownloads,
      ),
    ],
  );
}

class _AndroidReleaseDetails extends StatelessWidget {
  const _AndroidReleaseDetails({
    required this.release,
    required this.openDownloads,
    this.minimum,
  });

  final _GameJson release;
  final VoidCallback openDownloads;
  final String? minimum;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Text('Published Android release', style: textTheme.titleMedium),
        if (release['version'] case final String version)
          Text('Version $version')
        else
          const Text('No Android release has been published.'),
        if (release['notes'] case final String notes when notes.isNotEmpty) ...[
          Text('Release notes', style: textTheme.titleMedium),
          Text(notes),
        ],
        if (minimum case final version?) ...[
          Text('Minimum Android version', style: textTheme.titleMedium),
          Text(
            version.isEmpty
                ? 'Advisory minimum is unset.'
                : '$version (advisory)',
          ),
        ],
        OutlinedButton.icon(
          onPressed: openDownloads,
          icon: const Icon(Icons.file_download_outlined),
          label: const Text('Manage Downloads'),
        ),
      ],
    );
  }
}

class _LiveSecurity extends StatefulWidget {
  const _LiveSecurity({super.key, required this.client, required this.audit});
  final SupabaseClient client;
  final bool audit;

  @override
  State<_LiveSecurity> createState() => _LiveSecurityState();
}

class _LiveSecurityState extends State<_LiveSecurity> {
  static const _groups = {
    'access': 'Player sign-in and sign-out',
    'game': 'Gameplay and level progress',
    'shop': 'Purchases and equipment',
    'rewards': 'Achievements and challenges',
    'support': 'Support activity',
    'player': 'Player profiles and account actions',
    'wallet': 'EcoCoins and adjustments',
    'admin': 'Admin accounts and access',
    'maintenance': 'Maintenance',
    'settings': 'Settings',
    'content': 'Content and notifications',
    'configuration': 'Game configuration',
    'ranking': 'Ranking moderation',
  };
  final _search = TextEditingController();
  final _accountId = TextEditingController();
  String? _group;
  String _term = '';
  int _offset = 0;
  bool _busy = false;
  late Future<_GameJson> _request = _read();

  Future<_GameJson> _read() => widget.audit
      ? _contentRpc(widget.client, 'ecosort_security_audit', {
          'action_group': _group,
          'search_term': _term,
          'page_offset': _offset,
        })
      : _contentRpc(widget.client, 'ecosort_admin_accounts');

  @override
  void dispose() {
    _search.dispose();
    _accountId.dispose();
    super.dispose();
  }

  void _refresh({int? offset}) => setState(() {
    if (offset != null) _offset = offset;
    _request = _read();
  });

  Future<void> _role(String target, bool enabled) async {
    if (_busy) return;
    if (!RegExp(r'^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$')
        .hasMatch(target)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Enter the account UUID.')));
      return;
    }
    final reason = await _operationalReason(
      context,
      enabled ? 'Grant admin access' : 'Revoke admin access',
    );
    if (!mounted || reason == null) return;
    setState(() => _busy = true);
    try {
      await widget.client
          .rpc(
            'ecosort_admin_role',
            params: {
              'target': target,
              'enabled': enabled,
              'change_reason': reason,
            },
          )
          .timeout(const Duration(seconds: 12));
      if (mounted) {
        _accountId.clear();
        _refresh();
      }
    } on Exception catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(_contentError(error))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _createAccount() async {
    if (_busy) return;
    final created = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _CreateAdminDialog(client: widget.client),
    );
    if (mounted && created == true) {
      _refresh();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Administrator account created.')),
      );
    }
  }

  Widget _accounts(_GameJson data) {
    final canManage = data['canManage'] == true;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        if (canManage)
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton.icon(
                onPressed: _busy ? null : _createAccount,
                icon: const Icon(Icons.person_add_outlined),
                label: const Text('Create Admin Account'),
              ),
              SizedBox(
                width: 310,
                child: TextField(
                  controller: _accountId,
                  decoration: const InputDecoration(
                    labelText: 'Confirmed account UUID',
                  ),
                ),
              ),
              OutlinedButton(
                onPressed: _busy
                    ? null
                    : () => _role(_accountId.text.trim(), true),
                child: const Text('Grant Admin'),
              ),
            ],
          )
        else
          const Text('Permission changes require an administrator owner.'),
        for (final account in _contentRows(data['accounts']))
          ListTile(
            title: Text(_contentLabel(account['email'])),
            subtitle: Text(
              account['owner'] == true ? 'Owner' : 'Administrator',
            ),
            trailing: canManage && account['owner'] != true
                ? TextButton(
                    onPressed: _busy
                        ? null
                        : () => _role(_contentLabel(account['id']), false),
                    child: const Text('Revoke'),
                  )
                : null,
          ),
      ],
    );
  }

  void _details(_GameJson event) {
    const encoder = JsonEncoder.withIndent('  ');
    showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Audit event'),
        content: SizedBox(
          width: 450,
          child: SingleChildScrollView(
            child: SelectableText(encoder.convert(event)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _audit(_GameJson data) {
    final events = _contentRows(data['events']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        if (events.isEmpty) const Text('No audit events match these filters.'),
        for (final event in events) _auditRow(event),
        Wrap(
          spacing: 8,
          children: [
            TextButton(
              onPressed: _offset == 0
                  ? null
                  : () => _refresh(offset: _offset - 25),
              child: const Text('Previous'),
            ),
            TextButton(
              onPressed: data['hasMore'] == true
                  ? () => _refresh(offset: _offset + 25)
                  : null,
              child: const Text('Next'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _auditRow(_GameJson event) {
    final action = _contentLabel(event['action']);
    final actorId = _contentLabel(event['actor']);
    final name = _contentLabel(event['actor_name']).trim();
    final entity = _contentLabel(event['entity']);
    final role = action.startsWith('admin.') ? 'Admin' : 'Account';
    return InkWell(
      onTap: () => _details(event),
      child: _AuditTrailRow(
        date: _adminManilaDate(context, event['recorded_at']) ?? '',
        action: _auditAction(action),
        actor: name.isNotEmpty
            ? name
            : actorId.isEmpty
            ? 'Account unavailable'
            : '$role ${_auditShortId(actorId)}',
        actorId: actorId.isEmpty ? null : actorId,
        entity: entity.isEmpty ? null : entity,
        result: _auditWords(_contentLabel(event['outcome'])),
      ),
    );
  }

  String _auditAction(String action) => switch (action) {
    'admin.sign_in' => 'Admin signed in',
    'admin.permission' => 'Admin permissions updated',
    'economy.rank_name' => 'Rank name updated',
    'economy.reward_rules' => 'Reward rules updated',
    'access.sign_in' => 'Player signed in',
    'access.sign_out' => 'Player requested sign-out',
    'game.level_cleared' => 'Campaign level cleared',
    'game.level_attempted' => 'Campaign attempt recorded',
    'game.player_level_up' => 'Player level increased',
    'game.quiz_submitted' => 'Quiz answer submitted',
    'shop.purchase' => 'Cosmetic purchased',
    'shop.equipment' => 'Equipment changed',
    'player.account_created' => 'Player account created',
    'player.profile_updated' => 'Player profile updated',
    'wallet.coins_earned' => 'EcoCoins earned',
    'rewards.achievement_unlocked' => 'Achievement unlocked',
    'rewards.achievement_claimed' => 'Achievement reward claimed',
    'rewards.daily_claimed' => 'Daily challenge reward claimed',
    'rewards.bonus_claimed' => 'Daily bonus claimed',
    'rewards.featured_honor' => 'Featured honor changed',
    'support.report_submitted' => 'Support report submitted',
    'support.player_replied' => 'Player replied to support',
    'support.support_replied' => 'Support replied to player',
    'support.status_changed' => 'Support report status changed',
    'content.notification_sent' => 'Notification sent',
    _ => _auditWords(action),
  };

  String _auditWords(String key) {
    final words = key.replaceAll(RegExp(r'[._-]+'), ' ').trim();
    return words.isEmpty
        ? ''
        : '${words[0].toUpperCase()}${words.substring(1)}';
  }

  String _auditShortId(String id) => id.length > 8 ? id.substring(0, 8) : id;

  @override
  Widget build(BuildContext context) => _workspaceCard(
    icon: widget.audit
        ? Icons.history_rounded
        : Icons.admin_panel_settings_outlined,
    title: widget.audit ? 'Audit Logs' : 'Administrator Accounts',
    description: widget.audit
        ? 'Review synced player activity and recorded administrative changes.'
        : 'Review administrator grants and owner permissions.',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        if (widget.audit)
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              _adminChoiceField('Activity type', _group, _groups,
                  (value) {
                    _group = value;
                    _refresh(offset: 0);
                  },
                empty: 'All actions',
              ),
              SizedBox(
                width: 290,
                child: TextField(
                  controller: _search,
                  maxLength: 100,
                  decoration: const InputDecoration(
                    labelText: 'Search username, action, or ID',
                    counterText: '',
                  ),
                  onSubmitted: (_) {
                    _term = _search.text.trim();
                    _refresh(offset: 0);
                  },
                ),
              ),
              FilledButton.icon(
                onPressed: () {
                  _term = _search.text.trim();
                  _refresh(offset: 0);
                },
                icon: const Icon(Icons.search, size: 18),
                label: const Text('Search'),
              ),
              IconButton(tooltip: 'Refresh audit logs', onPressed: () => _refresh(offset: 0), icon: const Icon(Icons.refresh)),
            ],
          ),
        FutureBuilder<_GameJson>(
          future: _request,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const LinearProgressIndicator();
            }
            if (snapshot.data case final data?) {
              return widget.audit ? _audit(data) : _accounts(data);
            }
            return _ReportUnavailable(
              'Security records are unavailable.',
              action: TextButton(
                onPressed: _refresh,
                child: const Text('Retry'),
              ),
            );
          },
        ),
      ],
    ),
  );
}

class _AdminRecovery extends StatefulWidget {
  const _AdminRecovery({required this.client, required this.email});
  final SupabaseClient client;
  final String email;

  @override
  State<_AdminRecovery> createState() => _AdminRecoveryState();
}

class _AdminRecoveryState extends State<_AdminRecovery> {
  late final _email = TextEditingController(text: widget.email);
  final _code = TextEditingController();
  final _password = TextEditingController();
  bool _sent = false;
  bool _busy = false;
  String? _message;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    if (!email.contains('@') ||
        (_sent && (_code.text.trim().isEmpty || _password.text.length < 12))) {
      setState(
        () => _message = 'Check the email and recovery code. Use at least 12 password characters.',
      );
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    var recovered = false;
    try {
      if (!_sent) {
        await widget.client.auth.resetPasswordForEmail(email);
        if (mounted) {
          setState(() {
            _sent = true;
            _message = 'If this address can recover an account, check its inbox for the code.';
          });
        }
        return;
      }
      final response = await widget.client.auth.verifyOTP(
        email: email,
        token: _code.text.trim(),
        type: OtpType.recovery,
      );
      recovered = response.session != null;
      if (!recovered) throw StateError('No recovery session');
      await _contentRpc(widget.client, 'ecosort_operations_admin');
      await widget.client.auth.updateUser(
        UserAttributes(password: _password.text),
      );
      await widget.client.auth.signOut();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Password updated. Please sign in.')),
        );
        Navigator.pop(context);
      }
    } on Exception {
      if (recovered) {
        try {
          await widget.client.auth.signOut();
        } on AuthException {
          /* The route remains locked. */
        }
      }
      if (mounted) {
        setState(
          () => _message = 'Recovery could not be completed. Check the code or request a new one.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Recover administrator password'),
    content: SizedBox(
      width: 420,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            TextField(
              controller: _email,
              enabled: !_busy && !_sent,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Admin email'),
            ),
            if (_sent) ...[
              TextField(
                controller: _code,
                enabled: !_busy,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Recovery code'),
              ),
              TextField(
                controller: _password,
                enabled: !_busy,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'New password'),
              ),
            ],
            if (_message case final message?) Text(message),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _busy ? null : () => Navigator.pop(context),
        child: const Text('Close'),
      ),
      FilledButton(
        onPressed: _busy ? null : _submit,
        child: Text(_sent ? 'Update password' : 'Send recovery code'),
      ),
    ],
  );
}

class _CreateAdminDialog extends StatefulWidget {
  const _CreateAdminDialog({required this.client});
  final SupabaseClient client;

  @override
  State<_CreateAdminDialog> createState() => _CreateAdminDialogState();
}

class _CreateAdminDialogState extends State<_CreateAdminDialog> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _name = TextEditingController();
  final _password = TextEditingController();
  final _reason = TextEditingController(text: 'Added via Web Admin');
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final controller in [_email, _name, _password, _reason]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.client.functions
          .invoke(
            'create-admin',
            body: {
              'email': _email.text.trim(),
              'full_name': _name.text.trim(),
              'password': _password.text,
              'reason': _reason.text.trim(),
            },
          )
          .timeout(const Duration(seconds: 20));
      if (mounted) Navigator.pop(context, true);
    } on FunctionException catch (error) {
      final details = error.details;
      final message = details is Map && details['message'] is String
          ? details['message'] as String
          : 'Could not create the administrator account.';
      if (mounted) {
        setState(() {
          _busy = false;
          _error = message;
        });
      }
    } on Exception {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'The request could not be completed. Please retry.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Create Administrator Account'),
    content: SizedBox(
      width: 420,
      child: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              TextFormField(
                controller: _email,
                enabled: !_busy,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email address'),
                validator: (value) {
                  final text = (value ?? '').trim();
                  return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(text)
                      ? null
                      : 'Enter a valid email address.';
                },
              ),
              TextFormField(
                controller: _name,
                enabled: !_busy,
                maxLength: 100,
                decoration: const InputDecoration(labelText: 'Display name'),
                validator: (value) => (value?.trim().isEmpty ?? true)
                    ? 'Enter a display name.'
                    : null,
              ),
              TextFormField(
                controller: _password,
                enabled: !_busy,
                obscureText: true,
                maxLength: 72,
                decoration: const InputDecoration(
                  labelText: 'Temporary password (min 8 chars)',
                ),
                validator: (value) => (value ?? '').length < 8
                    ? 'Enter at least 8 characters.'
                    : null,
              ),
              TextFormField(
                controller: _reason,
                enabled: !_busy,
                maxLength: 500,
                decoration: const InputDecoration(labelText: 'Audit reason'),
                validator: (value) => (value?.trim().isEmpty ?? true)
                    ? 'Enter an audit reason.'
                    : null,
              ),
              if (_error case final error?)
                Text(
                  error,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              if (_busy) const LinearProgressIndicator(),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _busy ? null : () => Navigator.pop(context, false),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _busy ? null : _submit,
        child: const Text('Create Admin'),
      ),
    ],
  );
}

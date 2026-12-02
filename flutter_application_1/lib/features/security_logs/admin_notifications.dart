part of '../../main.dart';

Future<List<_GameJson>> _readAdminNotifications(SupabaseClient client) async =>
    _contentRows(
      await client
          .rpc('ecosort_notifications', params: {'inbox': 'admin'})
          .timeout(const Duration(seconds: 12)),
    );

Iterable<String> _unreadNotificationIds(List<_GameJson> rows) => rows
    .where((row) => row['is_read'] == false)
    .map((row) => row['id'])
    .whereType<String>();

class AdminNotificationButton extends StatefulWidget {
  const AdminNotificationButton({
    super.key,
    required this.client,
    required this.openAudit,
    this.showLabel = false,
  });

  final SupabaseClient? client;
  final VoidCallback openAudit;
  final bool showLabel;

  @override
  State<AdminNotificationButton> createState() =>
      _AdminNotificationButtonState();
}

class _AdminNotificationButtonState extends State<AdminNotificationButton> {
  final Set<String> _unread = {};
  Timer? _poll;
  int _refreshGeneration = 0;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    _startPolling();
  }

  @override
  void didUpdateWidget(AdminNotificationButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.client != widget.client) {
      _unread.clear();
      _refreshGeneration++;
      _checking = false;
      _startPolling();
    }
  }

  void _startPolling() {
    _poll?.cancel();
    if (widget.client == null) return;
    unawaited(_refresh());
    _poll = Timer.periodic(const Duration(seconds: 30), (_) {
      final lifecycle = WidgetsBinding.instance.lifecycleState;
      if (lifecycle == null || lifecycle == AppLifecycleState.resumed) {
        unawaited(_refresh());
      }
    });
  }

  Future<void> _refresh() async {
    final client = widget.client;
    if (client == null || _checking) return;
    _checking = true;
    final generation = ++_refreshGeneration;
    try {
      final rows = await _readAdminNotifications(client);
      if (!mounted || generation != _refreshGeneration) return;
      setState(() {
        _unread
          ..clear()
          ..addAll(_unreadNotificationIds(rows));
      });
    } on Exception {
      // Keep the last confirmed unread count on a temporary connection error.
    } finally {
      if (generation == _refreshGeneration) _checking = false;
    }
  }

  void _markRead(String id) {
    if (!mounted) return;
    _refreshGeneration++;
    _checking = false;
    setState(() => _unread.remove(id));
    unawaited(_refresh());
  }

  void _afterClear(List<_GameJson> rows) {
    if (!mounted) return;
    _refreshGeneration++;
    _checking = false;
    setState(() {
      _unread
        ..clear()
        ..addAll(_unreadNotificationIds(rows));
    });
  }

  Future<void> _open() async {
    await showDialog<void>(
      context: context,
      builder: (_) => _AdminNotificationsDialog(
        client: widget.client,
        openAudit: widget.openAudit,
        onRead: _markRead,
        onClear: _afterClear,
      ),
    );
    if (mounted) unawaited(_refresh());
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = _unread.length;
    final bell = IconButton(
      tooltip: count == 0
          ? 'Notifications'
          : count == 50
          ? '50 or more unread notifications'
          : '$count unread notification${count == 1 ? '' : 's'}',
      onPressed: _open,
      icon: Badge(
        isLabelVisible: count > 0,
        backgroundColor: const Color(0xFFB42318),
        textColor: Colors.white,
        label: Text(count == 50 ? '50+' : '$count'),
        child: Icon(
          count > 0
              ? Icons.notifications_active_rounded
              : Icons.notifications_none_rounded,
          color: count > 0 ? const Color(0xFFB42318) : _accent,
          size: 21,
        ),
      ),
    );
    if (!widget.showLabel || count == 0) return bell;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'New notifications',
          style: TextStyle(
            color: Color(0xFFB42318),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        bell,
      ],
    );
  }
}

class _AdminNotificationsDialog extends StatefulWidget {
  const _AdminNotificationsDialog({
    required this.client,
    required this.openAudit,
    required this.onRead,
    required this.onClear,
  });
  final SupabaseClient? client;
  final VoidCallback openAudit;
  final ValueChanged<String> onRead;
  final ValueChanged<List<_GameJson>> onClear;

  @override
  State<_AdminNotificationsDialog> createState() =>
      _AdminNotificationsDialogState();
}

class _AdminNotificationsDialogState extends State<_AdminNotificationsDialog> {
  late Future<Object?>? _feed = widget.client == null ? null : _read();
  bool _opening = false, _clearing = false;

  Future<List<_GameJson>> _read() => _readAdminNotifications(widget.client!);

  void _refresh() => setState(() {
    _feed = _read();
  });

  Future<void> _clear() async {
    setState(() => _clearing = true);
    try {
      final rows = _contentRows(
        await widget.client!
            .rpc('ecosort_notifications_clear', params: {'inbox': 'admin'})
            .timeout(const Duration(seconds: 12)),
      );
      if (!mounted) return;
      widget.onClear(rows);
      final feed = Future.value(rows);
      setState(() {
        _feed = feed;
      });
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not clear notifications. Try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _clearing = false);
    }
  }

  Future<void> _open(_GameJson notice) async {
    if (_opening) return;
    setState(() => _opening = true);
    final client = widget.client!;
    try {
      await client
          .rpc(
            'ecosort_notification_read',
            params: {'inbox': 'admin', 'notice_id': notice['id']},
          )
          .timeout(const Duration(seconds: 8));
      if (notice['id'] case final String id) widget.onRead(id);
    } on Exception {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not mark the notification as read.'),
        ),
      );
    }
    if (!mounted) return;
    if (notice['report_id'] case final String reportId) {
      await showDialog<void>(
        context: context,
        builder: (_) =>
            _SupportConversationDialog(client: client, reportId: reportId),
      );
      if (mounted) {
        _opening = false;
        _refresh();
      }
    } else {
      Navigator.of(context).pop();
      widget.openAudit();
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Notifications'),
    content: SizedBox(
      width: 554,
      height: 400,
      child: _feed == null
          ? const Center(child: Text('Connect Supabase to view notifications.'))
          : FutureBuilder<Object?>(
              future: _feed,
              builder: (_, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: TextButton(
                      onPressed: _refresh,
                      child: Text(
                        snapshot.error is PostgrestException &&
                                (snapshot.error as PostgrestException).code ==
                                    'PGRST202'
                            ? 'Notifications migration required. Retry'
                            : 'Could not load notifications. Retry',
                      ),
                    ),
                  );
                }
                final notices = _contentRows(snapshot.data);
                if (notices.isEmpty) {
                  return const Center(child: Text('No recent notifications.'));
                }
                return ListView.separated(
                  itemCount: notices.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, index) {
                    final notice = notices[index];
                    return _AdminNotificationRow(
                      notice: notice,
                      onTap: _opening || _clearing ? null : () => _open(notice),
                    );
                  },
                );
              },
            ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Close'),
      ),
      if (widget.client case final client?) ...[
        TextButton(
          onPressed: _opening || _clearing ? null : _clear,
          child: Text(_clearing ? 'Clearing…' : 'Clear all'),
        ),
        TextButton(
          onPressed: _opening || _clearing ? null : _refresh,
          child: const Text('Refresh'),
        ),
        FilledButton.icon(
          onPressed: () async {
            await showDialog<void>(
              context: context,
              barrierDismissible: false,
              builder: (_) => _SendPlayerNotification(client: client),
            );
          },
          icon: const Icon(Icons.send_outlined),
          label: const Text('Notify players'),
        ),
      ],
    ],
  );
}

class _AdminNotificationRow extends StatelessWidget {
  const _AdminNotificationRow({required this.notice, this.onTap});

  final _GameJson notice;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final unread = notice['is_read'] != true;
    final id = _contentLabel(notice['id']);
    final icon = switch (id.split(':').first) {
      'support-report' => Icons.support_agent_outlined,
      'support-reply' => Icons.forum_outlined,
      'game' => Icons.flag_outlined,
      'eco' => Icons.shopping_bag_outlined,
      _ => Icons.notifications_none_rounded,
    };
    final body = _contentLabel(notice['body']).trim();
    final date = _adminManilaDate(context, notice['created_at']);
    final theme = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(12);
    return Material(
      color: unread ? const Color(0xFFEAF5EF) : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: unread ? const Color(0xFFCDE5D7) : _border),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Padding(
          padding: const EdgeInsets.all(11),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: unread
                    ? const Color(0xFFD8EBE1)
                    : _AdminTone.neutral.background,
                foregroundColor: _accent,
                child: Icon(icon, size: 17),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 3,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          _contentLabel(notice['title']),
                          style: theme.titleSmall?.copyWith(
                            fontWeight: unread
                                ? FontWeight.w800
                                : FontWeight.w600,
                          ),
                        ),
                        if (unread)
                          Badge(
                            label: const Text('Unread'),
                            backgroundColor: const Color(0xFFD8EBE1),
                            textColor: _accent,
                          ),
                      ],
                    ),
                    if (body.isNotEmpty) Text(body, style: theme.bodyMedium),
                    if (date != null)
                      Text(
                        date,
                        style: theme.bodySmall?.copyWith(color: _muted),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SendPlayerNotification extends StatefulWidget {
  const _SendPlayerNotification({required this.client});
  final SupabaseClient client;

  @override
  State<_SendPlayerNotification> createState() =>
      _SendPlayerNotificationState();
}

class _SendPlayerNotificationState extends State<_SendPlayerNotification> {
  final _form = GlobalKey<FormState>();
  final _player = TextEditingController();
  final _title = TextEditingController();
  final _message = TextEditingController();
  String? _requestKey, _error;
  bool _all = false, _sending = false;

  @override
  void dispose() {
    _player.dispose();
    _title.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_sending || !_form.currentState!.validate()) return;
    final key = _requestKey ??= _supportRequestId();
    setState(() {
      _error = null;
      _sending = true;
    });
    try {
      await widget.client
          .rpc(
            'ecosort_notify_players',
            params: {
              'target_player': _all ? null : _player.text.trim(),
              'request_key': key,
              'title': _title.text.trim(),
              'body': _message.text.trim(),
            },
          )
          .timeout(const Duration(seconds: 12));
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Notification sent to the player inbox.')),
      );
      Navigator.of(context).pop();
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = switch (error) {
          PostgrestException(code: '22023') =>
            'Check the player ID and message fields.',
          PostgrestException(code: 'PGRST202') =>
            'This project needs the Notifications migration.',
          _ => 'Delivery could not be confirmed. Retry the same message.',
        };
        if (error is PostgrestException &&
            const {'22023', 'PGRST202', '42501'}.contains(error.code)) {
          _requestKey = null;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final editable = !_sending && _requestKey == null;
    return PopScope(
      canPop: !_sending,
      child: AlertDialog(
        title: const Text('Notify players'),
        scrollable: true,
        content: SizedBox(
          width: 480,
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Send to all signed-in players'),
                  value: _all,
                  onChanged: editable
                      ? (value) => setState(() => _all = value)
                      : null,
                ),
                if (!_all)
                  _supportField(
                    _player,
                    'Player account UUID',
                    enabled: editable,
                    validate: (value) =>
                        RegExp(
                          r'^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$',
                        ).hasMatch(value?.trim() ?? '')
                        ? null
                        : 'Enter the player account UUID.',
                  ),
                _supportField(
                  _title,
                  'Title',
                  enabled: editable,
                  limit: 100,
                  validate: (value) => _supportLength(value, 4, 100),
                ),
                _supportField(
                  _message,
                  'Message',
                  enabled: editable,
                  lines: 4,
                  limit: 600,
                  validate: (value) => _supportLength(value, 4, 600),
                ),
                if (_error case final error?)
                  Text(error, style: const TextStyle(color: _playerRed)),
                if (_sending) const LinearProgressIndicator(),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _sending ? null : () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: _sending ? null : _send,
            child: Text(
              _requestKey != null
                  ? 'Retry send'
                  : _all
                  ? 'Send to all players'
                  : 'Send notification',
            ),
          ),
        ],
      ),
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase/supabase.dart';

import '../settings/data/support_report_gateway.dart';
import '../settings/screens/support_conversations_screen.dart';
import '../theme/game_theme.dart';

Future<List<Map<String, dynamic>>> _playerInbox(
  SupabaseClient client, {
  bool clear = false,
}) async {
  final Object? response = await client
      .rpc(
        clear ? 'ecosort_notifications_clear' : 'ecosort_notifications',
        params: {'inbox': 'player'},
      )
      .timeout(const Duration(seconds: 12));
  if (response is! List) {
    throw const FormatException('Invalid inbox response');
  }
  return response.whereType<Map<String, dynamic>>().toList();
}

class PlayerNotificationButton extends StatefulWidget {
  const PlayerNotificationButton({
    required this.client,
    required this.playerId,
    super.key,
  });

  final SupabaseClient client;
  final String playerId;

  @override
  State<PlayerNotificationButton> createState() =>
      _PlayerNotificationButtonState();
}

class _PlayerNotificationButtonState extends State<PlayerNotificationButton> {
  late final Timer _poll;
  late final StreamSubscription<AuthState> _auth;
  int _unread = 0, _generation = 0;
  bool _loading = false;
  bool get _current =>
      widget.client.auth.currentSession?.user.id == widget.playerId;

  @override
  void initState() {
    super.initState();
    _auth = widget.client.auth.onAuthStateChange.listen((_) {
      if (!mounted) return;
      if (!_current) {
        _generation++;
        _loading = false;
        setState(() => _unread = 0);
      } else {
        unawaited(_refresh());
      }
    });
    _poll = Timer.periodic(const Duration(seconds: 30), (_) {
      if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed &&
          ModalRoute.of(context)?.isCurrent == true) {
        unawaited(_refresh());
      }
    });
    unawaited(_refresh());
  }

  Future<void> _refresh() async {
    if (!_current || _loading) return;
    _loading = true;
    final generation = ++_generation;
    try {
      final rows = await _playerInbox(widget.client);
      if (mounted && _current && generation == _generation) {
        setState(
          () => _unread = rows.where((r) => r['is_read'] == false).length,
        );
      }
    } on Exception {
      // Keep the last confirmed count during a connection failure.
    } finally {
      if (generation == _generation) _loading = false;
    }
  }

  Future<void> _open() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => PlayerNotificationsScreen(
          client: widget.client,
          playerId: widget.playerId,
        ),
      ),
    );
    if (!mounted) return;
    _generation++;
    _loading = false;
    unawaited(_refresh());
  }

  @override
  void dispose() {
    _poll.cancel();
    unawaited(_auth.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: _unread == 0
        ? 'Notifications'
        : _unread == 50
        ? '50 or more unread notifications'
        : '$_unread unread notification${_unread == 1 ? '' : 's'}',
    onPressed: _current ? _open : null,
    icon: Badge(
      isLabelVisible: _unread > 0,
      backgroundColor: const Color(0xFFB42318),
      textColor: Colors.white,
      label: Text(_unread == 50 ? '50+' : '$_unread'),
      child: Icon(
        _unread > 0
            ? Icons.notifications_active_rounded
            : Icons.notifications_none_rounded,
        color: GameColors.mint,
      ),
    ),
  );
}

class PlayerNotificationsScreen extends StatefulWidget {
  const PlayerNotificationsScreen({
    required this.client,
    required this.playerId,
    super.key,
  });

  final SupabaseClient client;
  final String playerId;

  @override
  State<PlayerNotificationsScreen> createState() =>
      _PlayerNotificationsScreenState();
}

class _PlayerNotificationsScreenState extends State<PlayerNotificationsScreen> {
  List<Map<String, dynamic>>? _notices;
  String? _error;
  bool _loading = false, _opening = false;
  bool get _current =>
      widget.client.auth.currentSession?.user.id == widget.playerId;
  late final StreamSubscription<AuthState> _auth;
  late final Timer _poll;

  @override
  void initState() {
    super.initState();
    _auth = widget.client.auth.onAuthStateChange.listen((_) {
      if (mounted && !_current) setState(() => _notices = null);
    });
    _poll = Timer.periodic(const Duration(seconds: 30), (_) {
      if (ModalRoute.of(context)?.isCurrent == true &&
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
        unawaited(_refresh());
      }
    });
    unawaited(_refresh());
  }

  @override
  void dispose() {
    _poll.cancel();
    unawaited(_auth.cancel());
    super.dispose();
  }

  Future<void> _refresh({bool clear = false}) async {
    if (_loading || _opening || !_current) return;
    setState(() => _loading = true);
    try {
      final rows = await _playerInbox(widget.client, clear: clear);
      if (mounted && _current) {
        setState(() {
          _notices = rows;
          _error = null;
        });
      }
    } on Exception {
      if (mounted && _current) {
        if (clear) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not clear notifications. Try again.'),
            ),
          );
        } else {
          setState(() => _error = 'Could not load notifications.');
        }
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _open(Map<String, dynamic> notice) async {
    if (_opening || _loading || !_current) return;
    setState(() => _opening = true);
    try {
      if (notice['is_read'] != true) {
        try {
          await widget.client
              .rpc(
                'ecosort_notification_read',
                params: {'inbox': 'player', 'notice_id': notice['id']},
              )
              .timeout(const Duration(seconds: 8));
          if (mounted && _current) {
            setState(() {
              for (final row in _notices ?? const <Map<String, dynamic>>[]) {
                if (row['id'] == notice['id']) row['is_read'] = true;
              }
            });
          }
        } on Exception {
          if (mounted && _current) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Could not mark the notification as read.'),
              ),
            );
          }
        }
      }
      if (!mounted || !_current) return;
      if (notice['report_id'] case final String id) {
        await Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => SupportConversationScreen(
              gateway: SupportReportGateway(widget.client),
              playerId: widget.playerId,
              reportId: id,
            ),
          ),
        );
      } else {
        await showDialog<void>(
          context: context,
          builder: (dialog) => AlertDialog(
            title: Text(notice['title'] as String),
            content: SelectableText(notice['body'] as String),
            scrollable: true,
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog),
                child: const Text('Close'),
              ),
            ],
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Notifications'),
      actions: [
        TextButton(
          onPressed:
              _current &&
                  !_opening &&
                  !_loading &&
                  (_notices?.isNotEmpty ?? false)
              ? () => _refresh(clear: true)
              : null,
          child: const Text('Clear all'),
        ),
        IconButton(
          tooltip: 'Refresh notifications',
          onPressed: _loading ? null : _refresh,
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: SafeArea(
      child: !_current
          ? const Center(child: Text('Sign in to view your notifications.'))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_loading) const LinearProgressIndicator(),
                if (_error case final error?)
                  TextButton(
                    onPressed: _loading ? null : _refresh,
                    child: Text('$error Retry'),
                  ),
                if (_notices?.isEmpty == true)
                  const ListTile(title: Text('No recent notifications.')),
                for (final row in _notices ?? const <Map<String, dynamic>>[])
                  Card(
                    child: ListTile(
                      leading: Icon(
                        row['is_read'] == true
                            ? Icons.notifications_none
                            : Icons.notifications_active_outlined,
                        color: GameColors.mint,
                      ),
                      title: Text(row['title'] as String),
                      subtitle: Text(
                        row['body'] as String,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _opening || _loading ? null : () => _open(row),
                    ),
                  ),
              ],
            ),
    ),
  );
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase/supabase.dart';

import '../../theme/game_theme.dart';
import '../data/support_report_gateway.dart';

class SupportConversationsScreen extends StatelessWidget {
  const SupportConversationsScreen({
    required this.gateway,
    required this.playerId,
    super.key,
  });

  final SupportReportGateway? gateway;
  final String? playerId;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Support Conversations')),
    body: SafeArea(
      child: _SignedInSupport(
        gateway: gateway,
        playerId: playerId,
        child: (gateway, player) =>
            _ConversationList(gateway: gateway, player: player),
      ),
    ),
  );
}

class _SignedInSupport extends StatelessWidget {
  const _SignedInSupport({
    required this.gateway,
    required this.playerId,
    required this.child,
  });

  final SupportReportGateway? gateway;
  final String? playerId;
  final Widget Function(SupportReportGateway, String) child;

  @override
  Widget build(BuildContext context) {
    final support = gateway;
    final player = playerId;
    if (support == null) {
      return const Center(child: Text('Online support is unavailable.'));
    }
    if (player == null) {
      return const Center(
        child: Text('Sign in to view your support conversations.'),
      );
    }
    return StreamBuilder<String?>(
      stream: support.playerChanges,
      initialData: support.currentPlayer,
      builder: (_, snapshot) => snapshot.data == player
          ? child(support, player)
          : const Center(
              child: Text('Sign in to view your support conversations.'),
            ),
    );
  }
}

class _ConversationList extends StatefulWidget {
  const _ConversationList({required this.gateway, required this.player});

  final SupportReportGateway gateway;
  final String player;

  @override
  State<_ConversationList> createState() => _ConversationListState();
}

class _ConversationListState extends State<_ConversationList> {
  int _offset = 0;
  late Future<Map<String, dynamic>> _page = widget.gateway.conversations(
    widget.player,
    0,
  );

  void _load([int? offset]) {
    setState(() {
      if (offset != null) _offset = offset;
      _page = widget.gateway.conversations(widget.player, _offset);
    });
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
    future: _page,
    builder: (_, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator());
      }
      if (!snapshot.hasData) {
        return Center(
          child: TextButton(
            onPressed: _load,
            child: const Text('Could not load conversations. Retry'),
          ),
        );
      }
      final data = snapshot.data!;
      final rows = (data['rows'] as List).cast<Map<String, dynamic>>();
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton.icon(
              onPressed: () => _load(0),
              icon: const Icon(Icons.refresh),
              label: const Text('Refresh'),
            ),
          ),
          if (rows.isEmpty)
            const Text('Your feedback and bug reports will appear here.'),
          for (final report in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  leading: Icon(
                    report['kind'] == 'bug'
                        ? Icons.bug_report_outlined
                        : Icons.forum_outlined,
                  ),
                  title: Text(report['title'] as String),
                  subtitle: Text(_statusLabel(report['status'])),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    await Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) => SupportConversationScreen(
                          gateway: widget.gateway,
                          playerId: widget.player,
                          reportId: report['id'] as String,
                        ),
                      ),
                    );
                    if (mounted) _load();
                  },
                ),
              ),
            ),
          if (_offset > 0 || data['hasMore'] == true)
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: _offset == 0 ? null : () => _load(_offset - 25),
                  child: const Text('Previous'),
                ),
                TextButton(
                  onPressed: data['hasMore'] == true
                      ? () => _load(_offset + 25)
                      : null,
                  child: const Text('Next'),
                ),
              ],
            ),
        ],
      );
    },
  );
}

String _statusLabel(Object? status) => switch (status) {
  'new' => 'New',
  'reviewing' => 'In review',
  'resolved' => 'Resolved',
  'closed' => 'Closed',
  _ => 'Status unavailable',
};

class SupportConversationScreen extends StatelessWidget {
  const SupportConversationScreen({
    required this.gateway,
    required this.playerId,
    required this.reportId,
    super.key,
  });

  final SupportReportGateway gateway;
  final String playerId, reportId;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Conversation')),
    body: SafeArea(
      child: _SignedInSupport(
        gateway: gateway,
        playerId: playerId,
        child: (gateway, player) =>
            _Conversation(gateway: gateway, player: player, reportId: reportId),
      ),
    ),
  );
}

class _Conversation extends StatefulWidget {
  const _Conversation({
    required this.gateway,
    required this.player,
    required this.reportId,
  });

  final SupportReportGateway gateway;
  final String player, reportId;

  @override
  State<_Conversation> createState() => _ConversationState();
}

class _ConversationState extends State<_Conversation> {
  final _text = TextEditingController();
  final _scroll = ScrollController();
  final _messages = <int, Map<String, dynamic>>{};
  Map<String, dynamic>? _report;
  int? _older;
  String? _loadError, _sendError, _requestKey;
  bool _loading = false, _sending = false;
  late final Timer _poll;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
    _poll = Timer.periodic(const Duration(seconds: 10), (_) {
      if (!_sending &&
          ModalRoute.of(context)?.isCurrent == true &&
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
        unawaited(_load());
      }
    });
  }

  @override
  void dispose() {
    _poll.cancel();
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load({int? before, bool scrollToBottom = false}) async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      final result = await widget.gateway.conversation(
        widget.player,
        widget.reportId,
        before: before,
      );
      if (!mounted) return;
      final firstPage = _report == null;
      final rows = (result['messages'] as List).cast<Map<String, dynamic>>();
      setState(() {
        _report = result['report'] as Map<String, dynamic>;
        if (before == null &&
            _messages.isNotEmpty &&
            !rows.any((row) => _messages.containsKey(row['id']))) {
          _messages.clear();
          _older = result['olderThan'] as int?;
        }
        if (firstPage || before != null) _older = result['olderThan'] as int?;
        for (final row in rows) {
          _messages[row['id'] as int] = row;
        }
        _loadError = null;
      });
      if (firstPage || scrollToBottom) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _scroll.hasClients) _scroll.jumpTo(0);
        });
      }
    } on Exception {
      if (mounted) {
        setState(() => _loadError = 'Could not refresh this conversation.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _send() async {
    final message = _text.text.trim();
    if (_sending || _loading || message.isEmpty) return;
    final key = _requestKey ??= newSupportRequestId();
    setState(() {
      _sending = true;
      _sendError = null;
    });
    try {
      await widget.gateway.reply(widget.player, widget.reportId, key, message);
      if (!mounted) return;
      _text.clear();
      _requestKey = null;
      await _load(scrollToBottom: true);
    } on PostgrestException catch (error) {
      if (!mounted) return;
      setState(() {
        _sendError = switch (error.code) {
          '55000' => 'This conversation is closed.',
          '54000' => 'Reply limit reached. Try again in a minute.',
          '22023' => 'Enter 1–2000 characters.',
          _ => 'Could not confirm delivery. Retry the same message.',
        };
        if (const {'55000', '54000', '22023'}.contains(error.code)) {
          _requestKey = null;
        }
      });
      if (error.code == '55000') await _load();
    } on Exception {
      if (mounted) {
        setState(
          () => _sendError =
              'Could not confirm delivery. Retry the same message.',
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final report = _report;
    final entries = _messages.values.toList()
      ..sort((a, b) => (b['id'] as int).compareTo(a['id'] as int));
    return Column(
      children: [
        if (report != null)
          ListTile(
            title: Text(report['title'] as String),
            subtitle: Text(_statusLabel(report['status'])),
            trailing: IconButton(
              tooltip: 'Refresh conversation',
              onPressed: _loading ? null : _load,
              icon: const Icon(Icons.refresh),
            ),
          ),
        if (_loading) const LinearProgressIndicator(),
        if (_loadError case final message?)
          TextButton(
            onPressed: _loading ? null : _load,
            child: Text('$message Retry'),
          ),
        if (report != null) ...[
          Expanded(
            child: ListView(
              controller: _scroll,
              reverse: true,
              padding: const EdgeInsets.all(16),
              children: [
                for (final message in entries)
                  _MessageBubble(
                    fromPlayer: message['sender'] == 'player',
                    message: message['body'] as String,
                  ),
                if (_older case final older?)
                  Center(
                    child: TextButton(
                      onPressed: _loading ? null : () => _load(before: older),
                      child: const Text('Load older messages'),
                    ),
                  )
                else
                  _MessageBubble(
                    fromPlayer: true,
                    message: report['details'] as String,
                  ),
              ],
            ),
          ),
          if (_sendError case final error?)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Text(
                error,
                style: const TextStyle(color: GameColors.orange),
              ),
            ),
          if (report['status'] == 'closed')
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('This conversation is closed.'),
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 12, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _text,
                      readOnly: _sending || _requestKey != null,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 2000,
                      decoration: const InputDecoration(
                        labelText: 'Reply to EcoSort Support',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: _requestKey == null ? 'Send reply' : 'Retry reply',
                    onPressed: _sending || _loading ? null : _send,
                    icon: const Icon(Icons.send_outlined),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.fromPlayer, required this.message});
  final bool fromPlayer;
  final String message;

  @override
  Widget build(BuildContext context) => Align(
    alignment: fromPlayer
        ? AlignmentDirectional.centerEnd
        : AlignmentDirectional.centerStart,
    child: Container(
      constraints: const BoxConstraints(maxWidth: 380),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: fromPlayer ? OutpostColors.selected : GameColors.raised,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          Text(
            fromPlayer ? 'You' : 'EcoSort Support',
            style: GameType.text(12, color: GameColors.mint, weight: 700),
          ),
          SelectableText(message),
        ],
      ),
    ),
  );
}

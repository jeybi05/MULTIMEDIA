part of '../../main.dart';

class _SupportConversationDialog extends StatefulWidget {
  const _SupportConversationDialog({
    required this.client,
    required this.reportId,
  });

  final SupabaseClient client;
  final String reportId;

  @override
  State<_SupportConversationDialog> createState() =>
      _SupportConversationDialogState();
}

class _SupportConversationDialogState
    extends State<_SupportConversationDialog> {
  final _reply = TextEditingController();
  final _scroll = ScrollController();
  final _messages = <int, _GameJson>{};
  _GameJson? _report;
  int? _older;
  String? _readError, _sendError, _requestKey;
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
    _reply.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load({int? before}) async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      final data = await _supportRead(widget.client, 'ecosort_support_thread', {
        'report_id': widget.reportId,
        'before_message': before,
      });
      if (!mounted) return;
      final rows = _gameList(data['messages']).map(_gameObject).toList();
      setState(() {
        if (before == null &&
            _messages.isNotEmpty &&
            !rows.any((row) => _messages.containsKey(row['id']))) {
          _messages.clear();
          _older = data['olderThan'] as int?;
        }
        if (_report == null || before != null) {
          _older = data['olderThan'] as int?;
        }
        _report = _gameObject(data['report']);
        for (final row in rows) {
          _messages[row['id'] as int] = row;
        }
        _readError = null;
      });
    } on Exception {
      if (mounted) {
        setState(() => _readError = 'Could not refresh the conversation.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _send() async {
    final message = _reply.text.trim();
    if (_sending || _loading || message.isEmpty) return;
    final key = _requestKey ??= _supportRequestId();
    setState(() {
      _sending = true;
      _sendError = null;
    });
    try {
      await widget.client
          .rpc(
            'ecosort_support_reply',
            params: {
              'report_id': widget.reportId,
              'request_key': key,
              'message': message,
            },
          )
          .timeout(const Duration(seconds: 15));
      if (!mounted) return;
      _reply.clear();
      _requestKey = null;
      await _load();
      if (mounted && _scroll.hasClients) _scroll.jumpTo(0);
    } on PostgrestException catch (error) {
      if (!mounted) return;
      setState(() {
        _sendError = switch (error.code) {
          '55000' => 'This conversation is closed. Reopen the report to reply.',
          '54000' => 'Reply limit reached. Try again in a minute.',
          '22023' => 'Enter 1–2000 characters.',
          _ => 'Delivery could not be confirmed. Retry the same reply.',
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
              'Delivery could not be confirmed. Retry the same reply.',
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
    return PopScope(
      canPop: !_sending,
      child: AlertDialog(
        title: const Text('Player conversation'),
        content: SizedBox(
          width: 560,
          height: 510,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              if (report != null)
                Text(
                  report['title'] as String,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              if (_loading) const LinearProgressIndicator(),
              if (_readError case final error?)
                _ReportUnavailable(
                  error,
                  action: TextButton(
                    onPressed: _load,
                    child: const Text('Retry'),
                  ),
                ),
              if (report != null) ...[
                Expanded(
                  child: ListView(
                    controller: _scroll,
                    reverse: true,
                    children: [
                      for (final row in entries)
                        _SupportChatBubble(
                          support: row['sender'] == 'support',
                          message: row['body'] as String,
                          date: _supportTime(row['created_at']),
                        ),
                      if (_older case final older?)
                        TextButton(
                          onPressed: _loading
                              ? null
                              : () => _load(before: older),
                          child: const Text('Load older messages'),
                        )
                      else
                        _SupportChatBubble(
                          support: false,
                          message: report['details'] as String,
                          date: _supportTime(report['submitted_at']),
                        ),
                    ],
                  ),
                ),
                if (_sendError case final message?) Text(message),
                if (report['status'] == 'closed')
                  const Text(
                    'This conversation is closed. Reopen the report to reply.',
                  )
                else
                  TextField(
                    controller: _reply,
                    readOnly: _sending || _requestKey != null,
                    maxLength: 2000,
                    maxLines: 3,
                    minLines: 1,
                    decoration: const InputDecoration(
                      labelText: 'Reply visible to the player',
                      border: OutlineInputBorder(),
                    ),
                  ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _sending ? null : () => Navigator.pop(context),
            child: const Text('Done'),
          ),
          TextButton(
            onPressed: _loading || _sending ? null : _load,
            child: const Text('Refresh'),
          ),
          if (report != null && report['status'] != 'closed')
            FilledButton.icon(
              onPressed: _sending || _loading ? null : _send,
              icon: const Icon(Icons.send_outlined),
              label: Text(_requestKey == null ? 'Send reply' : 'Retry reply'),
            ),
        ],
      ),
    );
  }
}

class _SupportChatBubble extends StatelessWidget {
  const _SupportChatBubble({
    required this.support,
    required this.message,
    required this.date,
  });
  final bool support;
  final String message, date;

  @override
  Widget build(BuildContext context) => Align(
    alignment: support
        ? AlignmentDirectional.centerEnd
        : AlignmentDirectional.centerStart,
    child: Container(
      constraints: const BoxConstraints(maxWidth: 400),
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: support ? const Color(0xFFE3F3E9) : _background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          Text(
            support ? 'EcoSort Support' : 'Player',
            style: const TextStyle(fontWeight: FontWeight.w700, color: _accent),
          ),
          SelectableText(message),
          Text(
            '$date UTC',
            style: const TextStyle(color: _muted, fontSize: 12),
          ),
        ],
      ),
    ),
  );
}

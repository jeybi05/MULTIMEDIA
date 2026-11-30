import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase/supabase.dart';

class MobileAnnouncements extends StatefulWidget {
  const MobileAnnouncements({
    super.key,
    required this.client,
    required this.active,
  });

  final SupabaseClient client;
  final bool active;

  @override
  State<MobileAnnouncements> createState() => _MobileAnnouncementsState();
}

class _MobileAnnouncementsState extends State<MobileAnnouncements>
    with WidgetsBindingObserver {
  static const _maxCacheAge = Duration(minutes: 10);
  final _age = Stopwatch();
  DateTime? _serverTime;
  final _feed = ValueNotifier<List<Map<String, dynamic>>>(const []);
  List<Map<String, dynamic>> get _notices => _feed.value;
  set _notices(List<Map<String, dynamic>> value) => _feed.value = value;
  Timer? _poll;
  Timer? _expire;
  StreamSubscription<AuthState>? _auth;
  String? _account;
  int _request = 0;
  bool _fetching = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _bind();
  }

  @override
  void didUpdateWidget(covariant MobileAnnouncements oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.client != oldWidget.client) {
      _invalidate();
      _bind();
    } else if (widget.active && !oldWidget.active) {
      unawaited(_refresh());
    }
  }

  void _bind() {
    _auth?.cancel();
    _poll?.cancel();
    _account = widget.client.auth.currentSession?.user.id;
    _auth = widget.client.auth.onAuthStateChange.listen((auth) {
      final account = auth.session?.user.id;
      if (!mounted || _account == account) return;
      _account = account;
      setState(_invalidate);
      unawaited(_refresh());
    });
    _poll = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted && ModalRoute.of(context)?.isCurrent != false) {
        unawaited(_refresh());
      }
    });
    unawaited(_refresh());
  }

  void _invalidate() {
    _request++;
    _fetching = false;
    _notices = const [];
    _serverTime = null;
    _expire?.cancel();
  }

  @override
  void dispose() {
    _auth?.cancel();
    _poll?.cancel();
    _expire?.cancel();
    _feed.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      setState(_scheduleExpiry);
      if (ModalRoute.of(context)?.isCurrent != false) unawaited(_refresh());
    }
  }

  Future<void> _refresh() async {
    if (!widget.active || _fetching) return;
    final request = ++_request;
    _fetching = true;
    try {
      final data = await widget.client
          .rpc('ecosort_content_read', params: {'channel': 'mobile'})
          .timeout(const Duration(seconds: 10));
      if (!mounted || request != _request) return;
      if (data is! Map<String, dynamic> || data['announcements'] is! List) {
        return;
      }
      final time = DateTime.tryParse('${data['serverTime']}');
      if (time == null) return;
      setState(() {
        _serverTime = time;
        _age
          ..reset()
          ..start();
        _notices = (data['announcements'] as List)
            .whereType<Map<String, dynamic>>()
            .where(
              (notice) =>
                  notice['title'] is String && notice['message'] is String,
            )
            .toList();
        _scheduleExpiry();
      });
    } on Exception {
      // Keep the last valid snapshot until the next expiry.
    } finally {
      if (request == _request) _fetching = false;
    }
  }

  DateTime? _end(Map<String, dynamic> notice) =>
      DateTime.tryParse('${notice['expiresAt']}');

  void _scheduleExpiry() {
    _expire?.cancel();
    final server = _serverTime;
    if (server == null || _notices.isEmpty) return;
    if (_age.elapsed >= _maxCacheAge) {
      _notices = const [];
      return;
    }
    final now = server.add(_age.elapsed);
    _notices = _notices
        .where((notice) => _end(notice)?.isAfter(now) ?? true)
        .toList();
    if (_notices.isEmpty) return;
    var remaining = _maxCacheAge - _age.elapsed;
    for (final notice in _notices) {
      if (_end(notice) case final end?) {
        final untilEnd = end.difference(now);
        if (untilEnd < remaining) remaining = untilEnd;
      }
    }
    _expire = Timer(remaining, () {
      if (mounted) setState(_scheduleExpiry);
    });
  }

  Future<void> _openNotices() async {
    await showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Outpost Notices'),
        content: SizedBox(
          width: 390,
          child: ValueListenableBuilder(
            valueListenable: _feed,
            builder: (context, notices, _) => SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  if (notices.isEmpty) const Text('No active notices.'),
                  for (final notice in notices)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 6,
                      children: [
                        Text(
                          notice['title'] as String,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(notice['message'] as String),
                        if (notice['media'] case final String path)
                          _NoticeImage(
                            key: ValueKey(path),
                            client: widget.client,
                            path: path,
                          ),
                      ],
                    ),
                ],
              ),
            ),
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

  @override
  Widget build(BuildContext context) {
    if (_notices.isEmpty) return const SizedBox.shrink();
    final first = _notices.first;
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
      child: Card(
        color: colors.surfaceContainerHigh,
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          dense: true,
          leading: Icon(Icons.campaign_outlined, color: colors.primary),
          title: Text(
            first['title'] as String,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            first['message'] as String,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: _openNotices,
        ),
      ),
    );
  }
}

class _NoticeImage extends StatefulWidget {
  const _NoticeImage({super.key, required this.client, required this.path});
  final SupabaseClient client;
  final String path;

  @override
  State<_NoticeImage> createState() => _NoticeImageState();
}

class _NoticeImageState extends State<_NoticeImage> {
  late final _image = widget.client.storage
      .from('ecosort-content-images')
      .download(widget.path)
      .timeout(const Duration(seconds: 12));

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _image,
    builder: (context, snapshot) {
      final bytes = snapshot.data;
      return bytes == null
          ? const SizedBox.shrink()
          : Image.memory(
              bytes,
              height: 140,
              fit: BoxFit.contain,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            );
    },
  );
}

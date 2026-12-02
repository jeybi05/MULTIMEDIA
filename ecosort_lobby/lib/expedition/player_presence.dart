import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:supabase/supabase.dart';

Future<void> sendPlayerPresence(
  SupabaseClient client, {
  required bool foreground,
}) async {
  try {
    await client
        .rpc('ecosort_player_presence', params: {'foreground': foreground})
        .timeout(Duration(seconds: foreground ? 8 : 2));
  } on Exception {
    // An unreachable device's presence expires.
  }
}

class PlayerPresence extends StatefulWidget {
  const PlayerPresence({super.key, required this.client, required this.child});

  final SupabaseClient client;
  final Widget child;

  @override
  State<PlayerPresence> createState() => _PlayerPresenceState();
}

class _PlayerPresenceState extends State<PlayerPresence>
    with WidgetsBindingObserver {
  late final StreamSubscription<AuthState> _authChanges;
  Timer? _heartbeat;
  bool _foreground = false;
  bool _sending = false;
  bool _pending = false;
  String? _account;

  @override
  void initState() {
    super.initState();
    final binding = WidgetsBinding.instance;
    binding.addObserver(this);
    _foreground = binding.lifecycleState == AppLifecycleState.resumed;
    _authChanges = widget.client.auth.onAuthStateChange.listen(
      (_) => _updateAccount(),
      onError: (Object _) {},
    );
    _updateAccount();
  }

  void _updateAccount() {
    final account = widget.client.auth.currentUser?.id;
    if (account == _account) return;
    _account = account;
    _syncHeartbeat();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final foreground = state == AppLifecycleState.resumed;
    if (foreground == _foreground) return;
    _foreground = foreground;
    _syncHeartbeat();
  }

  void _syncHeartbeat() {
    _heartbeat?.cancel();
    if (_account == null) return;
    unawaited(_send());
    if (_foreground) {
      _heartbeat = Timer.periodic(
        const Duration(seconds: 25),
        (_) => unawaited(_send()),
      );
    }
  }

  Future<void> _send() async {
    if (_sending) {
      _pending = true;
      return;
    }
    final account = _account;
    if (!mounted ||
        account == null ||
        widget.client.auth.currentUser?.id != account) {
      return;
    }
    _sending = true;
    try {
      await sendPlayerPresence(widget.client, foreground: _foreground);
    } finally {
      _sending = false;
      if (_pending) {
        _pending = false;
        unawaited(_send());
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _heartbeat?.cancel();
    unawaited(_authChanges.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

part of '../main.dart';

class _EcoSortRouteParser extends RouteInformationParser<Uri> {
  const _EcoSortRouteParser();

  @override
  Future<Uri> parseRouteInformation(RouteInformation routeInformation) =>
      SynchronousFuture(routeInformation.uri);

  @override
  RouteInformation restoreRouteInformation(Uri configuration) =>
      RouteInformation(uri: configuration);
}

class _EcoSortRouter extends RouterDelegate<Uri>
    with ChangeNotifier, PopNavigatorRouterDelegateMixin<Uri> {
  _EcoSortRouter(this.app)
    : _uri = Uri(path: app.startAtAdmin ? '/admin' : '/') {
    _authChanges = app.supabase?.auth.onAuthStateChange.listen(
      (change) {
        final knownUser = _adminUserId ?? _checkedUserId;
        if (knownUser != null &&
            (change.event == AuthChangeEvent.signedOut ||
                change.session?.user.id != knownUser)) {
          _clearAuthorization();
          notifyListeners();
        }
      },
      onError: (Object error, StackTrace stack) {
        // A failed token refresh must not be an unhandled stream error.
      },
    );
  }

  final MyApp app;
  Uri _uri;
  bool _authorized = false;
  bool _reducedMotion = false;
  String? _adminUserId;
  String? _checkedUserId;
  bool _restoring = false;
  bool _restoreFailed = false;
  int _restoreAttempt = 0;
  StreamSubscription<AuthState>? _authChanges;

  @override
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  bool get _adminRequested => _uri.pathSegments.firstOrNull == 'admin';
  bool get _preview => kDebugMode && app.supabase == null;
  bool get _hasAdminAccess =>
      _authorized &&
      (_preview ||
          (_adminUserId != null &&
              app.supabase?.auth.currentSession?.user.id == _adminUserId));

  @override
  Uri get currentConfiguration => _uri;

  @override
  Future<void> setInitialRoutePath(Uri configuration) => setNewRoutePath(
    app.startAtAdmin && configuration.path == '/' ? _uri : configuration,
  );

  @override
  Future<void> setNewRoutePath(Uri configuration) {
    final isAdmin = configuration.pathSegments.firstOrNull == 'admin';
    _uri = isAdmin ? _AdminLocation.fromUri(configuration).uri : Uri(path: '/');
    if (isAdmin) _resumeIfNeeded();
    // An in-page dialog or detail is subordinate to the browser destination.
    navigatorKey.currentState?.popUntil((route) => route.isFirst);
    return SynchronousFuture(null);
  }

  void _navigate(BuildContext context, Uri uri) {
    if (_uri == uri) return;
    Router.navigate(context, () {
      _uri = uri;
      if (_adminRequested) _resumeIfNeeded();
      notifyListeners();
    });
  }

  void _clearAuthorization() {
    _authorized = false;
    _adminUserId = null;
    _checkedUserId = null;
    _restoring = false;
    _restoreFailed = false;
    _restoreAttempt++;
  }

  void _resumeIfNeeded({bool retry = false}) {
    final client = app.supabase;
    final session = client?.auth.currentSession;
    if (client == null ||
        session == null ||
        _hasAdminAccess ||
        _restoring ||
        (!retry && _checkedUserId == session.user.id)) {
      return;
    }
    _checkedUserId = session.user.id;
    _restoring = true;
    _restoreFailed = false;
    unawaited(_restoreAdmin(client, session, ++_restoreAttempt));
  }

  Future<void> _restoreAdmin(
    SupabaseClient client,
    Session session,
    int attempt,
  ) async {
    final user = session.user.id;
    try {
      if (session.isExpired) {
        await client.auth.refreshSession().timeout(const Duration(seconds: 15));
      }
      if (attempt != _restoreAttempt || client.auth.currentUser?.id != user) {
        return;
      }
      final allowed = await _canAccessAdmin(client);
      if (attempt == _restoreAttempt &&
          client.auth.currentUser?.id == user &&
          allowed) {
        _adminUserId = user;
        _authorized = true;
      }
    } on PostgrestException catch (error) {
      if (attempt == _restoreAttempt) _restoreFailed = error.code != '42501';
    } on Exception {
      if (attempt == _restoreAttempt) {
        _restoreFailed = client.auth.currentUser?.id == user;
      }
    } finally {
      if (attempt == _restoreAttempt) {
        _restoring = false;
        notifyListeners();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final Widget screen;
    final String pageKey;
    if (!_adminRequested) {
      pageKey = 'public';
      screen = PublicHomePage(
        autoAnimate: app.autoAnimate,
        supabase: app.supabase,
        initiallyReducedMotion: _reducedMotion,
        onMotionChanged: (reduced) => _reducedMotion = reduced,
        onAdminLogin: () => _navigate(context, Uri(path: '/admin')),
      );
    } else if (_hasAdminAccess) {
      pageKey = 'admin';
      screen = _AdminRouteScope(
        location: _AdminLocation.fromUri(_uri),
        onNavigate: (location) => _navigate(context, location.uri),
        onSignedOut: () {
          _clearAuthorization();
          _uri = _AdminLocation.workspace(_AdminWorkspace.dashboard).uri;
          notifyListeners();
        },
        child: AdminDashboard(supabase: app.supabase),
      );
    } else if (_restoring || _restoreFailed) {
      pageKey = 'restore-admin';
      screen = Scaffold(
        body: Center(
          child: _restoring
              ? const CircularProgressIndicator(
                  semanticsLabel: 'Checking admin session',
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Could not check your admin session.'),
                    TextButton(
                      onPressed: () {
                        _resumeIfNeeded(retry: true);
                        notifyListeners();
                      },
                      child: const Text('Retry'),
                    ),
                    TextButton(
                      onPressed: () {
                        _restoreFailed = false;
                        notifyListeners();
                      },
                      child: const Text('Return to sign in'),
                    ),
                  ],
                ),
        ),
      );
    } else if (app.supabase != null || _preview) {
      pageKey = 'login';
      screen = _LoginPage(
        supabase: app.supabase,
        reducedMotion: _reducedMotion || !app.autoAnimate,
        onPublicSite: () => _navigate(context, Uri(path: '/')),
        onSignedIn: () {
          _clearAuthorization();
          _adminUserId = app.supabase?.auth.currentSession?.user.id;
          _authorized = _preview || _adminUserId != null;
          notifyListeners();
        },
      );
    } else {
      pageKey = 'unavailable';
      screen = Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Admin sign-in is unavailable.'),
              TextButton(
                onPressed: () => _navigate(context, Uri(path: '/')),
                child: const Text('Return to EcoSort'),
              ),
            ],
          ),
        ),
      );
    }

    final navigator = Navigator(
      key: navigatorKey,
      pages: [MaterialPage<void>(key: ValueKey(pageKey), child: screen)],
      onDidRemovePage: (_) {},
    );
    return _adminRequested
        ? Theme(data: _adminTheme, child: navigator)
        : navigator;
  }

  @override
  void dispose() {
    _restoreAttempt++;
    _authChanges?.cancel();
    super.dispose();
  }
}

class _AdminRouteScope extends InheritedWidget {
  const _AdminRouteScope({
    required this.location,
    required this.onNavigate,
    required this.onSignedOut,
    required super.child,
  });

  final _AdminLocation location;
  final ValueChanged<_AdminLocation> onNavigate;
  final VoidCallback onSignedOut;

  @override
  bool updateShouldNotify(_AdminRouteScope oldWidget) =>
      location.uri != oldWidget.location.uri;
}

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
    _authChanges = app.supabase?.auth.onAuthStateChange.listen((change) {
      if (_authorized &&
          (change.event == AuthChangeEvent.signedOut ||
              change.session?.user.id != _adminUserId)) {
        _authorized = false;
        _adminUserId = null;
        notifyListeners();
      }
    });
  }

  final MyApp app;
  Uri _uri;
  bool _authorized = false;
  bool _reducedMotion = false;
  String? _adminUserId;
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
    // An in-page dialog or detail is subordinate to the browser destination.
    navigatorKey.currentState?.popUntil((route) => route.isFirst);
    return SynchronousFuture(null);
  }

  void _navigate(BuildContext context, Uri uri) {
    if (_uri == uri) return;
    Router.navigate(context, () {
      _uri = uri;
      notifyListeners();
    });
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
          _authorized = false;
          _adminUserId = null;
          _uri = _AdminLocation.workspace(_AdminWorkspace.dashboard).uri;
          notifyListeners();
        },
        child: AdminDashboard(supabase: app.supabase),
      );
    } else if (app.supabase != null || _preview) {
      pageKey = 'login';
      screen = _LoginPage(
        supabase: app.supabase,
        reducedMotion: _reducedMotion || !app.autoAnimate,
        onPublicSite: () => _navigate(context, Uri(path: '/')),
        onSignedIn: () {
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

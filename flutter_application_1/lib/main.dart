import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data' show BytesBuilder;
import 'dart:ui' show FontFeature, ImageFilter, instantiateImageCodec, lerpDouble;

import 'package:flutter/foundation.dart'
    show SynchronousFuture, kDebugMode, kIsWeb;
import 'package:ecosort_cosmetics/ecosort_cosmetics.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart' show EagerGestureRecognizer;
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'features/economy/shop_artwork_rules.dart';
import 'shared/admin_export_workbook.dart';
import 'features/auth/admin_session_storage_stub.dart'
    if (dart.library.js_interop) 'features/auth/admin_session_storage_web.dart';
import 'features/public_site/hero_video_stub.dart'
    if (dart.library.js_interop) 'features/public_site/hero_video_web.dart';
import 'features/public_site/gameplay_video_stub.dart'
    if (dart.library.js_interop) 'features/public_site/gameplay_video_web.dart';
import 'features/economy/cosmetic_draft_saver.dart';
import 'features/economy/cosmetic_image_engine.dart';
import 'features/waste_items/waste_sprite.dart';
import 'features/waste_items/waste_segmentation_stub.dart'
    if (dart.library.js_interop) 'features/waste_items/waste_segmentation_web.dart';
import 'features/economy/catcher_bin_processing.dart';
import 'features/economy/cosmetic_drop_stub.dart'
    if (dart.library.js_interop) 'features/economy/cosmetic_drop_web.dart';
import 'features/waste_items/waste_image_picker_stub.dart'
    if (dart.library.js_interop) 'features/waste_items/waste_image_picker_web.dart';
import 'features/reports_analytics/report_print_stub.dart'
    if (dart.library.js_interop) 'features/reports_analytics/report_print_web.dart';

part 'shared/admin_navigation.dart';
part 'shared/admin_design.dart';
part 'shared/admin_report_export.dart';
part 'shared/admin_router.dart';
part 'shared/admin_workspaces.dart';
part 'features/auth/login_page.dart';
part 'features/auth/login_scene.dart';
part 'features/dashboard/dashboard_data.dart';
part 'features/dashboard/dashboard_ui.dart';
part 'features/dashboard/dashboard_chart.dart';
part 'features/players/player_data.dart';
part 'features/players/player_widgets.dart';
part 'features/players/player_profile.dart';
part 'features/players/player_records.dart';
part 'features/players/player_presentation.dart';
part 'features/game_modes/game_mode_data.dart';
part 'features/game_modes/game_mode_editor.dart';
part 'features/game_modes/game_mode_widgets.dart';
part 'features/game_modes/game_presentation.dart';
part 'features/level_management/level_management.dart';
part 'features/level_management/campaign_data.dart';
part 'features/level_management/campaign_editor.dart';
part 'features/waste_items/waste_items.dart';
part 'features/waste_items/archive_guidance.dart';
part 'features/waste_items/archive_content.dart';
part 'features/waste_items/archive_submodules.dart';
part 'features/economy/shop_economy.dart';
part 'features/economy/economy_rules.dart';
part 'features/economy/cosmetic_draft_workbench.dart';
part 'features/economy/challenge_admin.dart';
part 'features/waste_items/waste_library_data.dart';
part 'features/waste_items/waste_item_editor.dart';
part 'features/waste_items/waste_sprite_workbench.dart';
part 'features/waste_categories/waste_categories.dart';
part 'features/waste_items/education_artwork.dart';
part 'features/quiz_management/quiz_management.dart';
part 'features/quiz_management/quiz_bank_data.dart';
part 'features/quiz_management/bundled_quiz_bank.dart';
part 'features/quiz_management/quiz_question_editor.dart';
part 'features/leaderboard/leaderboard.dart';
part 'features/leaderboard/official_rankings.dart';
part 'features/reports_analytics/reports_analytics.dart';
part 'features/reports_analytics/report_presentation.dart';
part 'features/reports_analytics/live_reports.dart';
part 'features/reports_analytics/learning_analytics.dart';
part 'features/support/support_center.dart';
part 'features/support/support_conversation.dart';
part 'features/security_logs/admin_notifications.dart';
part 'features/content_management/content_workspace.dart';
part 'features/game_configuration/game_configuration.dart';
part 'features/security_logs/security_logs.dart';
part 'features/security_logs/live_operations.dart';
part 'features/shared/feature_table_widgets.dart';
part 'features/public_site/turtle_mascot.dart';
part 'features/public_site/about_page.dart';
part 'features/public_site/public_home_page.dart';
part 'features/public_site/public_design.dart';
part 'features/public_site/public_discover.dart';
part 'features/public_site/public_learn_records.dart';

Future<void> main() async {
  var url = const String.fromEnvironment('ECOSORT_SUPABASE_URL');
  var publishableKey = const String.fromEnvironment(
    'ECOSORT_SUPABASE_PUBLISHABLE_KEY',
  );
  if (url.isEmpty &&
      publishableKey.isEmpty &&
      kDebugMode &&
      kIsWeb &&
      const {'localhost', '127.0.0.1', '::1'}.contains(Uri.base.host)) {
    final file = Uri.base.resolve('supabase.local.json');
    try {
      final response = await http.get(file).timeout(const Duration(seconds: 3));
      if (response.statusCode == 200 &&
          response.headers['content-type']?.contains('application/json') ==
              true) {
        final config = _gameObject(jsonDecode(utf8.decode(response.bodyBytes)));
        url = config['ECOSORT_SUPABASE_URL'] as String? ?? '';
        publishableKey =
            config['ECOSORT_SUPABASE_PUBLISHABLE_KEY'] as String? ?? '';
      }
    } on Exception catch (error) {
      debugPrint(
        'Could not load local Supabase settings: ${error.runtimeType}',
      );
    }
  }
  if (url.isEmpty && publishableKey.isEmpty) {
    runApp(const MyApp());
    return;
  }
  if (url.isEmpty || !publishableKey.startsWith('sb_publishable_')) {
    throw StateError(
      'Set the Supabase project URL and publishable key together.',
    );
  }
  WidgetsFlutterBinding.ensureInitialized();
  final supabase = await Supabase.initialize(
    url: url,
    publishableKey: publishableKey,
    authOptions: FlutterAuthClientOptions(
      localStorage: adminSessionStorage(url),
    ),
  );
  runApp(MyApp(supabase: supabase.client));
}

class MyApp extends StatefulWidget {
  const MyApp({
    super.key,
    this.startAtAdmin = false,
    this.autoAnimate = true,
    this.supabase,
  });

  final bool startAtAdmin;
  final bool autoAnimate;
  final SupabaseClient? supabase;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late _EcoSortRouter _router = _EcoSortRouter(widget);

  @override
  void didUpdateWidget(covariant MyApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.supabase != widget.supabase ||
        oldWidget.startAtAdmin != widget.startAtAdmin ||
        oldWidget.autoAnimate != widget.autoAnimate) {
      _router.dispose();
      _router = _EcoSortRouter(widget);
    }
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'EcoSort',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: _background,
        colorScheme: const ColorScheme.light(
          primary: _accent,
          surface: _surface,
          onSurface: Color(0xFF1D2B23),
        ),
        fontFamily: 'Roboto',
        useMaterial3: true,
      ),
      builder: (context, child) {
        final mediaQuery = MediaQuery.of(context);
        return MediaQuery(
          data: mediaQuery.copyWith(
            textScaler: _MinimumTextScaler(mediaQuery.textScaler),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      routeInformationParser: const _EcoSortRouteParser(),
      routerDelegate: _router,
    );
  }
}

class _MinimumTextScaler extends TextScaler {
  const _MinimumTextScaler(this.parent);

  final TextScaler parent;

  @override
  double scale(double fontSize) {
    final scaledSize = parent.scale(fontSize);
    return scaledSize < 12 ? 12 : scaledSize;
  }

  @override
  double get textScaleFactor => parent.scale(1);

  @override
  bool operator ==(Object other) =>
      other is _MinimumTextScaler && other.parent == parent;

  @override
  int get hashCode => parent.hashCode;
}

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({
    super.key,
    this.dashboardApiUrl = const String.fromEnvironment(
      'ECOSORT_DASHBOARD_API_URL',
    ),
    this.dashboardClient,
    this.playersApiUrl = const String.fromEnvironment(
      'ECOSORT_PLAYERS_API_URL',
    ),
    this.playersClient,
    this.gamesApiUrl = const String.fromEnvironment('ECOSORT_GAMES_API_URL'),
    this.gamesClient,
    this.wasteApiUrl = const String.fromEnvironment('ECOSORT_WASTE_API_URL'),
    this.wasteClient,
    this.quizApiUrl = const String.fromEnvironment('ECOSORT_QUIZ_API_URL'),
    this.quizClient,
    this.supabase,
  });

  final String dashboardApiUrl;
  final http.Client? dashboardClient;
  final String playersApiUrl;
  final http.Client? playersClient;
  final String gamesApiUrl;
  final http.Client? gamesClient;
  final String wasteApiUrl;
  final http.Client? wasteClient;
  final String quizApiUrl;
  final http.Client? quizClient;
  final SupabaseClient? supabase;

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  _DashboardPeriod _dashboardPeriod = _DashboardPeriod.last7Days;
  DateTimeRange? _customDashboardRange;
  late DateTimeRange _dashboardDateRange;
  Future<_DashboardSnapshot?>? _dashboardRequest;
  final _dashboardOnlineCard = GlobalKey<_DashboardOnlineNowState>();
  _DashboardChart _selectedDashboardChart = _DashboardChart.registrations;
  _DashboardActivity _selectedDashboardActivity =
      _DashboardActivity.registrations;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
    _playersPoll = Timer.periodic(
      const Duration(seconds: 20),
      (_) => unawaited(_pollPlayers()),
    );
  }

  @override
  void didUpdateWidget(covariant AdminDashboard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.supabase != oldWidget.supabase) {
      _reportsAnalyticsData.evidence = null;
    }
    if (widget.dashboardApiUrl != oldWidget.dashboardApiUrl ||
        widget.dashboardClient != oldWidget.dashboardClient ||
        widget.supabase != oldWidget.supabase) {
      _loadDashboard();
    }
    if (widget.playersApiUrl != oldWidget.playersApiUrl ||
        widget.playersClient != oldWidget.playersClient ||
        widget.supabase != oldWidget.supabase) {
      _playersRequest = null;
      _playerPage = 0;
    }
    if (widget.gamesApiUrl != oldWidget.gamesApiUrl ||
        widget.gamesClient != oldWidget.gamesClient) {
      _gameRemote.clear();
      _gameOverviewRequest = null;
      _campaignRequest = null;
    }
    if (widget.wasteApiUrl != oldWidget.wasteApiUrl ||
        widget.wasteClient != oldWidget.wasteClient) {
      _reloadWaste();
    }
    if (widget.quizApiUrl != oldWidget.quizApiUrl ||
        widget.quizClient != oldWidget.quizClient ||
        widget.supabase != oldWidget.supabase) {
      _reloadQuizBank();
    }
  }

  _AdminLocation _localLocation = _AdminLocation.workspace(
    _AdminWorkspace.dashboard,
  );
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _sidebarCollapsed = false;
  String _playerQuery = '';
  final _playerSearch = TextEditingController();
  _PlayerStatus? _playerStatusFilter;
  _PlayerStatus? _playerStatusSelection;
  bool _playerOnlineOnly = false;
  bool _playerRecentRegistrations = false;
  _PlayerColumn _playerSort = _PlayerColumn.id;
  bool _playerSortAscending = true;
  int _playerPage = 0;
  int _playerRowsPerPage = 6;
  Future<_PlayerRoster?>? _playersRequest;
  late final Timer _playersPoll;
  bool _pollingPlayers = false;
  late final _demoPlayerHandles = {
    for (final player in _players) player.id: player.username,
  };
  final _demoPlayerActivity = <String, List<_PlayerRecord>>{};

  @override
  void dispose() {
    _playersPoll.cancel();
    _playerSearch.dispose();
    _wasteSearch.dispose();
    _quizSearch.dispose();
    super.dispose();
  }

  Future<_CampaignStore?>? _campaignRequest;
  final _campaignOperations = <String>{};
  final _campaignPublication = <(_ManagedGame, String), bool>{};

  void _update(VoidCallback update) => setState(update);

  final _WasteItemCatalog _wasteItemCatalog = _WasteItemCatalog();
  final _wasteSearch = TextEditingController();
  Future<_WasteLibrary?>? _wasteRequest;
  Future<_GameCatalog?>? _libraryGameRequest;
  bool _savingWaste = false;
  final _WasteCategoryCatalog _wasteCategoryCatalog = _WasteCategoryCatalog();
  Future<_GameJson?>? _categoryGuidance;
  Future<_QuizBank?>? _quizRequest;
  final _quizSearch = TextEditingController();
  String? _quizTopic;
  String? _quizFormat;
  String? _quizStatus;
  int _quizPage = 0;
  bool _savingQuiz = false;
  final _LeaderboardData _leaderboardData = _LeaderboardData();
  final _ReportsAnalyticsData _reportsAnalyticsData = _ReportsAnalyticsData();
  late final _gameCatalog = _GameCatalog.load();
  final _gameRemote = <_ManagedGame, Future<_GameJson?>>{};
  Future<List<_GameJson?>>? _gameOverviewRequest;
  final _gameGeneralEdits = <_ManagedGame, _GameJson>{};
  final _gameLevelEdits = <(_ManagedGame, String), _GameJson>{};
  final _selectedGameLevels = <_ManagedGame, String>{};
  final _savingGames = <_ManagedGame>{};

  final List<_Player> _players = [
    const _Player(
      id: 'ES-1041',
      name: 'Lucas Martin',
      username: '@lucasm',
      email: 'lucas@example.com',
      registered: 'Feb 11, 2026',
      gamesPlayed: 0,
      bestScore: 0,
      streakDays: 0,
      status: _PlayerStatus.deactivated,
    ),
    const _Player(
      id: 'ES-1042',
      name: 'Olivia Kim',
      username: '@oliviak',
      email: 'olivia@example.com',
      registered: 'Feb 08, 2026',
      gamesPlayed: 2,
      bestScore: 1350,
      streakDays: 7,
      status: _PlayerStatus.active,
    ),
    const _Player(
      id: 'ES-1043',
      name: 'Ethan Brooks',
      username: '@ethanb',
      email: 'ethan@example.com',
      registered: 'Feb 05, 2026',
      gamesPlayed: 2,
      bestScore: 1100,
      streakDays: 4,
      status: _PlayerStatus.active,
    ),
    const _Player(
      id: 'ES-1044',
      name: 'Maya Patel',
      username: '@mayap',
      email: 'maya@example.com',
      registered: 'Feb 02, 2026',
      gamesPlayed: 0,
      bestScore: 0,
      streakDays: 0,
      status: _PlayerStatus.deactivated,
    ),
    const _Player(
      id: 'ES-1045',
      name: 'Noah Williams',
      username: '@noahw',
      email: 'noah@example.com',
      registered: 'Jan 23, 2026',
      gamesPlayed: 3,
      bestScore: 1450,
      streakDays: 3,
      status: _PlayerStatus.active,
    ),
    const _Player(
      id: 'ES-1046',
      name: 'Sofia Reyes',
      username: '@sofiar',
      email: 'sofia@example.com',
      registered: 'Jan 18, 2026',
      gamesPlayed: 3,
      bestScore: 1670,
      streakDays: 11,
      status: _PlayerStatus.active,
    ),
    const _Player(
      id: 'ES-1047',
      name: 'Liam Chen',
      username: '@liamc',
      email: 'liam@example.com',
      registered: 'Jan 16, 2026',
      gamesPlayed: 3,
      bestScore: 1985,
      streakDays: 5,
      status: _PlayerStatus.active,
    ),
    const _Player(
      id: 'ES-1048',
      name: 'Amara Santos',
      username: '@amaras',
      email: 'amara@example.com',
      registered: 'Jan 14, 2026',
      gamesPlayed: 3,
      bestScore: 2130,
      streakDays: 8,
      status: _PlayerStatus.active,
    ),
  ];

  static const _recentSessions = [
    _GameSession(
      'Olivia Kim',
      '@oliviak',
      'Eco Quiz',
      '1,350',
      95,
      '40s',
      'Feb 19, 2026',
      Color(0xFF4382E8),
    ),
    _GameSession(
      'Liam Chen',
      '@liamc',
      'Waste Match',
      '1,985',
      87,
      '92s',
      'Feb 19, 2026',
      Color(0xFF4382E8),
    ),
    _GameSession(
      'Sofia Reyes',
      '@sofiar',
      'Waste Match',
      '1,670',
      85,
      '95s',
      'Feb 19, 2026',
      Color(0xFF4382E8),
    ),
    _GameSession(
      'Noah Williams',
      '@noahw',
      'Waste Match',
      '1,450',
      81,
      '104s',
      'Feb 19, 2026',
      Color(0xFF4382E8),
    ),
    _GameSession(
      'Ethan Brooks',
      '@ethanb',
      'Eco Quiz',
      '1,100',
      90,
      '44s',
      'Feb 19, 2026',
      Color(0xFF4382E8),
    ),
    _GameSession(
      'Olivia Kim',
      '@oliviak',
      'Waste Catcher',
      '890',
      86,
      '60s',
      'Feb 18, 2026',
      Color(0xFF4382E8),
    ),
  ];

  @override
  Widget build(BuildContext context) => Theme(
    data: _adminTheme,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < _adminCompactWidth;
        return Scaffold(
          key: _scaffoldKey,
          drawer: compact
              ? Drawer(
                  width: 276,
                  backgroundColor: _adminRail,
                  shape: const RoundedRectangleBorder(),
                  child: SafeArea(child: _sidebar(drawer: true)),
                )
              : null,
          appBar: compact
              ? AppBar(
                  backgroundColor: _surface,
                  foregroundColor: _ink,
                  surfaceTintColor: Colors.transparent,
                  title: _adminPageTitle(compact: true),
                  actions: [_notificationButton(), _adminAccount(compact: true)],
                )
              : null,
          body: Row(
            children: [
              if (!compact)
                SizedBox(
                  width: _sidebarCollapsed ? 72 : 248,
                  child: _sidebar(collapsed: _sidebarCollapsed),
                ),
              Expanded(
                child: Column(
                  children: [
                    if (!compact) _topBar(),
                    Expanded(
                      child: SingleChildScrollView(
                        key: ValueKey(_location.uri),
                        padding: _adminWorkspacePadding(constraints.maxWidth),
                        child: SizedBox(
                          key: const ValueKey('admin-workspace-content'),
                          width: double.infinity,
                          child: _adminContent(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    ),
  );

  Widget _sectionPage() {
    final destination = (_location.tab.module, _location.section);
    return switch (destination) {
      (_AdminModule.dashboard, null) => _overview(),
      (_AdminModule.players, _) => _playerManagementPage(),

      (_AdminModule.games, final mode) => _gameModeManagementPage(mode: mode),
      (_AdminModule.levels, final section) => _levelManagementModule(section),
      (_AdminModule.waste, null) => _wasteItemsModule(),
      (_AdminModule.waste, 'Categories') => _wasteCategoriesModule(),
      (_AdminModule.quiz, final section) => _quizManagementModule(section),
      (_AdminModule.archive, null || 'Specimen Library') => _wasteArchive(),
      (_AdminModule.archive, 'Classification Guide') => _ArchiveContentPanel(
        key: const ValueKey('archive-classifications'),
        client: widget.supabase,
        kind: _ArchiveKind.classification,
      ),
      (_AdminModule.archive, 'Learning Articles') => _ArchiveContentPanel(
        key: const ValueKey('archive-articles'),
        client: widget.supabase,
        kind: _ArchiveKind.article,
      ),
      (_AdminModule.archive, 'Quick Reference') => _ArchiveQuickReference(
        client: widget.supabase,
      ),
      (_AdminModule.archive, 'Discovery Analytics' || 'Mastery Analytics') =>
        _ArchiveAnalytics(
          client: widget.supabase,
          library: _wasteLibrary,
          mastery: _location.section == 'Mastery Analytics',
          key: ValueKey(_location.section),
        ),
      (_AdminModule.leaderboards, final section) when widget.supabase != null =>
        _OfficialAdminRankings(
          key: ValueKey(destination),
          client: widget.supabase!,
          section: section,
          podium: _leaderboardPodium,
        ),
      (
        _AdminModule.leaderboards,
        'Rankings' || 'Waste Catcher' || 'Maze Waste Sorting' || 'Eco Quiz',
      ) =>
        _leaderboardModule(),
      (final module, final section)
          when widget.supabase != null &&
              (module == _AdminModule.progression ||
                  module == _AdminModule.economy && section == 'Reward Rules') =>
        _EconomyRulesPanel(
          key: ValueKey(destination),
          client: widget.supabase!,
          section: section ?? 'XP Rules',
        ),
      (_AdminModule.shop || _AdminModule.economy || _AdminModule.collection, _)
          when widget.supabase != null =>
        _ShopEconomyPanel(
          key: ValueKey(destination),
          client: widget.supabase!,
          section: _location.section ?? 'Cosmetic Catalog',
          catalog: _location.tab.module == _AdminModule.shop,
        ),
      (_AdminModule.reports, 'Learning Reports') when widget.supabase != null =>
        _LearningWorkspace(
          key: ValueKey(destination),
          client: widget.supabase!,
          openSection: (value) =>
              _openAdminSection(_AdminModule.reports, value),
          openArchive: () =>
              _openAdminSection(_AdminModule.archive, 'Discovery Analytics'),
        ),
      (_AdminModule.reports, final section) when widget.supabase != null =>
        _LiveReports(
          key: ValueKey(destination),
          client: widget.supabase!,
          section: section,
          openSection: (value) =>
              _openAdminSection(_AdminModule.reports, value),
          openArchive: () =>
              _openAdminSection(_AdminModule.archive, 'Discovery Analytics'),
        ),
      (_AdminModule.dailyChallenges || _AdminModule.honors, _)
          when widget.supabase != null =>
        _ChallengeAdmin(
          key: ValueKey(destination),
          client: widget.supabase!,
          section:
              _location.section ??
              (_location.tab.module == _AdminModule.dailyChallenges
                  ? 'Templates'
                  : 'Achievements'),
        ),
      (_AdminModule.reports, _) => _reportsAnalyticsModule(),
      (_AdminModule.support, final section) => _SupportQueue(
        key: ValueKey(destination),
        client: widget.supabase,
        kind: section == 'Bug Reports'
            ? _SupportKind.bug
            : _SupportKind.feedback,
      ),
      (
        _AdminModule.configuration,
        null || 'Global Settings' || 'Maintenance' || 'App Versions',
      )
          when widget.supabase != null =>
        _LiveOperations(
          key: ValueKey(destination),
          client: widget.supabase!,
          versionsOnly: _location.section == 'App Versions',
          openDownloads: () =>
              _openAdminSection(_AdminModule.website, 'Downloads'),
        ),
      (
        _AdminModule.security,
        null || 'Admin Accounts' || 'Permissions' || 'Audit Logs',
      )
          when widget.supabase != null =>
        _LiveSecurity(
          key: ValueKey(destination),
          client: widget.supabase!,
          audit: _location.section == 'Audit Logs',
        ),
      (_AdminModule.configuration, null || 'Global Settings') =>
        _gameConfigurationModule(),
      (_AdminModule.security, null || 'Admin Accounts') ||
      (_AdminModule.security, 'My Profile') ||
      (
        _AdminModule.account,
        null || 'Profile' || 'Password',
      ) => _securityLogsModule(),
      (_AdminModule.security, 'Audit Logs') => _adminAuditWorkspace(),
      (
        _AdminModule.announcements ||
            _AdminModule.media ||
            _AdminModule.website,
        final section,
      )
          when widget.supabase != null =>
        _ContentWorkspace(
          key: ValueKey(destination),
          client: widget.supabase!,
          module: _location.tab.module,
          section: section,
        ),
      (_AdminModule.media, _) => _mediaWorkspace(),
      (_AdminModule.website, 'Home' || 'About') => _websitePreviewWorkspace(),
      _ => _plannedAdminWorkspace(),
    };
  }
}

class _PanelTitle extends StatelessWidget {
  const _PanelTitle({required this.title, required this.subtitle});
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 5),
        Text(subtitle, style: const TextStyle(fontSize: 13, color: _muted)),
      ],
    );
  }
}

class _GameSession {
  const _GameSession(
    this.player,
    this.handle,
    this.mode,
    this.score,
    this.accuracy,
    this.duration,
    this.submitted,
    this.avatarColor,
  );

  final String player;
  final String handle;
  final String mode;
  final String score;
  final int accuracy;
  final String duration;
  final String submitted;
  final Color avatarColor;
}

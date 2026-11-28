import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

part 'shared/admin_navigation.dart';
part 'shared/admin_workspaces.dart';
part 'features/auth/login_page.dart';
part 'features/dashboard/dashboard_ui.dart';
part 'features/players/player_widgets.dart';
part 'features/game_modes/game_mode_widgets.dart';
part 'features/level_management/level_management.dart';
part 'features/waste_items/waste_items.dart';
part 'features/waste_categories/waste_categories.dart';
part 'features/quiz_management/quiz_management.dart';
part 'features/leaderboard/leaderboard.dart';
part 'features/reports_analytics/reports_analytics.dart';
part 'features/game_configuration/game_configuration.dart';
part 'features/security_logs/security_logs.dart';
part 'features/shared/feature_table_widgets.dart';
part 'features/public_site/turtle_mascot.dart';
part 'features/public_site/about_page.dart';
part 'features/public_site/public_home_page.dart';

void main() {
  runApp(const MyApp());
}

const _background = Color(0xFFF6F8F6);
const _surface = Color(0xFFFFFFFF);
const _border = Color(0xFFE2E9E3);
const _muted = Color(0xFF7C8981);
const _accent = Color(0xFF18894F);

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.startAtAdmin = false, this.autoAnimate = true});

  final bool startAtAdmin;
  final bool autoAnimate;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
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
      home: startAtAdmin
          ? const _LoginPage()
          : PublicHomePage(autoAnimate: autoAnimate),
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
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  _AdminModule _selectedModule = _AdminModule.dashboard;
  _AdminModule? _expandedModule = _AdminModule.dashboard;
  String? _selectedSection;
  String _playerQuery = '';
  String _playerQueryInput = '';
  String _playerStatusFilter = 'All Statuses';
  String _playerStatusSelection = 'All Statuses';
  String _levelQuery = '';
  String _levelQueryInput = '';
  String _levelGameModeFilter = 'All Game Modes';
  String _levelGameModeSelection = 'All Game Modes';
  String _levelDifficultyFilter = 'All Difficulties';
  String _levelDifficultySelection = 'All Difficulties';
  String _levelStatusFilter = 'All Statuses';
  String _levelStatusSelection = 'All Statuses';

  void _update(VoidCallback update) => setState(update);

  final _WasteItemCatalog _wasteItemCatalog = _WasteItemCatalog();
  final _WasteCategoryCatalog _wasteCategoryCatalog = _WasteCategoryCatalog();
  final _QuizQuestionBank _quizQuestionBank = _QuizQuestionBank();
  final _LeaderboardData _leaderboardData = _LeaderboardData();
  final _ReportsAnalyticsData _reportsAnalyticsData = _ReportsAnalyticsData();

  final List<_GameMode> _gameModes = [
    const _GameMode(
      name: 'Waste Catcher',
      description: 'Waste items fall from the top of the screen. Move the appropriate bin to catch each item before it hits the ground.',
      icon: Icons.shopping_basket_rounded,
      color: Color(0xFF21894F),
      iconBackground: Color(0xFFE7F4E9),
      lives: 3,
      seconds: 60,
      correctPoints: 100,
      penaltyPoints: 25,
      plays: 6,
      averageScore: 868,
      accuracy: 87,
    ),
    const _GameMode(
      name: 'Eco Quiz',
      description: 'Answer questions about waste segregation, recycling rules, and environmental impact across multiple choice and scenario challenges.',
      icon: Icons.lightbulb_rounded,
      color: Color(0xFF4382E8),
      iconBackground: Color(0xFFEAF1FF),
      lives: 5,
      seconds: 45,
      correctPoints: 150,
      penaltyPoints: 10,
      plays: 6,
      averageScore: 1138,
      accuracy: 92,
    ),
    const _GameMode(
      name: 'Waste Match',
      description: 'Match waste items to their correct categories and approved disposal guidelines against the clock.',
      icon: Icons.category_rounded,
      color: Color(0xFFF39A20),
      iconBackground: Color(0xFFFFF2E3),
      lives: 3,
      seconds: 50,
      correctPoints: 120,
      penaltyPoints: 20,
      plays: 4,
      averageScore: 1809,
      accuracy: 86,
    ),
  ];

  final List<_Level> _levels = [
    const _Level(
      stage: 'Level 01',
      title: 'First Sort',
      description: 'Learn the four core waste categories with common everyday household items at a relaxed pace.',
      gameMode: 'Waste Catcher',
      difficulty: 'Easy',
      challengeCount: 8,
      unlockPoints: null,
      status: 'Archived',
    ),
    const _Level(
      stage: 'Level 02',
      title: 'Kitchen Helpers',
      description: 'Sort mixed organic kitchen waste and food packaging as items fall slightly faster.',
      gameMode: 'Waste Catcher',
      difficulty: 'Easy',
      challengeCount: 12,
      unlockPoints: 600,
      status: 'Published',
    ),
    const _Level(
      stage: 'Level 04',
      title: 'Material Matters',
      description: 'Answer fundamental questions exploring why different materials behave differently upon disposal.',
      gameMode: 'Eco Quiz',
      difficulty: 'Easy',
      challengeCount: 10,
      unlockPoints: null,
      status: 'Published',
    ),
    const _Level(
      stage: 'Level 05',
      title: 'Hazard Awareness',
      description: 'Scenario-based quiz on managing batteries, light bulbs, and hazardous household chemicals safely.',
      gameMode: 'Eco Quiz',
      difficulty: 'Medium',
      challengeCount: 12,
      unlockPoints: 800,
      status: 'Published',
    ),
    const _Level(
      stage: 'Level 06',
      title: 'Community Champion',
      description: 'Match recyclable packaging and disposal instructions under tighter time pressure.',
      gameMode: 'Waste Match',
      difficulty: 'Medium',
      challengeCount: 16,
      unlockPoints: 1000,
      status: 'Archived',
    ),
  ];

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
      isActive: false,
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
      isActive: true,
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
      isActive: true,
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
      isActive: false,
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
      isActive: true,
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
      isActive: true,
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
      isActive: true,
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
      isActive: true,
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
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 920;
        return Scaffold(
          drawer: compact
              ? Drawer(
                  width: 310,
                  backgroundColor: _adminRail,
                  child: SafeArea(child: _sidebar(compact: true)),
                )
              : null,
          appBar: compact
              ? AppBar(
                  backgroundColor: _adminRail,
                  foregroundColor: _adminRailText,
                  title: const _AdminBrand(),
                  actions: [_notificationButton()],
                )
              : null,
          body: Row(
            children: [
              if (!compact) SizedBox(width: 310, child: _sidebar()),
              Expanded(
                child: Column(
                  children: [
                    if (!compact) _topBar(),
                    Expanded(
                      child: SingleChildScrollView(
                        key: ValueKey((_selectedModule, _selectedSection)),
                        padding: EdgeInsets.fromLTRB(
                          compact ? 18 : 32,
                          compact ? 16 : 28,
                          compact ? 18 : 32,
                          32,
                        ),
                        child: _adminContent(compact),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _pageHeading(bool compact) {
    return Row(
      children: [
        Expanded(
          child: Text(
            _selectedModule.label,
            style: TextStyle(
              fontSize: compact ? 23 : 28,
              fontWeight: FontWeight.w800,
              letterSpacing: -.7,
            ),
          ),
        ),
        if (!compact || MediaQuery.sizeOf(context).width > 460)
          OutlinedButton.icon(
            onPressed: _selectedModule == _AdminModule.leaderboards
                ? _exportLeaderboard
                : _exportReportCsv,
            icon: const Icon(Icons.download_rounded, size: 16),
            label: const Text('Export'),
            style: OutlinedButton.styleFrom(
              foregroundColor: _adminRailSelected,
              side: const BorderSide(color: _border),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            ),
          ),
      ],
    );
  }

  Widget _sectionPage(bool compact) {
    final destination = (_selectedModule, _selectedSection);
    return switch (destination) {
      (_AdminModule.dashboard, 'Recent Activities') => _dashboardDetails(),
      (_AdminModule.players, _) => _playerManagementPage(compact),
      (_AdminModule.games, 'Maze Waste Sorting') => _plannedAdminWorkspace(),
      (_AdminModule.games, final mode) => _gameModeManagementPage(mode: mode),
      (_AdminModule.levels, _) => _levelManagementModule(compact),
      (_AdminModule.waste, null || 'Waste Items') => _wasteItemsModule(),
      (_AdminModule.waste, 'Categories') => _wasteCategoriesModule(),
      (_AdminModule.waste, 'Game Bins') => const _WasteSortingGuide(),
      (_AdminModule.quiz, null || 'Question Bank' || 'Topics') =>
        _quizManagementModule(),
      (_AdminModule.archive, 'Quick Reference') => const _WasteSortingGuide(),
      (_AdminModule.leaderboards, null || 'Rankings') ||
      (
        _AdminModule.reports,
        null || 'Player Reports' || 'Game Reports' || 'Learning Reports',
      ) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _pageHeading(compact),
          const SizedBox(height: 16),
          if (_selectedModule == _AdminModule.leaderboards)
            _leaderboardModule()
          else
            _reportsAnalyticsModule(),
        ],
      ),
      (_AdminModule.configuration, null || 'Global Settings') =>
        _gameConfigurationModule(),
      (_AdminModule.security, null || 'Admin Accounts') ||
      (
        _AdminModule.account,
        null || 'Profile' || 'Password',
      ) => _securityLogsModule(),
      (_AdminModule.security, 'Audit Logs') => _adminAuditWorkspace(),
      (_AdminModule.account, 'Logout') => _signOutWorkspace(),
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

class _DashboardMetric {
  const _DashboardMetric(
    this.value,
    this.label,
    this.tag,
    this.icon,
    this.iconBackground,
    this.color,
  );

  final String value;
  final String label;
  final String tag;
  final IconData icon;
  final Color iconBackground;
  final Color color;
}

class _DashboardMetricCard extends StatelessWidget {
  const _DashboardMetricCard({required this.metric});

  final _DashboardMetric metric;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: _surface,
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(10),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080D3B20),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 23,
                height: 23,
                decoration: BoxDecoration(
                  color: metric.iconBackground,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Icon(metric.icon, size: 13, color: metric.color),
              ),
              const Spacer(),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF5EC),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    metric.tag,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF39734B),
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            metric.value,
            style: const TextStyle(
              color: Color(0xFF1F2D25),
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            metric.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: _muted, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.color,
    required this.background,
    required this.icon,
  });

  final String label;
  final Color color;
  final Color background;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: _border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 8, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _SessionActivityChart extends StatefulWidget {
  const _SessionActivityChart({required this.days});

  final List<(DateTime, int)> days;

  @override
  State<_SessionActivityChart> createState() => _SessionActivityChartState();
}

class _SessionActivityChartState extends State<_SessionActivityChart> {
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final days = widget.days;
    final selected = _selected ?? days.length - 1;
    final maxSessions = days.fold(
      1,
      (largest, day) => day.$2 > largest ? day.$2 : largest,
    );
    final (date, count) = days[selected];
    final labels = MaterialLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${labels.formatShortDate(date)} · $count completed ${count == 1 ? 'round' : 'rounds'}',
          style: const TextStyle(
            color: _adminRail,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, (day, sessions)) in days.indexed)
                Expanded(
                  child: Tooltip(
                    message:
                        '${labels.formatShortDate(day)} · $sessions rounds',
                    child: Semantics(
                      selected: selected == index,
                      label: '${labels.formatShortDate(day)}, $sessions rounds',
                      child: Material(
                        color: selected == index
                            ? const Color(0xFFEAF5EC)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () => setState(() => _selected = index),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 6,
                            ),
                            child: Column(
                              children: [
                                Expanded(
                                  child: Align(
                                    alignment: Alignment.bottomCenter,
                                    child: FractionallySizedBox(
                                      heightFactor: sessions == 0
                                          ? .025
                                          : sessions / maxSessions,
                                      child: Container(
                                        width: 26,
                                        decoration: BoxDecoration(
                                          color: selected == index
                                              ? _adminRailSelected
                                              : const Color(0xFF48B186),
                                          borderRadius: BorderRadius.circular(
                                            5,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                ExcludeSemantics(
                                  child: Text(
                                    '${day.day}',
                                    style: const TextStyle(
                                      color: _adminRail,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GameModeChart extends StatefulWidget {
  const _GameModeChart({required this.counts});

  final List<(String, int, Color)> counts;

  @override
  State<_GameModeChart> createState() => _GameModeChartState();
}

class _GameModeChartState extends State<_GameModeChart> {
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final counts = widget.counts;
    final selected = _selected;
    final total = counts.fold(0, (sum, entry) => sum + entry.$2);
    final summary = selected == null
        ? '$total sample sessions'
        : '${counts[selected].$1} · ${counts[selected].$2} of $total sessions';

    return Column(
      children: [
        SizedBox(
          height: 110,
          width: 110,
          child: CustomPaint(painter: _GameModeDonutPainter(counts, selected)),
        ),
        const SizedBox(height: 8),
        Text(
          summary,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: _adminRail,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 6,
          runSpacing: 5,
          children: [
            for (final (index, (label, _, color)) in counts.indexed)
              ChoiceChip(
                avatar: Icon(Icons.circle, color: color, size: 10),
                label: Text(label),
                selected: selected == index,
                onSelected: (active) =>
                    setState(() => _selected = active ? index : null),
              ),
          ],
        ),
      ],
    );
  }
}

class _GameModeDonutPainter extends CustomPainter {
  const _GameModeDonutPainter(this.counts, this.selected);

  final List<(String, int, Color)> counts;
  final int? selected;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final rect = Rect.fromCircle(
      center: center,
      radius: size.shortestSide / 2 - 11,
    );
    final total = counts.fold(0, (sum, entry) => sum + entry.$2);
    if (total == 0) return;

    var startAngle = -1.570796;
    for (final (index, (_, count, color)) in counts.indexed) {
      if (count == 0) continue;
      final sweep = count / total * 6.283185;
      final paint = Paint()
        ..color = color.withValues(
          alpha: selected == null || selected == index ? 1 : .28,
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = selected == index ? 17 : 13;
      canvas.drawArc(rect, startAngle, sweep, false, paint);
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _GameModeDonutPainter oldDelegate) =>
      oldDelegate.counts != counts || oldDelegate.selected != selected;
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

class _SessionTableHeader extends StatelessWidget {
  const _SessionTableHeader();

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      color: _muted,
      fontSize: 12,
      fontWeight: FontWeight.w700,
      letterSpacing: .3,
    );
    return Container(
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      color: const Color(0xFFF7F9F7),
      child: const Row(
        children: [
          Expanded(
            flex: 3,
            child: Padding(
              padding: EdgeInsets.only(right: 12),
              child: Text('PLAYER', style: style),
            ),
          ),
          Expanded(
            flex: 2,
            child: Padding(
              padding: EdgeInsets.only(right: 12),
              child: Text('MODE', style: style),
            ),
          ),
          Expanded(
            flex: 1,
            child: Padding(
              padding: EdgeInsets.only(right: 12),
              child: Text('SCORE', style: style),
            ),
          ),
          Expanded(
            flex: 2,
            child: Padding(
              padding: EdgeInsets.only(right: 12),
              child: Text('ACCURACY', style: style),
            ),
          ),
          Expanded(
            flex: 1,
            child: Padding(
              padding: EdgeInsets.only(right: 12),
              child: Text(
                'DURATION',
                style: style,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          Expanded(flex: 2, child: Text('SUBMITTED', style: style)),
        ],
      ),
    );
  }
}

class _SessionTableRow extends StatelessWidget {
  const _SessionTableRow({required this.session, required this.isAlternate});

  final _GameSession session;
  final bool isAlternate;

  @override
  Widget build(BuildContext context) {
    final initials = session.player
        .split(' ')
        .map((part) => part[0])
        .take(2)
        .join();
    final modeColor = switch (session.mode) {
      'Eco Quiz' => const Color(0xFF3D83E9),
      'Waste Catcher' => const Color(0xFF21894F),
      _ => const Color(0xFFE68C19),
    };

    return Container(
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: isAlternate ? const Color(0xFFFAFCFA) : _surface,
        border: Border(bottom: BorderSide(color: _border)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Row(
              children: [
                CircleAvatar(
                  radius: 15,
                  backgroundColor: session.avatarColor,
                  child: Text(
                    initials,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        session.player,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        session.handle,
                        style: const TextStyle(color: _muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: modeColor.withValues(alpha: .10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  session.mode,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: modeColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            flex: 1,
            child: Text(
              session.score,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
          ),
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: session.accuracy / 100,
                        minHeight: 6,
                        backgroundColor: const Color(0xFFE8EEE9),
                        color: _accent,
                      ),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Text(
                    '${session.accuracy}%',
                    style: const TextStyle(fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            flex: 1,
            child: Text(
              session.duration,
              style: const TextStyle(fontSize: 14, color: _muted),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              session.submitted,
              style: const TextStyle(fontSize: 13, color: _muted),
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkspaceLink extends StatelessWidget {
  const _WorkspaceLink({
    required this.icon,
    required this.color,
    required this.background,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final Color background;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(7),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(7),
              ),
              child: Icon(icon, color: color, size: 13),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _muted, fontSize: 10),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              Icons.chevron_right_rounded,
              size: 15,
              color: Color(0xFF526159),
            ),
          ],
        ),
      ),
    );
  }
}

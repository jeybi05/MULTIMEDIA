part of '../main.dart';

// Content identifiers used by the existing pages and their contextual actions.
enum _AdminModule {
  dashboard,
  players,
  games,
  levels,
  waste,
  quiz,
  archive,
  progression,
  shop,
  economy,
  collection,
  dailyChallenges,
  honors,
  leaderboards,
  reports,
  announcements,
  website,
  support,
  media,
  configuration,
  security,
  account,
}

enum _AdminWorkspace {
  dashboard('dashboard', 'Dashboard', Icons.dashboard_outlined, [
    _AdminTab('Dashboard', _AdminModule.dashboard),
  ]),
  players('players', 'Players', Icons.groups_outlined, [
    _AdminTab('All Players', _AdminModule.players),
    _AdminTab(
      'Player Records',
      _AdminModule.players,
      section: 'Player Records',
    ),
    _AdminTab(
      'Account Management',
      _AdminModule.players,
      section: 'Account Management',
    ),
  ]),
  games('game-management', 'Game Management', Icons.sports_esports_outlined, [
    _AdminTab('Waste Catcher', _AdminModule.games, section: 'Waste Catcher'),
    _AdminTab(
      'Maze Waste Sorting',
      _AdminModule.games,
      section: 'Maze Waste Sorting',
    ),
    _AdminTab('Eco Quiz', _AdminModule.games, section: 'Eco Quiz'),
    _AdminTab(
      'Stages & Levels',
      _AdminModule.levels,
      sections: ['Levels', 'Stages', 'Unlock Requirements'],
    ),
    _AdminTab(
      'Question Bank',
      _AdminModule.quiz,
      sections: ['Question Bank', 'Topics', 'Level Assignments'],
    ),
    _AdminTab('Game settings overview', _AdminModule.games),
  ]),
  waste('waste-library', 'Waste Library', Icons.recycling_rounded, [
    _AdminTab('Waste Items', _AdminModule.waste),
    _AdminTab(
      'Categories & Materials',
      _AdminModule.waste,
      section: 'Categories',
    ),
    _AdminTab(
      'Eco Archive',
      _AdminModule.archive,
      sections: [
        'Specimen Library',
        'Classification Guide',
        'Quick Reference',
        'Learning Articles',
        'Discovery Analytics',
        'Mastery Analytics',
      ],
    ),
  ]),
  shop('shop-economy', 'Shop & Economy', Icons.storefront_outlined, [
    _AdminTab(
      'Cosmetic Catalog',
      _AdminModule.shop,
      sections: ['Cosmetic Catalog', 'Categories', 'Featured Items'],
    ),
    _AdminTab(
      'EcoCoins',
      _AdminModule.economy,
      sections: ['EcoCoins', 'Reward Rules'],
    ),
    _AdminTab('Transactions', _AdminModule.economy, section: 'Transactions'),
    _AdminTab(
      'Collections',
      _AdminModule.collection,
      sections: ['Ownership', 'Equipment', 'Entitlements'],
    ),
    _AdminTab(
      'XP & Ranks',
      _AdminModule.progression,
      sections: ['XP Rules', 'Player Levels', 'Ranks', 'Stars'],
    ),
  ]),
  challenges(
    'challenges-achievements',
    'Challenges & Achievements',
    Icons.military_tech_outlined,
    [
      _AdminTab(
        'Daily Challenges',
        _AdminModule.dailyChallenges,
        sections: ['Templates', 'Scheduling', 'Active Challenges', 'History'],
      ),
      _AdminTab(
        'Hall of Honors',
        _AdminModule.honors,
        sections: ['Achievements', 'Categories'],
      ),
      _AdminTab('Reward Claims', _AdminModule.honors, section: 'Rewards'),
    ],
  ),
  leaderboards('leaderboards', 'Leaderboards', Icons.emoji_events_outlined, [
    _AdminTab(
      'Overall',
      _AdminModule.leaderboards,
      sections: ['Rankings', 'Session Validation', 'Moderation'],
    ),
    _AdminTab(
      'Waste Catcher',
      _AdminModule.leaderboards,
      section: 'Waste Catcher',
    ),
    _AdminTab(
      'Maze Waste Sorting',
      _AdminModule.leaderboards,
      section: 'Maze Waste Sorting',
    ),
    _AdminTab('Eco Quiz', _AdminModule.leaderboards, section: 'Eco Quiz'),
  ]),
  reports('reports-analytics', 'Reports & Analytics', Icons.insights_outlined, [
    _AdminTab('Game Sessions', _AdminModule.reports, section: 'Game Reports'),
    _AdminTab(
      'Player Analytics',
      _AdminModule.reports,
      section: 'Player Reports',
    ),
    _AdminTab(
      'Learning Analytics',
      _AdminModule.reports,
      section: 'Learning Reports',
    ),
    _AdminTab(
      'Economy Analytics',
      _AdminModule.reports,
      section: 'Economy Reports',
    ),
  ]),
  content(
    'content-management',
    'Content Management',
    Icons.auto_stories_outlined,
    [
      _AdminTab(
        'Website',
        _AdminModule.website,
        sections: ['Home', 'About', 'Games', 'FAQ', 'Downloads'],
      ),
      _AdminTab('Mobile Home', _AdminModule.website, section: 'Mobile Home'),
      _AdminTab(
        'Announcements',
        _AdminModule.announcements,
        sections: ['In-App Notices', 'Scheduled Announcements'],
      ),
      _AdminTab(
        'Media Library',
        _AdminModule.media,
        sections: ['All Media', 'Images', 'Artwork', 'Icons', 'Game Assets'],
      ),
    ],
  ),
  settings('system-settings', 'System Settings', Icons.settings_outlined, [
    _AdminTab(
      'General',
      _AdminModule.configuration,
      sections: ['Global Settings', 'Maintenance'],
    ),
    _AdminTab(
      'Support',
      _AdminModule.support,
      sections: ['Inquiries', 'Bug Reports', 'Support Tickets'],
    ),
    _AdminTab(
      'App Versions',
      _AdminModule.configuration,
      section: 'App Versions',
    ),
    _AdminTab(
      'Security',
      _AdminModule.security,
      sections: ['Admin Accounts', 'Permissions'],
    ),
    _AdminTab('Audit Logs', _AdminModule.security, section: 'Audit Logs'),
  ]);

  const _AdminWorkspace(this.slug, this.label, this.icon, this.tabs);
  final String slug, label;
  final IconData icon;
  final List<_AdminTab> tabs;
}

class _AdminTab {
  const _AdminTab(
    this.label,
    this.module, {
    this.section,
    this.sections = const [],
  });

  final String label;
  final _AdminModule module;
  final String? section;
  final List<String> sections;

  String? get firstSection => sections.firstOrNull ?? section;
  String get slug => _adminSlug(label);
}

String _adminSlug(String label) =>
    label.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');

class _AdminLocation {
  const _AdminLocation(this.workspace, this.tab, this.section);

  factory _AdminLocation.workspace(_AdminWorkspace workspace) =>
      _AdminLocation.forTab(workspace, workspace.tabs.first);

  factory _AdminLocation.forTab(_AdminWorkspace workspace, _AdminTab tab) =>
      _AdminLocation(workspace, tab, tab.firstSection);

  final _AdminWorkspace workspace;
  final _AdminTab tab;
  final String? section;

  Uri get uri => Uri(
    pathSegments: [
      '',
      'admin',
      workspace.slug,
      if (workspace != _AdminWorkspace.dashboard) tab.slug,
      if (section != null && section != tab.firstSection) _adminSlug(section!),
    ],
  );

  static _AdminLocation forContent(_AdminModule module, String? section) {
    final primary = switch (module) {
      _AdminModule.dashboard => _AdminWorkspace.dashboard,
      _AdminModule.players => _AdminWorkspace.players,
      _AdminModule.games ||
      _AdminModule.levels ||
      _AdminModule.quiz => _AdminWorkspace.games,
      _AdminModule.waste || _AdminModule.archive => _AdminWorkspace.waste,
      _AdminModule.shop ||
      _AdminModule.economy ||
      _AdminModule.collection ||
      _AdminModule.progression => _AdminWorkspace.shop,
      _AdminModule.dailyChallenges ||
      _AdminModule.honors => _AdminWorkspace.challenges,
      _AdminModule.leaderboards => _AdminWorkspace.leaderboards,
      _AdminModule.reports => _AdminWorkspace.reports,
      _AdminModule.website ||
      _AdminModule.announcements ||
      _AdminModule.media => _AdminWorkspace.content,
      _ => _AdminWorkspace.settings,
    };
    if (module == _AdminModule.account) {
      return forContent(_AdminModule.security, 'Admin Accounts');
    }
    final tabs = primary.tabs.where((tab) => tab.module == module);
    final tab =
        tabs
            .where(
              (tab) =>
                  tab.section == section ||
                  (section != null && tab.sections.contains(section)),
            )
            .firstOrNull ??
        tabs.first;
    return _AdminLocation(
      primary,
      tab,
      section != null && tab.sections.contains(section)
          ? section
          : tab.firstSection,
    );
  }

  factory _AdminLocation.fromUri(Uri uri) {
    final segments = uri.pathSegments;
    final workspace = _AdminWorkspace.values
        .where((entry) => entry.slug == segments.elementAtOrNull(1))
        .firstOrNull;
    if (workspace == _AdminWorkspace.dashboard) {
      return _AdminLocation.workspace(_AdminWorkspace.dashboard);
    }
    if (workspace == null) {
      final legacySlugs = {
        'player-management': _AdminModule.players,
        'level-management': _AdminModule.levels,
        'eco-quiz-management': _AdminModule.quiz,
        'eco-archive': _AdminModule.archive,
        'player-progression': _AdminModule.progression,
        'eco-shop': _AdminModule.shop,
        'economy-management': _AdminModule.economy,
        'collection-management': _AdminModule.collection,
        'daily-challenges': _AdminModule.dailyChallenges,
        'hall-of-honors': _AdminModule.honors,
        'reports-and-analytics': _AdminModule.reports,
        'website-management': _AdminModule.website,
        'support-center': _AdminModule.support,
        'media-library': _AdminModule.media,
        'system-configuration': _AdminModule.configuration,
        'my-account': _AdminModule.account,
      };
      final oldSlug = segments.elementAtOrNull(1);
      final module =
          legacySlugs[oldSlug] ??
          _AdminModule.values
              .where(
                (entry) =>
                    _adminSlug(entry.name) == segments.elementAtOrNull(1) ||
                    entry.name == segments.elementAtOrNull(1),
              )
              .firstOrNull;
      if (module != null) {
        // Earlier views were in-memory. Accept their internal names as aliases.
        for (final workspace in _AdminWorkspace.values) {
          for (final tab in workspace.tabs.where(
            (tab) => tab.module == module,
          )) {
            for (final section in [tab.section, ...tab.sections].nonNulls) {
              if (_adminSlug(section) == segments.elementAtOrNull(2)) {
                return forContent(module, section);
              }
            }
          }
        }
        return forContent(module, null);
      }
      return _AdminLocation.workspace(_AdminWorkspace.dashboard);
    }
    final slug = segments.elementAtOrNull(2);
    final tab =
        workspace.tabs
            .where(
              (entry) =>
                  entry.slug == slug ||
                  entry.firstSection != null &&
                      _adminSlug(entry.firstSection!) == slug,
            )
            .firstOrNull ??
        workspace.tabs.first;
    final section =
        tab.sections
            .where((label) => _adminSlug(label) == segments.elementAtOrNull(3))
            .firstOrNull ??
        tab.firstSection;
    return _AdminLocation(workspace, tab, section);
  }
}

extension _AdminNavigation on _AdminDashboardState {
  _AdminLocation get _location =>
      context
          .dependOnInheritedWidgetOfExactType<_AdminRouteScope>()
          ?.location ??
      _localLocation;

  void _navigateAdmin(_AdminLocation location) {
    if (location.uri == _location.uri) return;
    if (context.getInheritedWidgetOfExactType<_AdminRouteScope>()
        case final scope?) {
      scope.onNavigate(location);
    } else {
      _update(() => _localLocation = location);
    }
  }

  void _openAdminSection(_AdminModule module, [String? section]) =>
      _navigateAdmin(_AdminLocation.forContent(module, section));

  Future<void> _signOut() async {
    try {
      await widget.supabase?.auth.signOut();
    } on AuthException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not end the Supabase session. Try again.'),
        ),
      );
      return;
    }
    if (!mounted) return;
    if (context.getInheritedWidgetOfExactType<_AdminRouteScope>()
        case final scope?) {
      scope.onSignedOut();
    } else {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => _LoginPage(supabase: widget.supabase),
        ),
        (_) => false,
      );
    }
  }

  Widget _sidebar({bool drawer = false, bool collapsed = false}) {
    const groups = {
      'Overview': [_AdminWorkspace.dashboard, _AdminWorkspace.players],
      'Game & learning': [_AdminWorkspace.games, _AdminWorkspace.waste],
      'Rewards & engagement': [
        _AdminWorkspace.shop,
        _AdminWorkspace.challenges,
        _AdminWorkspace.leaderboards,
      ],
      'Insights & administration': [
        _AdminWorkspace.reports,
        _AdminWorkspace.content,
        _AdminWorkspace.settings,
      ],
    };
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF09513C), Color(0xFF08352D), Color(0xFF061F1B)],
          stops: [0, .30, 1],
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showScene =
              !collapsed && !drawer && constraints.maxHeight >= 810;
          return Column(
            children: [
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: collapsed ? 6 : 16,
                  vertical: collapsed ? 14 : 17,
                ),
                child: _AdminBrand(collapsed: collapsed, stacked: showScene),
              ),
              const Divider(
                indent: 14,
                endIndent: 14,
                color: _adminRailSelected,
              ),
              Expanded(
                child: SingleChildScrollView(
                  key: const ValueKey('admin-sidebar-scroll'),
                  primary: false,
                  padding: EdgeInsets.fromLTRB(
                    collapsed ? 8 : 12,
                    7,
                    collapsed ? 8 : 12,
                    10,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final entry in groups.entries) ...[
                        if (!collapsed && entry.key != groups.keys.first)
                          const Padding(
                            padding: EdgeInsets.fromLTRB(8, 6, 8, 0),
                            child: Divider(height: 1, color: Color(0x4480D7AC)),
                          ),
                        if (!collapsed)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(9, 9, 0, 4),
                            child: Semantics(
                              header: true,
                              child: Text(
                                entry.key,
                                style: const TextStyle(
                                  color: _adminRailMuted,
                                  fontSize: 10.5,
                                  letterSpacing: .57,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          )
                        else if (entry.key != groups.keys.first)
                          const Padding(
                            padding: EdgeInsets.symmetric(
                              vertical: 5,
                              horizontal: 8,
                            ),
                            child: Divider(color: _adminRailSelected),
                          ),
                        for (final workspace in entry.value)
                          _AdminNavItem(
                            key: ValueKey('admin-nav-${workspace.name}'),
                            label: workspace.label,
                            icon: workspace.icon,
                            selected: _location.workspace == workspace,
                            collapsed: collapsed,
                            onPressed: () {
                              if (drawer) {
                                _scaffoldKey.currentState?.closeDrawer();
                              }
                              _navigateAdmin(
                                _AdminLocation.workspace(workspace),
                              );
                            },
                          ),
                      ],
                    ],
                  ),
                ),
              ),
              if (showScene)
                SizedBox(
                  height: (constraints.maxHeight - 720).clamp(112.0, 245.0),
                  child: const _AdminSidebarScene(),
                ),
              DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF064737), Color(0xFF062721)],
                  ),
                  border: Border(top: BorderSide(color: Color(0xCC3C9A71))),
                ),
                child: _adminAccount(collapsed: collapsed, drawer: drawer),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _adminAccount({required bool collapsed, required bool drawer}) {
    final user = widget.supabase?.auth.currentUser;
    final name = user?.userMetadata?['full_name'];
    final display = name is String && name.trim().isNotEmpty
        ? name.trim()
        : user?.email ?? 'Preview';
    final identity = user?.email;
    final initials = display
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part.characters.first.toUpperCase())
        .join();
    return Padding(
      key: const ValueKey('admin-account-area'),
      padding: EdgeInsets.symmetric(
        horizontal: collapsed ? 6 : 10,
        vertical: 8,
      ),
      child: Row(
        children: [
          if (!collapsed) ...[
            CircleAvatar(
              radius: 17,
              foregroundColor: _adminEmerald,
              backgroundColor: _adminRailSelected,
              child: user == null
                  ? const Icon(Icons.person_outline_rounded, size: 18)
                  : Text(
                      initials,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Tooltip(
                    message: identity == null || identity == display
                        ? display
                        : '$display · $identity',
                    child: Text(
                      display,
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                      style: const TextStyle(
                        color: _adminRailText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Text(
                    'Admin',
                    style: TextStyle(color: _adminRailMuted, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
          PopupMenuButton<String>(
            tooltip: 'Admin account',
            iconColor: _adminRailText,
            icon: Icon(
              collapsed ? Icons.account_circle_outlined : Icons.more_horiz,
            ),
            onSelected: (action) {
              if (drawer) _scaffoldKey.currentState?.closeDrawer();
              if (action == 'account') {
                _openAdminSection(_AdminModule.security, 'Admin Accounts');
              } else {
                unawaited(_signOut());
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'account',
                child: Text('Profile and password'),
              ),
              PopupMenuItem(value: 'logout', child: Text('Logout')),
            ],
          ),
          if (!collapsed)
            IconButton(
              tooltip: 'Sign out',
              onPressed: () {
                if (drawer) _scaffoldKey.currentState?.closeDrawer();
                unawaited(_signOut());
              },
              icon: const Icon(
                Icons.logout_rounded,
                color: _adminRailMuted,
                size: 20,
              ),
            ),
        ],
      ),
    );
  }

  Widget _adminPageTitle({required bool compact}) {
    final location = _location;
    if (location.workspace == _AdminWorkspace.dashboard) {
      return compact
          ? const Text(
              'Dashboard',
              style: TextStyle(color: _ink, fontWeight: FontWeight.w700),
            )
          : const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          location.workspace.label,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: _ink,
            fontWeight: FontWeight.w800,
            fontSize: compact ? 16 : 18,
          ),
        ),
        Text(
          [
            location.tab.label,
            if (location.section case final section?
                when section != location.tab.label &&
                    (location.tab.sections.isNotEmpty ||
                        location.tab.section != section))
              section,
          ].join(' / '),
          key: const ValueKey('admin-breadcrumb'),
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: _muted, fontSize: 12),
        ),
      ],
    );
  }

  Widget _topBar() => DecoratedBox(
    decoration: const BoxDecoration(
      color: _adminPearl,
      border: Border(bottom: BorderSide(color: _border)),
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 16, 8),
      child: Row(
        children: [
          IconButton(
            tooltip: _sidebarCollapsed ? 'Expand sidebar' : 'Collapse sidebar',
            onPressed: () =>
                _update(() => _sidebarCollapsed = !_sidebarCollapsed),
            color: _accent,
            icon: Icon(
              _sidebarCollapsed ? Icons.menu_open_rounded : Icons.menu_rounded,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: _adminPageTitle(compact: false)),
          if (widget.supabase == null)
            const _AdminStatus('Preview workspace', _AdminTone.neutral),
          const SizedBox(width: 8),
          _notificationButton(),
        ],
      ),
    ),
  );

  Widget _notificationButton() => IconButton(
    tooltip: 'Notifications',
    onPressed: () =>
        _openAdminSection(_AdminModule.announcements, 'In-App Notices'),
    icon: const Icon(
      Icons.notifications_none_rounded,
      color: _accent,
      size: 21,
    ),
  );
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/expedition/logo.png',
    width: 70,
    height: 46,
    fit: BoxFit.contain,
    semanticLabel: 'EcoSort',
  );
}

class _AdminBrand extends StatelessWidget {
  const _AdminBrand({this.collapsed = false, this.stacked = false});
  final bool collapsed, stacked;

  @override
  Widget build(BuildContext context) {
    final artwork = Image.asset(
      'assets/expedition/logo.png',
      key: const ValueKey('admin-logo'),
      width: stacked ? 146 : (collapsed ? 55 : 88),
      height: stacked ? 64 : 48,
      fit: BoxFit.contain,
      semanticLabel: 'EcoSort',
    );
    final label = Text(
      'Admin Console',
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: _adminRailText,
        fontSize: stacked ? 17 : 15,
        fontWeight: FontWeight.w800,
      ),
    );
    if (stacked) return Column(spacing: 3, children: [artwork, label]);
    return Row(
      mainAxisAlignment: collapsed
          ? MainAxisAlignment.center
          : MainAxisAlignment.start,
      spacing: 9,
      children: [
        artwork,
        if (!collapsed) Flexible(child: label),
      ],
    );
  }
}

class _AdminSidebarScene extends StatelessWidget {
  const _AdminSidebarScene();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.expand(
      key: const ValueKey('admin-sidebar-mascot'),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final height = constraints.maxHeight;
          return Stack(
            fit: StackFit.expand,
            children: [
              ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (bounds) => const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Color(0xCCFFFFFF),
                    Colors.white,
                    Colors.transparent,
                  ],
                  stops: [0, .40, .78, 1],
                ).createShader(bounds),
                child: Image.asset(
                  'assets/expedition/lagoon.jpg',
                  fit: BoxFit.cover,
                  alignment: const Alignment(0, .15),
                  color: const Color(0x80304537),
                  colorBlendMode: BlendMode.multiply,
                ),
              ),
              Positioned(
                width: height * .64,
                height: 19,
                right: 9,
                bottom: 11,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      colors: [Color(0xB0001813), Colors.transparent],
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 2,
                bottom: 10,
                height: height * .83,
                width: height * .76,
                child: Image.asset(
                  'assets/expedition/shelly.png',
                  fit: BoxFit.contain,
                  alignment: Alignment.bottomCenter,
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class _AdminNavItem extends StatelessWidget {
  const _AdminNavItem({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.collapsed,
    required this.onPressed,
  });
  final String label;
  final IconData icon;
  final bool selected, collapsed;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final color = selected ? Colors.white : _adminRailText;
    final style = TextButton.styleFrom(
      alignment: collapsed ? Alignment.center : Alignment.centerLeft,
      foregroundColor: color,
      backgroundColor: Colors.transparent,
      overlayColor: _adminEmerald.withValues(alpha: .14),
      animationDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : _adminMotion,
      minimumSize: Size(0, collapsed ? 40 : 36),
      padding: EdgeInsets.symmetric(
        horizontal: collapsed ? 0 : 10,
        vertical: 6,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
    );
    final glyph = Icon(
      icon,
      size: 20,
      color: selected ? const Color(0xFFE2FF9A) : _adminRailMuted,
    );
    return Semantics(
      identifier: (key! as ValueKey<String>).value,
      selected: selected,
      child: Stack(
        fit: StackFit.passthrough,
        alignment: Alignment.centerLeft,
        children: [
          if (selected)
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xB29AE570)),
                    gradient: const LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [
                        Color(0xFF487E38),
                        Color(0xFF116142),
                        Color(0xFF095339),
                      ],
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x5538864A),
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          collapsed
              ? Tooltip(
                  message: label,
                  child: TextButton(
                    onPressed: onPressed,
                    style: style,
                    child: glyph,
                  ),
                )
              : TextButton.icon(
                  onPressed: onPressed,
                  style: style,
                  icon: glyph,
                  label: Text(label),
                ),
          if (selected)
            const Positioned(
              left: 0,
              top: 10,
              bottom: 10,
              child: IgnorePointer(
                child: SizedBox(
                  width: 3,
                  child: ColoredBox(color: Color(0xFFCBF875)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

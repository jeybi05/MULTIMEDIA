part of '../main.dart';

const _adminRail = Color(0xFF092E32);
const _adminRailSelected = Color(0xFF14574E);
const _adminRailText = Color(0xFFE5F4EF);
const _adminRailMuted = Color(0xFFA8C7C2);
const _adminEmerald = Color(0xFF69E0AE);
const _adminGold = Color(0xFFF2C365);

enum _AdminModule {
  dashboard('Dashboard', Icons.dashboard_outlined, [
    'System Overview',
    'Recent Activities',
  ]),
  players('Player Management', Icons.groups_outlined, ['All Players']),
  games('Game Management', Icons.sports_esports_outlined, [
    'Waste Catcher',
    'Maze Waste Sorting',
    'Eco Quiz',
  ]),
  levels('Level Management', Icons.layers_outlined, [
    'Stages',
    'Levels',
    'Unlock Requirements',
  ]),
  waste('Waste Library', Icons.recycling_rounded, ['Categories']),
  quiz('Eco Quiz Management', Icons.quiz_outlined, [
    'Question Bank',
    'Topics',
    'Level Assignments',
  ]),
  archive('Eco Archive', Icons.auto_stories_outlined, [
    'Classification Guide',
    'Specimen Library',
    'Quick Reference',
    'Learning Articles',
    'Discovery Analytics',
    'Mastery Analytics',
  ]),
  progression('Player Progression', Icons.trending_up_rounded, [
    'XP Rules',
    'Player Levels',
    'Ranks',
    'Stars',
  ]),
  shop('Eco Shop', Icons.storefront_outlined, [
    'Cosmetic Catalog',
    'Categories',
    'Featured Items',
  ]),
  economy('Economy Management', Icons.paid_outlined, [
    'EcoCoins',
    'Transactions',
    'Reward Rules',
  ]),
  collection('Collection Management', Icons.inventory_2_outlined, [
    'Ownership',
    'Equipment',
    'Entitlements',
  ]),
  dailyChallenges('Daily Challenges', Icons.calendar_today_outlined, [
    'Templates',
    'Scheduling',
    'Active Challenges',
    'History',
  ]),
  honors('Hall of Honors', Icons.military_tech_outlined, [
    'Achievements',
    'Categories',
    'Rewards',
  ]),
  leaderboards('Leaderboards', Icons.emoji_events_outlined, [
    'Rankings',
    'Session Validation',
    'Moderation',
  ]),
  reports('Reports and Analytics', Icons.insights_outlined, [
    'Player Reports',
    'Game Reports',
    'Learning Reports',
    'Economy Reports',
  ]),
  announcements('Announcements', Icons.campaign_outlined, [
    'In-App Notices',
    'Scheduled Announcements',
  ]),
  website('Website Management', Icons.language_rounded, [
    'Home',
    'About',
    'Games',
    'FAQ',
    'Downloads',
  ]),
  support('Support Center', Icons.support_agent_rounded, [
    'Inquiries',
    'Bug Reports',
    'Support Tickets',
  ]),
  media('Media Library', Icons.perm_media_outlined, [
    'Images',
    'Artwork',
    'Icons',
    'Game Assets',
  ]),
  configuration('System Configuration', Icons.tune_rounded, [
    'Global Settings',
    'Maintenance',
    'App Versions',
  ]),
  security('Security', Icons.shield_outlined, [
    'Admin Accounts',
    'Permissions',
    'Audit Logs',
  ]),
  account('My Account', Icons.manage_accounts_outlined, [
    'Profile',
    'Password',
    'Logout',
  ]);

  const _AdminModule(this.label, this.icon, this.sections);

  final String label;
  final IconData icon;
  final List<String> sections;
}

extension _AdminNavigation on _AdminDashboardState {
  void _openAdminSection(_AdminModule module, [String? section]) {
    _update(() {
      _selectedModule = module;
      _selectedSection = section;
      _expandedModule = module;
    });
  }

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
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => _LoginPage(supabase: widget.supabase),
      ),
      (_) => false,
    );
  }

  Widget _sidebar({bool compact = false}) {
    return ColoredBox(
      color: _adminRail,
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            child: _AdminBrand(),
          ),
          const Divider(height: 1, color: _adminRailSelected),
          Expanded(
            child: SingleChildScrollView(
              key: const ValueKey('admin-sidebar-scroll'),
              primary: false,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _sidebarGroup('MAIN NAVIGATION', const [
                    _AdminModule.dashboard,
                    _AdminModule.players,
                    _AdminModule.games,
                    _AdminModule.levels,
                  ], compact),
                  _sidebarGroup('CONTENT DATABASE', const [
                    _AdminModule.waste,
                    _AdminModule.quiz,
                    _AdminModule.archive,
                    _AdminModule.progression,
                    _AdminModule.shop,
                    _AdminModule.economy,
                    _AdminModule.collection,
                    _AdminModule.dailyChallenges,
                    _AdminModule.honors,
                  ], compact),
                  _sidebarGroup('INSIGHTS & METRICS', const [
                    _AdminModule.leaderboards,
                    _AdminModule.reports,
                  ], compact),
                  _sidebarGroup('SYSTEM ADMINISTRATION', const [
                    _AdminModule.announcements,
                    _AdminModule.website,
                    _AdminModule.support,
                    _AdminModule.media,
                    _AdminModule.configuration,
                    _AdminModule.security,
                    _AdminModule.account,
                  ], compact),
                ],
              ),
            ),
          ),
          const Divider(height: 1, color: _adminRailSelected),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 18,
                  backgroundColor: _adminRailSelected,
                  foregroundColor: _adminEmerald,
                  child: Text(
                    'JL',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Jordan Lee',
                        style: TextStyle(
                          color: _adminRailText,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Super Admin',
                        style: TextStyle(color: _adminRailMuted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Sign out',
                  onPressed: _signOut,
                  icon: const Icon(
                    Icons.logout_rounded,
                    color: _adminRailMuted,
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sidebarGroup(String title, List<_AdminModule> modules, bool compact) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 13, 8, 6),
          child: Text(
            title,
            style: const TextStyle(
              color: _adminRailMuted,
              fontSize: 12,
              letterSpacing: .8,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        for (final module in modules) ...[
          _AdminNavItem(
            key: ValueKey('admin-nav-${module.name}'),
            label: module.label,
            icon: module.icon,
            selected: _selectedModule == module,
            expanded: _expandedModule == module,
            onPressed: () {
              _openAdminSection(module);
              if (compact) Navigator.of(context).pop();
            },
            onExpand: () => _update(() {
              _expandedModule = _expandedModule == module ? null : module;
            }),
          ),
          if (_expandedModule == module)
            for (final section in module.sections)
              Padding(
                padding: const EdgeInsets.only(left: 30),
                child: TextButton(
                  key: ValueKey('admin-section-${module.name}-$section'),
                  onPressed: () {
                    _openAdminSection(module, section);
                    if (compact) Navigator.of(context).pop();
                  },
                  style: TextButton.styleFrom(
                    alignment: Alignment.centerLeft,
                    foregroundColor:
                        _selectedModule == module && _selectedSection == section
                        ? _adminEmerald
                        : _adminRailMuted,
                    minimumSize: const Size(0, 40),
                  ),
                  child: Text(section),
                ),
              ),
        ],
      ],
    );
  }

  Widget _topBar() {
    return ColoredBox(
      color: _adminRail,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        child: Row(
          children: [
            const Icon(Icons.eco_outlined, size: 17, color: _adminEmerald),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _visibleAdminSection != null
                    ? '${_selectedModule.label} / $_visibleAdminSection'
                    : _selectedModule.label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _adminRailText,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              widget.supabase == null ? 'Demo workspace' : 'Supabase workspace',
              style: const TextStyle(color: _adminGold, fontSize: 12),
            ),
            const SizedBox(width: 12),
            _notificationButton(),
          ],
        ),
      ),
    );
  }

  Widget _notificationButton() {
    return IconButton(
      tooltip: 'Notifications',
      onPressed: () => ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('You’re all caught up.'))),
      icon: const Icon(
        Icons.notifications_none_rounded,
        color: _adminRailText,
        size: 21,
      ),
    );
  }
}

class _AdminBrand extends StatelessWidget {
  const _AdminBrand();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Image.asset(
          'assets/expedition/logo.png',
          key: const ValueKey('admin-logo'),
          width: 96,
          height: 44,
          fit: BoxFit.contain,
          semanticLabel: 'EcoSort',
        ),
        const SizedBox(width: 10),
        const Flexible(
          child: Text(
            'Admin Console',
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: _adminRailText,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

class _AdminNavItem extends StatelessWidget {
  const _AdminNavItem({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.expanded,
    required this.onPressed,
    required this.onExpand,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final bool expanded;
  final VoidCallback onPressed;
  final VoidCallback onExpand;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? _adminRailSelected : Colors.transparent,
      borderRadius: BorderRadius.circular(9),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              selected: selected,
              child: TextButton.icon(
                onPressed: onPressed,
                style: TextButton.styleFrom(
                  alignment: Alignment.centerLeft,
                  foregroundColor: selected ? _adminEmerald : _adminRailText,
                  iconColor: selected ? _adminEmerald : _adminRailMuted,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 9,
                  ),
                  textStyle: const TextStyle(fontWeight: FontWeight.w600),
                ),
                icon: Icon(icon, size: 18),
                label: Text(label),
              ),
            ),
          ),
          IconButton(
            tooltip: expanded ? 'Hide $label sections' : 'Show $label sections',
            color: selected ? _adminEmerald : _adminRailMuted,
            icon: Icon(
              expanded ? Icons.expand_less_rounded : Icons.expand_more_rounded,
              size: 17,
            ),
            onPressed: onExpand,
          ),
        ],
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: _accent,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: _accent.withValues(alpha: .18),
            blurRadius: 16,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: const Icon(Icons.eco_rounded, size: 26, color: Colors.white),
    );
  }
}

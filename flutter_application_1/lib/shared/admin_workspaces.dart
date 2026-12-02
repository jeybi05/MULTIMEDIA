part of '../main.dart';

extension _AdminWorkspaces on _AdminDashboardState {
  Widget _adminContent() {
    final location = _location;
    if (location.workspace == _AdminWorkspace.dashboard) return _overview();
    if (location.workspace == _AdminWorkspace.reports) return _sectionPage();
    if (location.workspace == _AdminWorkspace.players) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 13,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: _PlayerPanelSurface(
              child: Padding(
                padding: const EdgeInsets.all(5),
                child: Wrap(
                  key: const ValueKey('admin-workspace-tabs'),
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final (index, tab) in location.workspace.tabs.indexed)
                      _PlayersSegment(
                        key: ValueKey('admin-tab-${tab.slug}'),
                        label: tab.label,
                        icon: _PlayerScene.values[index].icon,
                        selected: location.tab == tab,
                        onPressed: () => _navigateAdmin(
                          _AdminLocation.forTab(location.workspace, tab),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          _playerManagementPage(),
        ],
      );
    }
    if (location.workspace == _AdminWorkspace.games) {
      const icons = [
        Icons.delete_sweep_rounded,
        Icons.route_rounded,
        Icons.school_rounded,
        Icons.layers_rounded,
        Icons.quiz_rounded,
        Icons.tune_rounded,
      ];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: _PlayerPanelSurface(
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Wrap(
                  key: const ValueKey('admin-workspace-tabs'),
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final (index, tab) in location.workspace.tabs.indexed)
                      _PlayersSegment(
                        key: ValueKey('admin-tab-${tab.slug}'),
                        label: tab.label,
                        icon: icons[index % icons.length],
                        selected: location.tab == tab,
                        onPressed: () => _navigateAdmin(
                          _AdminLocation.forTab(location.workspace, tab),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (location.tab.sections.isNotEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: _PlayerPanelSurface(
                tint: _playerTeal,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  child: Wrap(
                    key: const ValueKey('admin-workspace-sections'),
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final section in location.tab.sections)
                        _AdminTabChip(
                          identifier: 'admin-section-${_adminSlug(section)}',
                          chipKey: ValueKey(
                            'admin-section-${location.tab.module.name}-$section',
                          ),
                          label: section == location.tab.label
                              ? 'Overview'
                              : section,
                          selected: location.section == section,
                          secondary: true,
                          onSelected: () => _navigateAdmin(
                            _AdminLocation(
                              location.workspace,
                              location.tab,
                              section,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          _sectionPage(),
        ],
      );
    }
    final scene = switch (location.workspace) {
      _AdminWorkspace.waste => (
        _PlayerScene.records,
        _playerTeal,
        'Manage specimens, waste classifications, and learning guidance for EcoSort.',
        'assets/expedition/games/mascot-scientist.png',
        [
          Icons.recycling_rounded,
          Icons.layers_outlined,
          Icons.menu_book_outlined,
        ],
      ),
      _AdminWorkspace.shop => (
        _PlayerScene.records,
        _playerGold,
        'Explore cosmetics, EcoCoin activity, and player progression.',
        'assets/expedition/reports/economy.webp',
        [
          Icons.storefront_outlined,
          Icons.paid_outlined,
          Icons.receipt_long_outlined,
          Icons.inventory_2_outlined,
          Icons.trending_up_rounded,
        ],
      ),
      _AdminWorkspace.challenges => (
        _PlayerScene.directory,
        _playerGold,
        'Review daily objectives, Hall of Honors milestones, and reward claims.',
        'assets/expedition/games/mascot-forest.png',
        [
          Icons.event_available_outlined,
          Icons.military_tech_outlined,
          Icons.redeem_rounded,
        ],
      ),
      _AdminWorkspace.leaderboards => (
        _PlayerScene.directory,
        _playerJade,
        'Review rankings and compare performance across the three EcoSort games.',
        'assets/expedition/games/mascot-coastal.png',
        [
          Icons.leaderboard_outlined,
          Icons.delete_sweep_outlined,
          Icons.route_outlined,
          Icons.quiz_outlined,
        ],
      ),
      _AdminWorkspace.content => (
        _PlayerScene.records,
        _playerTeal,
        'Preview the public website and browse mobile content, announcements, and assets.',
        'assets/expedition/players/records.webp',
        [
          Icons.language_rounded,
          Icons.phone_android_outlined,
          Icons.campaign_outlined,
          Icons.perm_media_outlined,
        ],
      ),
      _AdminWorkspace.settings => (
        _PlayerScene.accounts,
        _playerJade,
        'Manage application identity, admin access, and operational settings.',
        'assets/expedition/players/accounts.webp',
        [
          Icons.settings_outlined,
          Icons.support_agent_rounded,
          Icons.system_update_outlined,
          Icons.shield_outlined,
          Icons.history_rounded,
        ],
      ),
      _ => null,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 13,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: _PlayerPanelSurface(
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Wrap(
                key: const ValueKey('admin-workspace-tabs'),
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final (index, tab) in location.workspace.tabs.indexed)
                    Semantics(
                      identifier: 'admin-tab-${tab.slug}',
                      child: _PlayersSegment(
                        key: ValueKey('admin-tab-${tab.slug}'),
                        label: tab.label,
                        icon: scene?.$5[index] ?? location.workspace.icon,
                        selected: location.tab == tab,
                        onPressed: () => _navigateAdmin(
                          _AdminLocation.forTab(location.workspace, tab),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (scene case final branding?
            when location.workspace != _AdminWorkspace.content)
          _AdminExpeditionHero(
            title: location.workspace.label,
            description: branding.$3,
            icon: location.workspace.icon,
            color: branding.$2,
            scene: branding.$1,
            mascotAsset: switch (location.workspace) {
              _AdminWorkspace.waste => switch (location.tab.module) {
                _AdminModule.archive => 'assets/expedition/players/records.webp',
                _ when location.tab.section == 'Categories' =>
                  'assets/expedition/shop/mascot-rainforest.png',
                _ => branding.$4,
              },
              _AdminWorkspace.shop => switch (location.tab.label) {
                'EcoCoins' => 'assets/expedition/shop/mascot-golden-protector.png',
                'Transactions' => 'assets/expedition/players/records.webp',
                'Collections' => 'assets/expedition/shop/mascot-ocean.png',
                'XP & Ranks' => 'assets/expedition/shop/mascot-legend.png',
                _ => branding.$4,
              },
              _AdminWorkspace.challenges => switch (location.tab.label) {
                'Hall of Honors' => 'assets/expedition/shop/mascot-legend.png',
                'Reward Claims' => 'assets/expedition/shop/mascot-golden-protector.png',
                _ => branding.$4,
              },
              _AdminWorkspace.leaderboards => switch (location.tab.label) {
                'Overall' => 'assets/expedition/shop/mascot-golden-protector.png',
                'Maze Waste Sorting' => _GameThemeSpec.of(_ManagedGame.maze).mascotAsset,
                'Eco Quiz' => _GameThemeSpec.of(_ManagedGame.quiz).mascotAsset,
                _ => branding.$4,
              },
              _AdminWorkspace.settings => switch (location.tab.label) {
                'General' => 'assets/expedition/players/profile.webp',
                'Support' => 'assets/expedition/players/directory.webp',
                'App Versions' => 'assets/expedition/games/mascot-ocean-guardian.png',
                'Audit Logs' => 'assets/expedition/players/records.webp',
                _ => branding.$4,
              },
              _ => branding.$4,
            },
            height: 133,
          ),
        if (location.tab.sections.isNotEmpty)
          Align(
            alignment: Alignment.centerLeft,
            child: _PlayerPanelSurface(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                child: Wrap(
                  key: const ValueKey('admin-workspace-sections'),
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final section in location.tab.sections)
                      _AdminTabChip(
                        identifier: 'admin-section-${_adminSlug(section)}',
                        chipKey: ValueKey(
                          'admin-section-${location.tab.module.name}-$section',
                        ),
                        label: section == location.tab.label
                            ? 'Overview'
                            : section,
                        selected: location.section == section,
                        secondary: true,
                        onSelected: () => _navigateAdmin(
                          _AdminLocation(
                            location.workspace,
                            location.tab,
                            section,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        _sectionPage(),
      ],
    );
  }

  Widget _plannedAdminWorkspace() {
    return _workspaceCard(
      icon: _location.workspace.icon,
      title: _location.section ?? _location.tab.label,
      description: switch (_location.workspace) {
        _AdminWorkspace.shop => 'The mobile app supplies its bundled cosmetic catalog and local wallet. Shared inventory and economy records are pending.',
        _AdminWorkspace.challenges => 'This section is planned. The mobile app currently handles challenge definitions, achievement progress and reward claims.',
        _AdminWorkspace.leaderboards => 'Session validation and moderation need a verified campaign-session source.',
        _AdminWorkspace.reports => 'This report needs a live economy data source. Implementation follows the dashboard work in Phase 04.',
        _AdminWorkspace.content =>
          'Publishing controls for this section need a connected content feed.',
        _AdminWorkspace.settings =>
          'This configuration requires a connected administration service.',
        _ => 'Management controls are planned for this section.',
      },
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const _AdminStatus('Planned', _AdminTone.neutral),
          if (_location.workspace == _AdminWorkspace.shop)
            OutlinedButton.icon(
              onPressed: () =>
                  _openAdminSection(_AdminModule.reports, 'Economy Reports'),
              icon: const Icon(Icons.insights_outlined, size: 17),
              label: const Text('View Economy Analytics'),
            ),
        ],
      ),
    );
  }

  Widget _websitePreviewWorkspace() {
    final about = _location.section == 'About';
    return _workspaceCard(
      icon: Icons.language_rounded,
      title: about ? 'About EcoSort' : 'Public Home',
      description: 'Open the public page included in this demo workspace.',
      child: FilledButton.icon(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (previewContext) => about
                ? const EcoSortAboutPage()
                : PublicHomePage(
                    autoAnimate: false,
                    supabase: widget.supabase,
                    onAdminLogin: () {
                      Navigator.of(previewContext).pop();
                      _openAdminSection(_AdminModule.dashboard);
                    },
                  ),
          ),
        ),
        icon: const Icon(Icons.open_in_new_rounded, size: 16),
        label: const Text('Open Preview'),
      ),
    );
  }

  Widget _adminAuditWorkspace() {
    return _workspaceCard(
      icon: Icons.history_rounded,
      title: 'Audit Logs',
      description: 'Illustrative administrative events for the demo.',
      child: Column(
        children: [
          for (final entry in _AdminProfileSecurityScreenState._auditEntries)
            _AuditTrailRow(
              date: entry.date,
              action: entry.action,
              actor: entry.actor,
              result: entry.result,
            ),
        ],
      ),
    );
  }

  Widget _mediaWorkspace() {
    const assets = [
      (
        'Tropical lagoon',
        'assets/expedition/lagoon.jpg',
        ['Images', 'Artwork', 'Game Assets'],
      ),
      (
        'Official EcoSort logo',
        'assets/expedition/logo.png',
        ['Images', 'Artwork', 'Game Assets'],
      ),
      (
        'Captain Shelly',
        'assets/expedition/shelly.png',
        ['Images', 'Artwork', 'Game Assets'],
      ),
      (
        'Shelly with analytics tablet',
        'assets/expedition/players/records.webp',
        ['Images', 'Artwork'],
      ),
      (
        'Shelly and EcoCoins',
        'assets/expedition/reports/economy.webp',
        ['Images', 'Artwork'],
      ),
    ];
    final section = _location.section == 'All Media' ? null : _location.section;
    if (section == 'Icons') {
      return _workspaceCard(
        icon: Icons.interests_outlined,
        title: section!,
        description: 'Icons used in the waste guide and admin console.',
        child: const Wrap(
          spacing: 14,
          runSpacing: 12,
          children: [
            _ExpeditionIcon(icon: Icons.eco_outlined),
            _ExpeditionIcon(icon: Icons.recycling_rounded),
            _ExpeditionIcon(icon: Icons.warning_amber_rounded),
            _ExpeditionIcon(icon: Icons.delete_sweep_rounded),
            _ExpeditionIcon(icon: Icons.emoji_events_outlined),
          ],
        ),
      );
    }
    return _workspaceCard(
      icon: Icons.perm_media_outlined,
      title: section ?? 'Media Library',
      description: 'Browse artwork bundled with EcoSort.',
      child: _AdminBalancedGrid(
        desktopColumns: 3,
        desktopWidth: 800,
        gap: 12,
        children: [
          for (final (name, path, sections) in assets)
            if (section == null || sections.contains(section))
              _PlayerPanelSurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DecoratedBox(
                      decoration: const BoxDecoration(
                        gradient: RadialGradient(
                          colors: [Color(0xFF177B5D), Color(0xFF062D25)],
                        ),
                      ),
                      child: Image.asset(
                        path,
                        height: 155,
                        fit: BoxFit.contain,
                        excludeFromSemantics: true,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(10),
                      child: Text(
                        name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

}

Widget _workspaceCard({
  required IconData icon,
  required String title,
  required String description,
  Widget? child,
}) => _PlayerPanelSurface(
  child: Padding(
    padding: const EdgeInsets.all(_adminInset),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        _PlayerPanelTitle(title, icon, subtitle: description),
        if (child != null) Align(alignment: Alignment.centerLeft, child: child),
      ],
    ),
  ),
);

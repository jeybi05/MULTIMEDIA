part of '../../main.dart';

enum _PlayerProfileGroup {
  overview('Overview', [_PlayerTab.overview]),
  gameplay('Gameplay & Progress', [
    _PlayerTab.gameHistory,
    _PlayerTab.progression,
    _PlayerTab.personalRecords,
  ]),
  learning('Learning Performance', [
    _PlayerTab.performance,
    _PlayerTab.learningProgress,
    _PlayerTab.ecoArchive,
  ]),
  rewards('Rewards & Collection', [
    _PlayerTab.wallet,
    _PlayerTab.collection,
    _PlayerTab.equipment,
    _PlayerTab.achievements,
    _PlayerTab.dailyChallenges,
  ]),
  account('Activity & Account', [_PlayerTab.accountActivity]);

  const _PlayerProfileGroup(this.label, this.tabs);
  final String label;
  final List<_PlayerTab> tabs;
}

class _PlayerProfilePage extends StatefulWidget {
  const _PlayerProfilePage({
    required this.player,
    required this.service,
    required this.demoSessions,
    required this.demoActivity,
    required this.initialAction,
    required this.initialTab,
    required this.onChanged,
  });

  final _Player player;
  final _PlayerService? service;
  final List<_GameSession> demoSessions;
  final List<_PlayerRecord> demoActivity;
  final _PlayerAction? initialAction;
  final _PlayerTab initialTab;
  final ValueChanged<_Player?> onChanged;

  @override
  State<_PlayerProfilePage> createState() => _PlayerProfilePageState();
}

class _PlayerProfilePageState extends State<_PlayerProfilePage> {
  late _Player _player = widget.player;
  late Future<_PlayerProfile?>? _profile = widget.service?.profile(_player.id);
  late _PlayerAction? _initialAction = widget.initialAction;
  late _PlayerTab _tab = widget.initialTab;
  bool _flaggedOnly = false;
  bool _submitting = false;
  ({String signature, String id})? _pendingOperation;
  String _walletFilter = 'All';
  String _achievementCategory = 'All';

  void _offerInitialAction(_Player player) {
    final action = _initialAction;
    if (action == null) return;
    _initialAction = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_playerActionsFor(player).contains(action) &&
          _playerCan(player, action, demo: widget.service == null)) {
        _openAction(player, action);
      } else {
        _notify('This action is unavailable for the current account.');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalPadding = _adminWorkspacePadding(screenWidth).left;
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _surface,
        foregroundColor: _ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: _border),
        ),
        title: screenWidth >= 700
            ? Row(
                spacing: 10,
                children: [
                  const Text(
                    'Player Profile',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Flexible(
                    child: Text(
                      '· ${_player.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              )
            : const Text(
                'Player Profile',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontWeight: FontWeight.w700,
                ),
              ),
      ),
      body: FutureBuilder<_PlayerProfile?>(
        future: _profile,
        builder: (context, result) {
          final ready = result.connectionState == ConnectionState.done;
          final data = ready ? result.data : null;
          final player = data?.player ?? _player;
          final serviceLoaded = widget.service == null || data != null;
          if (serviceLoaded) _offerInitialAction(player);
          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: 20,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                _profileIdentity(player),
                if (_submitting ||
                    result.connectionState == ConnectionState.waiting)
                  const LinearProgressIndicator(
                    semanticsLabel: 'Loading player profile',
                  ),
                if (widget.service != null && ready && data == null)
                  _card(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 8,
                      children: [
                        const Text('Player details are unavailable.'),
                        TextButton(
                          onPressed: () {
                            final request = widget.service!.profile(_player.id);
                            setState(() {
                              _profile = request;
                            });
                          },
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                if (serviceLoaded &&
                    _playerActionsFor(player).any(
                      (action) => _playerCan(
                        player,
                        action,
                        demo: widget.service == null,
                      ),
                    ))
                  _actionPanel(player, serviceLoaded),
                if (serviceLoaded) _profileWorkspace(player, data),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _profileIdentity(_Player player) => _PlayerCinematicHero(
    scene: _PlayerScene.profile,
    child: LayoutBuilder(
      builder: (context, bounds) {
        final wide = bounds.maxWidth >= 620;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: wide ? 18 : 12,
          children: [
            DecoratedBox(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    Color(0xFFFFEDAD),
                    Color(0xFFB87822),
                    Color(0xFFFFE099),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x90002219),
                    offset: Offset(0, 4),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: _PlayerAvatar(player: player, radius: wide ? 48 : 26),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 7,
                children: [
                  const Text(
                    'PLAYER EXPEDITION RECORD',
                    style: TextStyle(
                      color: Color(0xFFB2DFC8),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                  Text(
                    player.name,
                    style: TextStyle(
                      color: Colors.white,
                      fontFamily: 'Outfit',
                      fontSize: wide ? 32 : 24,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                    ),
                  ),
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (player.username.isNotEmpty)
                        Text(
                          '@${player.username}',
                          style: const TextStyle(
                            color: Color(0xFFD7F2E4),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      if (player.email.isNotEmpty)
                        Text(
                          player.email,
                          style: const TextStyle(color: _adminRailText),
                        ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _PlayerStatusLabel(status: player.status),
                      if (player.verificationLabel(
                            supabase: widget.service?.supabase != null,
                          ) ==
                          'Verified')
                        const _AdminStatus(
                          'Email verified',
                          _AdminTone.positive,
                        ),
                      if (player.registered case final date?)
                        Text(
                          'Registered $date · UTC',
                          style: const TextStyle(
                            fontSize: 12,
                            color: _adminRailText,
                          ),
                        ),
                      if (player.lastActive != null)
                        Text(
                          'Last active · ${_playerDate(context, player.lastActive)}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: _adminRailText,
                          ),
                        ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: .35),
                          ),
                          backgroundColor: Colors.white.withValues(alpha: .08),
                          minimumSize: const Size(0, 34),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                        ),
                        onPressed: () =>
                            _copyPlayerText(context, player.id, 'Player ID'),
                        icon: const Icon(Icons.copy_outlined, size: 15),
                        label: const Text('Copy player ID'),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: .35),
                          ),
                          backgroundColor: Colors.white.withValues(alpha: .08),
                          minimumSize: const Size(0, 34),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                        ),
                        onPressed: () =>
                            _selectProfileTab(_PlayerTab.gameHistory),
                        icon: const Icon(Icons.bar_chart_rounded, size: 16),
                        label: const Text('View player records'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      },
    ),
  );

  Widget _profileWorkspace(_Player player, _PlayerProfile? data) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 14,
    children: [_profileNavigation(), _tabContent(player, data)],
  );

  Widget _profileNavigation() {
    final group = _PlayerProfileGroup.values.firstWhere(
      (group) => group.tabs.contains(_tab),
    );
    return _PlayerPanelSurface(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final option in _PlayerProfileGroup.values)
                  _PlayersSegment(
                    key: ValueKey('player-profile-${option.name}'),
                    label: option.label,
                    icon: option.tabs.first.icon,
                    selected: option == group,
                    onPressed: () => _selectProfileTab(option.tabs.first),
                  ),
              ],
            ),
            if (group.tabs.length > 1) ...[
              const Divider(height: 1, color: _border),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final tab in group.tabs)
                    _AdminTabChip(
                      identifier: 'player-tab-${tab.name}',
                      chipKey: ValueKey('player-tab-${tab.name}'),
                      label: tab.label,
                      selected: tab == _tab,
                      secondary: true,
                      onSelected: () => _selectProfileTab(tab),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _selectProfileTab(_PlayerTab tab) {
    setState(() {
      _tab = tab;
      _flaggedOnly = false;
    });
  }

  Widget _actionPanel(_Player player, bool serviceLoaded) {
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          const Text(
            'Administrative actions',
            style: TextStyle(
              color: _adminRail,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          if (widget.service == null)
            const Text(
              'Demo edits and account status changes stay in this console session.',
              style: TextStyle(color: _muted),
            ),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final action in _playerActionsFor(player).where(
                (action) =>
                    _playerCan(player, action, demo: widget.service == null),
              ))
                OutlinedButton.icon(
                  key: ValueKey('player-action-${action.name}'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _adminRailSelected,
                    disabledForegroundColor: _muted,
                    backgroundColor:
                        action == _PlayerAction.editProfile &&
                            serviceLoaded &&
                            _playerCan(
                              player,
                              action,
                              demo: widget.service == null,
                            )
                        ? _expeditionMint
                        : null,
                    side: const BorderSide(color: _border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                  onPressed:
                      serviceLoaded &&
                          !_submitting &&
                          _playerCan(
                            player,
                            action,
                            demo: widget.service == null,
                          )
                      ? () => _openAction(player, action)
                      : null,
                  icon: Icon(action.icon, size: 17),
                  label: Text(action.label),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tabContent(_Player player, _PlayerProfile? data) {
    final database = widget.service?.supabase;
    final connected = database != null;
    final records = widget.service == null
        ? _demoRecords(_tab)
        : data?.sections[_tab];
    if (_tab == _PlayerTab.overview) return _expeditionOverview(player, data);
    if (_tab == _PlayerTab.learningProgress && database != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          _LearningPlayerProfile(
            key: ValueKey(player.id),
            client: database,
            playerId: player.id,
          ),
          if (records?.isNotEmpty == true)
            _AdminSurface(
              child: ExpansionTile(
                title: const Text('Campaign quiz performance by topic'),
                childrenPadding: const EdgeInsets.all(12),
                children: _sectionRows(data),
              ),
            ),
        ],
      );
    }
    if (_tab == _PlayerTab.gameHistory && !_flaggedOnly) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          if (connected)
            const _AdminNotice(
              'Latest 100 synced campaign sessions and online pilot submissions.',
              inline: true,
            ),
          if (records == null)
            const _AdminNotice('Game history is unavailable for this player.')
          else
            _PlayerRecordList(
              key: ValueKey(player.id),
              records: records,
              player: player,
              source: widget.service == null
                  ? 'Demo gameplay'
                  : 'Connected gameplay records',
            ),
        ],
      );
    }
    final unavailable = switch (_tab) {
      _PlayerTab.wallet => 'Confirmed wallet and purchase records are unavailable.',
      _PlayerTab.collection =>
        'Confirmed cosmetic ownership records are unavailable.',
      _PlayerTab.equipment =>
        'Confirmed equipment records are unavailable.',
      _PlayerTab.achievements =>
        'Confirmed achievement records are unavailable.',
      _PlayerTab.dailyChallenges =>
        'Confirmed challenge records are unavailable.',
      _ => null,
    };
    if (connected && records == null && unavailable != null) {
      return _AdminNotice(unavailable);
    }
    if (_tab == _PlayerTab.wallet) {
      return _walletWorkspace(player, data, connected: connected);
    }
    if (_tab == _PlayerTab.collection) {
      return _collectionWorkspace(data, connected: connected);
    }
    if (_tab == _PlayerTab.equipment) {
      return _equipmentWorkspace(data, connected: connected);
    }
    if (_tab == _PlayerTab.achievements) {
      return _achievementsWorkspace(data, connected: connected);
    }
    if (_tab == _PlayerTab.dailyChallenges) {
      return _dailyChallengesWorkspace(data, connected: connected);
    }
    if (_tab == _PlayerTab.accountActivity) {
      return _accountActivityWorkspace(player, data, connected: connected);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        if (_tab == _PlayerTab.progression) ...[
          _progressionCard(player),
          if (records == null) _playerCampaignCards(),
        ],
        if (_tab == _PlayerTab.performance && connected)
          _PlayerPanels([
            _PilotBreakdown(records: records),
            _profilePilotTrend(data?.sections[_PlayerTab.gameHistory]),
          ]),
        if (_tab == _PlayerTab.ecoArchive && records == null) _ecoArchiveCatalogPreview(),
        _card(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Text(
                _flaggedOnly ? 'Suspicious Sessions' : _tab.label,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  fontFamily: 'Outfit',
                ),
              ),
              if (_tab.description.isNotEmpty && !_flaggedOnly)
                Text(_tab.description, style: const TextStyle(color: _muted)),
              if (_tab == _PlayerTab.progression)
                _profileFacts([
                  ('Player level', player.level),
                  ('Rank', player.rank),
                  ('XP', player.xp),
                  ('Stars', player.stars),
                ]),
              ..._sectionRows(data),
            ],
          ),
        ),
      ],
    );
  }

  Widget _expeditionOverview(_Player player, _PlayerProfile? data) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 14,
    children: [
      _progressionCard(player),
      _PlayerMetricGrid(
        metrics: [
          (
            'Stars earned',
            player.stars?.toString() ?? 'Unavailable',
            '180 campaign stars available',
            Icons.star_rounded,
          ),
          (
            'EcoCoins',
            player.ecoCoins?.toString() ?? 'Unavailable',
            'Player wallet balance',
            Icons.paid_rounded,
          ),
          (
            'Best campaign score',
            player.bestScore?.toString() ?? 'Unavailable',
            'Synced campaign sessions',
            Icons.emoji_events_rounded,
          ),
        ],
      ),
      _PlayerPanels(
        [
          _PlayerAnalyticsPanel(
            title: const _PlayerPanelTitle(
              'Overall campaign progress',
              Icons.donut_large_rounded,
              subtitle: 'Clears by game mode',
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                const Text(
                  '3 games · 12 stages · 60 levels · 180 stars',
                  style: TextStyle(fontWeight: FontWeight.w800, color: _ink),
                ),
                for (final (label, detail) in _campaignOverview(data))
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: _background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _border),
                    ),
                    child: Row(
                      spacing: 8,
                      children: [
                        const Icon(Icons.circle, size: 9, color: _adminRail),
                        Expanded(
                          child: Text(
                            label,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        Text(
                          detail,
                          style: const TextStyle(fontSize: 12, color: _muted),
                        ),
                      ],
                    ),
                  ),
                if (data?.sections[_PlayerTab.progression] == null)
                  const Text(
                    'Campaign progress is unavailable for this player.',
                    style: TextStyle(fontSize: 12, color: _muted, height: 1.35),
                  ),
              ],
            ),
          ),
          _PlayerAnalyticsPanel(
            title: const _PlayerPanelTitle(
              'Game progress',
              Icons.sports_esports_rounded,
              subtitle: 'Campaign levels and unlocks',
            ),
            child: switch (data?.sections[_PlayerTab.progression]) {
              final progress? => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: _recordTiles(progress),
              ),
              null => _playerCampaignCards(),
            },
          ),
        ],
        flex: const [2, 5],
        breakpoint: 920,
      ),
      _PlayerPanels(
        [
          _PlayerAnalyticsPanel(
            title: const _PlayerPanelTitle(
              'Recent activity',
              Icons.history_rounded,
              subtitle: 'Account & online quiz timeline',
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 6,
              children: [
                if (player.registered case final date?)
                  _playerAccountEvent(
                    Icons.person_add_alt_1_outlined,
                    'Registration recorded',
                    '$date · UTC',
                  ),
                if (player.lastActive case final date?)
                  _playerAccountEvent(
                    Icons.schedule_rounded,
                    'Latest recorded activity',
                    _playerDate(context, date),
                  ),
                ..._pilotTimeline(data, limit: 3),
                if (player.registered == null && player.lastActive == null)
                  const Text(
                    'No recorded account activity in this session.',
                    style: TextStyle(color: _muted, fontSize: 13),
                  ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () =>
                        _selectProfileTab(_PlayerTab.accountActivity),
                    icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                    label: const Text('View full activity'),
                  ),
                ),
              ],
            ),
          ),
          _profilePilotTrend(data?.sections[_PlayerTab.gameHistory]),
        ],
        flex: const [2, 3],
        breakpoint: 860,
      ),
    ],
  );

  Widget _progressionCard(_Player player) {
    final xp = player.xp;
    final known = xp != null && xp >= 0;
    final levelKnown = known && player.level == xp ~/ 500 + 1;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0A664E), Color(0xFF064A3B), Color(0xFF043429)],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x2806382B),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, bounds) {
          final wide = bounds.maxWidth >= 680;
          final summary = Row(
            spacing: 14,
            children: [
              const _PlayerEmblem(Icons.shield_rounded, _playerGold, size: 56),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    const Text(
                      'PLAYER PROGRESSION',
                      style: TextStyle(
                        color: Color(0xFFA7DFC6),
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                      ),
                    ),
                    Text(
                      [
                        if (player.level case final level?) 'Level $level',
                        ?player.rank,
                        if (known) '$xp XP',
                        if (!known &&
                            player.level == null &&
                            player.rank == null)
                          'Progression unavailable',
                      ].join(' · '),
                      style: const TextStyle(
                        color: Colors.white,
                        fontFamily: 'Outfit',
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
          final progress = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 8,
                runSpacing: 4,
                children: [
                  Text(
                    levelKnown
                        ? 'Next level progress'
                        : 'Progression sync status',
                    style: const TextStyle(
                      color: Color(0xFFD5F3E4),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    levelKnown
                        ? '${xp % 500} / 500 XP'
                        : 'Device-local until synced',
                    style: const TextStyle(
                      color: Color(0xFFBCE967),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: levelKnown ? (xp % 500) / 500 : 0,
                  minHeight: 8,
                  color: const Color(0xFFBCE967),
                  backgroundColor: const Color(0xFF155947),
                ),
              ),
              Text(
                levelKnown
                    ? '${500 - xp % 500} XP to next level'
                    : 'Next-level progress unavailable',
                style: const TextStyle(color: _adminRailText, fontSize: 12),
              ),
            ],
          );
          if (!wide) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [summary, progress],
            );
          }
          return Row(
            spacing: 24,
            children: [
              Expanded(flex: 5, child: summary),
              Expanded(flex: 4, child: progress),
            ],
          );
        },
      ),
    );
  }

  Widget _walletWorkspace(
    _Player player,
    _PlayerProfile? data, {
    required bool connected,
  }) {
    final records = widget.service == null
        ? _demoRecords(_PlayerTab.wallet)
        : data?.sections[_PlayerTab.wallet];
    final filtered = (records ?? const <_PlayerRecord>[]).where((record) {
      if (_walletFilter == 'All') return true;
      if ((record.fields['EcoCoins'], record.fields['Type']) case (
        final num amount, final String type,
      )) {
        return switch (_walletFilter) {
          'Earned' => amount > 0,
          'Spent' => amount < 0,
          'Purchases' => type == 'purchase',
          _ => true,
        };
      }
      final text = '${record.title} ${record.fields.values.join(' ')}'
          .toLowerCase();
      return switch (_walletFilter) {
        'Earned' =>
          text.contains('earn') ||
              text.contains('reward') ||
              text.contains('bonus'),
        'Spent' => text.contains('spent') || text.contains('spend'),
        'Purchases' => text.contains('purchase') || text.contains('shop'),
        _ => true,
      };
    }).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF0A5C46), Color(0xFF053B2E), Color(0xFF1E4C2E)],
            ),
            border: Border.all(color: const Color(0xFF53A87E)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x2806382B),
                blurRadius: 14,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: LayoutBuilder(
            builder: (context, bounds) {
              final balance = player.ecoCoins?.toString() ?? 'Unavailable';
              final stats = [
                (
                  'Current balance',
                  balance,
                  Icons.account_balance_wallet_rounded,
                ),
                ('Total earned', player.walletEarned?.toString() ?? 'Unavailable', Icons.trending_up_rounded),
                ('Total spent', player.walletSpent?.toString() ?? 'Unavailable', Icons.shopping_bag_outlined),
              ];
              final header = Row(
                spacing: 14,
                children: [
                  const _PlayerEmblem(
                    Icons.paid_rounded,
                    _playerGold,
                    size: 58,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 4,
                      children: [
                        const Text(
                          'ECOCOINS WALLET',
                          style: TextStyle(
                            color: Color(0xFFFFE59B),
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.1,
                          ),
                        ),
                        Text(
                          player.ecoCoins == null
                              ? 'Balance unavailable'
                              : '${player.ecoCoins} EcoCoins',
                          style: const TextStyle(
                            color: Colors.white,
                            fontFamily: 'Outfit',
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          connected
                              ? 'Confirmed wallet and up to 100 recent transactions.'
                              : 'Session-local preview wallet.',
                          style: const TextStyle(
                            color: _adminRailText,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
              final statTiles = Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final (label, value, icon) in stats)
                    Container(
                      width: bounds.maxWidth >= 760 ? 180 : 155,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .10),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: .18),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 4,
                        children: [
                          Row(
                            spacing: 6,
                            children: [
                              Icon(
                                icon,
                                size: 15,
                                color: const Color(0xFFFFE59B),
                              ),
                              Expanded(
                                child: Text(
                                  label,
                                  style: const TextStyle(
                                    color: Color(0xFFD5F3E4),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Text(
                            value,
                            style: const TextStyle(
                              color: Colors.white,
                              fontFamily: 'Outfit',
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              );
              if (bounds.maxWidth >= 960) {
                return Row(
                  spacing: 20,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(child: header),
                    statTiles,
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 14,
                children: [header, statTiles],
              );
            },
          ),
        ),
        _card(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  const _PlayerPanelTitle(
                    'Transaction history',
                    Icons.receipt_long_rounded,
                    subtitle: 'Earned rewards, purchases, and daily challenge bonuses',
                    color: _playerGold,
                  ),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final filter in const [
                        'All',
                        'Earned',
                        'Spent',
                        'Purchases',
                      ])
                        ChoiceChip(
                          label: Text(filter),
                          selected: _walletFilter == filter,
                          onSelected: (_) =>
                              setState(() => _walletFilter = filter),
                        ),
                    ],
                  ),
                ],
              ),
              if (records == null)
                _AdminNotice(
                  connected
                      ? 'EcoCoin balance and transactions are stored on the player’s device.'
                      : 'Records for this section are unavailable.',
                  inline: true,
                )
              else if (filtered.isEmpty)
                const _AdminNotice('No records in this section.', inline: true)
              else
                ..._recordTiles(filtered),
            ],
          ),
        ),
      ],
    );
  }

  static const _cosmeticCategories = [
    (
      'Trash Bin Skins',
      'Classic Trash Bins',
      '4 category bin sprites',
      'assets/expedition/games/waste/category-recyclable.jpg',
    ),
    (
      'Waste Catcher Backgrounds',
      'Tropical Outpost',
      'Catcher arena backdrop',
      'assets/expedition/games/catcher.jpg',
    ),
    (
      'Maze Themes',
      'Classic Garden Maze',
      'Board walls & floor theme',
      'assets/expedition/games/maze.jpg',
    ),
    (
      'Mascot Outfits',
      'Classic Explorer',
      'Shelly companion look',
      'assets/expedition/shelly.png',
    ),
    (
      'Avatars',
      'Mika, Kai, Amara, Mateo, Lin',
      'Explorer portrait set',
      'assets/expedition/players/profile.webp',
    ),
    (
      'Avatar Borders',
      'Classic Explorer',
      'Profile frame treatment',
      'assets/expedition/players/accounts.webp',
    ),
    (
      'Profile Banners',
      'Tropical Expedition',
      'Expedition header art',
      'assets/expedition/lagoon.jpg',
    ),
    (
      'Player Titles',
      'Earned & shop honors',
      'Profile display title',
      'assets/expedition/metrics/trophy.png',
    ),
  ];

  Widget _collectionWorkspace(_PlayerProfile? data, {required bool connected}) {
    final records = widget.service == null
        ? _demoRecords(_PlayerTab.collection)
        : data?.sections[_PlayerTab.collection];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        _card(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              const _PlayerPanelTitle(
                'Cosmetic collection gallery',
                Icons.collections_bookmark_rounded,
                subtitle: '8 active mobile cosmetic categories · Catalog reference separate from player ownership',
                color: _playerTeal,
              ),
              LayoutBuilder(
                builder: (context, bounds) {
                  final columns = bounds.maxWidth >= 1020
                      ? 4
                      : bounds.maxWidth >= 560
                      ? 2
                      : 1;
                  const gap = 12.0;
                  final width =
                      (bounds.maxWidth - gap * (columns - 1)) / columns;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final (title, starter, detail, art)
                          in _cosmeticCategories)
                        SizedBox(
                          width: width,
                          child: _PlayerPanelSurface(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                AspectRatio(
                                  aspectRatio: 16 / 9,
                                  child: ColoredBox(
                                    color: const Color(0xFFEAF6F0),
                                    child: Image.asset(
                                      art,
                                      fit: BoxFit.cover,
                                      excludeFromSemantics: true,
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    spacing: 4,
                                    children: [
                                      Text(
                                        title,
                                        style: const TextStyle(
                                          fontFamily: 'Outfit',
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15,
                                          color: _ink,
                                        ),
                                      ),
                                      Text(
                                        'Default: $starter',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: _adminRailSelected,
                                        ),
                                      ),
                                      Text(
                                        detail,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: _muted,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      const _AdminStatus(
                                        'Ownership unavailable',
                                        _AdminTone.neutral,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
              if (records == null)
                _AdminNotice(
                  connected
                      ? 'Ownership and equipment are stored on the player’s device. The loadout supports bin skins, Catcher backgrounds, Maze themes, mascot outfits, avatars, avatar borders, profile banners and titles.'
                      : 'Records for this section are unavailable.',
                  inline: true,
                )
              else if (records.isEmpty)
                const _AdminNotice('No records in this section.', inline: true)
              else
                ..._recordTiles(records),
            ],
          ),
        ),
      ],
    );
  }

  Widget _equipmentWorkspace(_PlayerProfile? data, {required bool connected}) {
    final records = widget.service == null
        ? _demoRecords(_PlayerTab.equipment)
        : data?.sections[_PlayerTab.equipment];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        _card(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              const _PlayerPanelTitle(
                'Equipped loadout slots',
                Icons.checkroom_rounded,
                subtitle:
                    'Read-only inspection of the 8 active equipment slots',
                color: _playerJade,
              ),
              LayoutBuilder(
                builder: (context, bounds) {
                  final columns = bounds.maxWidth >= 1020
                      ? 4
                      : bounds.maxWidth >= 560
                      ? 2
                      : 1;
                  const gap = 12.0;
                  final width =
                      (bounds.maxWidth - gap * (columns - 1)) / columns;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final (slot, starter, _, art) in _cosmeticCategories)
                        SizedBox(
                          width: width,
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: _background,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: _border),
                            ),
                            child: Row(
                              spacing: 12,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Image.asset(
                                    art,
                                    width: 56,
                                    height: 56,
                                    fit: BoxFit.cover,
                                    excludeFromSemantics: true,
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    spacing: 3,
                                    children: [
                                      Text(
                                        slot,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13,
                                          color: _ink,
                                        ),
                                      ),
                                      Text(
                                        'Catalog default: $starter',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: _muted,
                                        ),
                                      ),
                                      const Text(
                                        'Not synchronized',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: _playerGold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
              if (records == null)
                _AdminNotice(
                  connected
                      ? 'Ownership and equipment are stored on the player’s device. The loadout supports bin skins, Catcher backgrounds, Maze themes, mascot outfits, avatars, avatar borders, profile banners and titles.'
                      : 'Records for this section are unavailable.',
                  inline: true,
                )
              else if (records.isEmpty)
                const _AdminNotice('No records in this section.', inline: true)
              else
                ..._recordTiles(records),
            ],
          ),
        ),
      ],
    );
  }

  static const _achievementCatalogPreview = [
    (
      'Expedition First Steps',
      'Journey',
      'Common',
      'Complete your first EcoSort expedition level.',
      '50 EcoCoins',
    ),
    (
      'Conveyor Specialist',
      'Catcher',
      'Rare',
      'Clear Waste Catcher stages with high sorting accuracy.',
      '120 EcoCoins',
    ),
    (
      'Labyrinth Navigator',
      'Maze',
      'Rare',
      'Route all materials cleanly through Living Maze stages.',
      '120 EcoCoins',
    ),
    (
      'Field Researcher',
      'Quiz',
      'Epic',
      'Master multi-format Eco Quiz questions across topics.',
      'Title & 200 EcoCoins',
    ),
    (
      'Archive Curator',
      'Archive',
      'Rare',
      'Discover waste specimens and build Archive evidence.',
      '150 EcoCoins',
    ),
    (
      'Specimen Mastery',
      'Mastery',
      'Epic',
      'Reach 80% accuracy across 5+ graded attempts on specimens.',
      'Seal & 250 EcoCoins',
    ),
    (
      'Daily Steadfast',
      'Dedication',
      'Rare',
      'Complete daily challenge sets across Asia/Manila days.',
      '150 EcoCoins',
    ),
    (
      'EcoSort Legend',
      'Legendary',
      'Legendary',
      'Achieve top expedition mastery across all stations.',
      'Trophy & Legendary Title',
    ),
  ];

  Widget _achievementsWorkspace(
    _PlayerProfile? data, {
    required bool connected,
  }) {
    final records = widget.service == null
        ? _demoRecords(_PlayerTab.achievements)
        : data?.sections[_PlayerTab.achievements];
    const categories = [
      'All',
      'Journey',
      'Catcher',
      'Maze',
      'Quiz',
      'Archive',
      'Mastery',
      'Dedication',
      'Legendary',
    ];
    final items = _achievementCatalogPreview
        .where(
          (item) =>
              _achievementCategory == 'All' || item.$2 == _achievementCategory,
        )
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: const LinearGradient(
              colors: [Color(0xFF0A5E48), Color(0xFF063D30)],
            ),
          ),
          child: Row(
            spacing: 14,
            children: [
              Image.asset(
                'assets/expedition/metrics/trophy.png',
                width: 58,
                height: 58,
                fit: BoxFit.contain,
                excludeFromSemantics: true,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    const Text(
                      'HALL OF HONORS · 38 CATALOG ACHIEVEMENTS',
                      style: TextStyle(
                        color: Color(0xFFFFE59B),
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const Text(
                      'Catalog definitions across 8 categories & 4 rarities',
                      style: TextStyle(
                        color: Colors.white,
                        fontFamily: 'Outfit',
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      connected && records != null
                          ? 'Confirmed progress, unlocks, and reward claims.'
                          : 'Achievement records are unavailable.',
                      style: const TextStyle(color: _adminRailText, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        _card(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final category in categories)
                    ChoiceChip(
                      label: Text(category),
                      selected: _achievementCategory == category,
                      onSelected: (_) =>
                          setState(() => _achievementCategory = category),
                    ),
                ],
              ),
              LayoutBuilder(
                builder: (context, bounds) {
                  final columns = bounds.maxWidth >= 980
                      ? 4
                      : bounds.maxWidth >= 560
                      ? 2
                      : 1;
                  const gap = 12.0;
                  final width =
                      (bounds.maxWidth - gap * (columns - 1)) / columns;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final (name, cat, rarity, desc, reward) in items)
                        SizedBox(
                          width: width,
                          child: Container(
                            padding: const EdgeInsets.all(13),
                            decoration: BoxDecoration(
                              color: _background,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: _border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 6,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      cat,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: _playerTeal,
                                      ),
                                    ),
                                    _AdminStatus(
                                      rarity,
                                      rarity == 'Legendary'
                                          ? _AdminTone.caution
                                          : rarity == 'Epic'
                                          ? _AdminTone.positive
                                          : _AdminTone.neutral,
                                    ),
                                  ],
                                ),
                                Text(
                                  name,
                                  style: const TextStyle(
                                    fontFamily: 'Outfit',
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                    color: _ink,
                                  ),
                                ),
                                Text(
                                  desc,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: _muted,
                                    height: 1.35,
                                  ),
                                ),
                                Text(
                                  'Reward: $reward',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: _playerGold,
                                  ),
                                ),
                                const Text(
                                  'Unlock status unavailable',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: _muted,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
              if (records == null)
                _AdminNotice(
                  connected
                      ? 'The Hall of Honors catalog has 38 achievements. Player unlocks, rewards and featured honors have not been synchronized.'
                      : 'Records for this section are unavailable.',
                  inline: true,
                )
              else if (records.isEmpty)
                const _AdminNotice('No records in this section.', inline: true)
              else
                ..._recordTiles(records),
            ],
          ),
        ),
      ],
    );
  }

  Widget _dailyChallengesWorkspace(
    _PlayerProfile? data, {
    required bool connected,
  }) {
    final records = widget.service == null
        ? _demoRecords(_PlayerTab.dailyChallenges)
        : data?.sections[_PlayerTab.dailyChallenges];
    final manilaNow = DateTime.now().toUtc().add(const Duration(hours: 8));
    final manilaDate =
        '${manilaNow.year}-${manilaNow.month.toString().padLeft(2, '0')}-${manilaNow.day.toString().padLeft(2, '0')}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        _card(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  _PlayerPanelTitle(
                    'Daily Challenges · $manilaDate (Asia/Manila)',
                    Icons.event_available_rounded,
                    subtitle: 'Confirmed station progress and EcoCoins claims',
                    color: _playerLime,
                  ),
                  const _AdminStatus(
                    '14-day history window',
                    _AdminTone.neutral,
                  ),
                ],
              ),
              if (!connected) _playerCampaignCards(),
              if (records == null)
                _AdminNotice(
                  connected
                      ? 'Daily Challenge records are unavailable. Daily cycles use Asia/Manila.'
                      : 'Records for this section are unavailable.',
                  inline: true,
                )
              else if (records.isEmpty)
                const _AdminNotice('No records in this section.', inline: true)
              else
                ..._recordTiles(records),
            ],
          ),
        ),
      ],
    );
  }

  Widget _ecoArchiveCatalogPreview() => _card(
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        const _PlayerPanelTitle(
          'Eco Archive specimen catalog',
          Icons.auto_stories_rounded,
          subtitle: '40 waste specimens across 4 classification categories',
          color: _playerTeal,
        ),
        LayoutBuilder(
          builder: (context, bounds) {
            final columns = bounds.maxWidth >= 900
                ? 4
                : bounds.maxWidth >= 500
                ? 2
                : 1;
            const gap = 12.0;
            final width = (bounds.maxWidth - gap * (columns - 1)) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final (label, art) in const [
                  (
                    'Biodegradable',
                    'assets/expedition/games/waste/category-biodegradable.jpg',
                  ),
                  (
                    'Recyclable',
                    'assets/expedition/games/waste/category-recyclable.jpg',
                  ),
                  (
                    'Residual',
                    'assets/expedition/games/waste/category-residual.jpg',
                  ),
                  (
                    'Special Waste',
                    'assets/expedition/games/waste/category-special.jpg',
                  ),
                ])
                  SizedBox(
                    width: width,
                    child: _PlayerPanelSurface(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AspectRatio(
                            aspectRatio: 16 / 9,
                            child: Image.asset(
                              art,
                              fit: BoxFit.cover,
                              excludeFromSemantics: true,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(10),
                            child: Text(
                              label,
                              style: const TextStyle(
                                fontFamily: 'Outfit',
                                fontWeight: FontWeight.w800,
                                color: _ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    ),
  );

  List<(String, String)> _campaignOverview(_PlayerProfile? data) {
    final records = data?.sections[_PlayerTab.progression];
    if (records == null) {
      return [
        for (final game in _ManagedGame.values) (game.nameOnMenu, '20 levels'),
      ];
    }
    return [
      for (final record in records)
        (
          record.title,
          '${record.fields['Levels completed']} of ${record.fields['Total levels']} cleared',
        ),
    ];
  }

  Widget _accountActivityWorkspace(
    _Player player,
    _PlayerProfile? data, {
    required bool connected,
  }) => _PlayerPanels(
    [
      _PlayerAnalyticsPanel(
        title: const _PlayerPanelTitle(
          'Account & verification',
          Icons.verified_user_outlined,
          subtitle: 'Identity, status, and copy actions',
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            _profileFacts([
              ('Account status', player.status.label),
              (
                'Email verification',
                player.verificationLabel(supabase: connected),
              ),
              ('Player ID', player.id),
            ]),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                OutlinedButton.icon(
                  onPressed: () =>
                      _copyPlayerText(context, player.id, 'Player ID'),
                  icon: const Icon(Icons.copy_outlined, size: 16),
                  label: const Text('Copy player ID'),
                ),
                if (player.email.isNotEmpty)
                  OutlinedButton.icon(
                    onPressed: () =>
                        _copyPlayerText(context, player.email, 'Email address'),
                    icon: const Icon(Icons.mail_outline, size: 16),
                    label: const Text('Copy email address'),
                  ),
              ],
            ),
            if (connected)
              const _AdminNotice(
                'Latest activity includes sign-ins and submitted gameplay.',
                inline: true,
              ),
          ],
        ),
      ),
      _PlayerAnalyticsPanel(
        title: const _PlayerPanelTitle(
          'Recorded activity timeline',
          Icons.history_rounded,
          subtitle: 'Registration, gameplay, and administrative actions',
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            if (player.registered case final date?)
              _playerAccountEvent(
                Icons.person_add_alt_1_outlined,
                'Registration recorded',
                '$date · UTC',
              ),
            if (player.lastActive case final date?)
              _playerAccountEvent(
                Icons.history_rounded,
                'Latest recorded activity',
                _playerDate(context, date),
              ),
            ..._pilotTimeline(data, limit: 5),
            if (connected &&
                data?.sections[_PlayerTab.accountActivity]?.isEmpty == true)
              const _AdminNotice(
                'No administrative actions recorded.',
                inline: true,
              )
            else
              ..._sectionRows(data),
          ],
        ),
      ),
    ],
    flex: const [3, 2],
    breakpoint: 860,
  );

  List<Widget> _recordTiles(List<_PlayerRecord> records) => [
    for (final record in records)
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _background,
          border: Border.all(color: _border),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Text(
              record.title,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: _adminRail,
              ),
            ),
            if (record.flagged)
              const Text(
                'Flagged for review',
                style: TextStyle(
                  color: Color(0xFF774B00),
                  fontWeight: FontWeight.w700,
                ),
              ),
            for (final entry in record.fields.entries)
              _info(entry.key, entry.value),
          ],
        ),
      ),
  ];

  Widget _profilePilotTrend(List<_PlayerRecord>? records) {
    final counts = <String, int>{};
    for (final record in records ?? const <_PlayerRecord>[]) {
      final date = _playerRecordDate(record);
      if (date == null || record.fields['Mode'] != 'Online quiz pilot') {
        continue;
      }
      counts.update(
        _dashboardDate(date),
        (count) => count + 1,
        ifAbsent: () => 1,
      );
    }
    final dates = counts.keys.toList()..sort();
    return _PlayerAnalyticsPanel(
      title: const _PlayerPanelTitle(
        'Pilot submission trend',
        Icons.show_chart_rounded,
        subtitle: 'Dated online quiz submissions in the returned record history · UTC',
      ),
      child: dates.isEmpty
          ? const _AdminNotice(
              'No dated pilot submissions are available.',
              inline: true,
            )
          : dates.length == 1
          ? Text('${counts[dates.single]} submitted on ${dates.single} UTC')
          : _DashboardPlot(
              key: ValueKey((dates.first, dates.last, dates.length)),
              chart: _DashboardChart.onlineQuizAttempts,
              points: [
                for (final date in dates)
                  (label: date, value: counts[date]!, comparison: null),
              ],
            ),
    );
  }

  List<Widget> _pilotTimeline(_PlayerProfile? data, {required int limit}) => [
    for (final record
        in (data?.sections[_PlayerTab.gameHistory] ?? const <_PlayerRecord>[])
            .where(
              (record) =>
                  record.fields['Mode'] == 'Online quiz pilot' &&
                  _playerRecordDate(record) != null,
            )
            .take(limit))
      _playerAccountEvent(
        Icons.quiz_rounded,
        'Online quiz submitted',
        _playerDate(context, _playerRecordDate(record)),
      ),
  ];

  Widget _playerAccountEvent(
    IconData icon,
    String label,
    String time,
  ) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      spacing: 12,
      children: [
        _PlayerEmblem(icon, _playerJade, size: 32),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(time, style: const TextStyle(color: _muted, fontSize: 12)),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _playerCampaignCards() => LayoutBuilder(
    builder: (context, bounds) {
      final columns = bounds.maxWidth >= 760 ? 3 : 1;
      const gap = 12.0;
      final width = (bounds.maxWidth - (columns - 1) * gap) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final game in _ManagedGame.values)
            SizedBox(
              width: width,
              child: _PlayerPanelSurface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(14),
                      ),
                      child: AspectRatio(
                        aspectRatio: columns == 3 ? 2 : 2.7,
                        child: Image.asset(
                          'assets/expedition/games/${game.name}.jpg',
                          fit: BoxFit.cover,
                          excludeFromSemantics: true,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(13),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 5,
                        children: [
                          Text(
                            game.nameOnMenu,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: game.color,
                            ),
                          ),
                          const Text(
                            '4 stages · 20 levels · 60 available stars',
                          ),
                          const Text(
                            'Campaign catalog · Progress unavailable',
                            style: TextStyle(color: _muted, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );

  Widget _profileFacts(List<(String, Object?)> facts) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = switch (constraints.maxWidth) {
          >= 725 => 3,
          >= 460 => 2,
          _ => 1,
        };
        const spacing = 10.0;
        final width =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final (label, value) in facts)
              Container(
                width: width,
                constraints: const BoxConstraints(minHeight: 66),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _background,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 5,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      value == null || value == ''
                          ? 'Unavailable'
                          : value.toString(),
                      style: const TextStyle(
                        color: _adminRail,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  List<Widget> _sectionRows(_PlayerProfile? data) {
    final records = widget.service == null
        ? _demoRecords(_tab)
        : data?.sections[_tab];
    if (records == null) {
      return [
        _AdminNotice(
          widget.service?.supabase == null
              ? 'Records for this section are unavailable.'
              : switch (_tab) {
                  _PlayerTab.progression =>
                    'Campaign progression is unavailable for this player.',
                  _PlayerTab.wallet => 'EcoCoin balance and transactions are stored on the player’s device.',
                  _PlayerTab.collection || _PlayerTab.equipment => 'Ownership and equipment are stored on the player’s device. The loadout supports bin skins, Catcher backgrounds, Maze themes, mascot outfits, avatars, avatar borders, profile banners and titles.',
                  _PlayerTab.achievements => 'The Hall of Honors catalog has 38 achievements. Player unlocks, rewards and featured honors have not been synchronized.',
                  _PlayerTab.dailyChallenges => 'Daily Challenge history and claims are device-local. Daily cycles use Asia/Manila.',
                  _PlayerTab.ecoArchive => 'Device discoveries and mastery are unavailable for this player.',
                  _ => 'Records for this section are unavailable.',
                },
          inline: true,
        ),
      ];
    }
    final visible = _flaggedOnly
        ? records.where((record) => record.flagged).toList()
        : records;
    if (visible.isEmpty) {
      return [
        Text(
          _flaggedOnly
              ? 'No suspicious sessions were returned.'
              : 'No records in this section.',
          style: const TextStyle(color: _muted),
        ),
      ];
    }
    return [
      for (final record in visible)
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _background,
            border: Border.all(color: _border),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Text(
                record.title,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: _adminRail,
                ),
              ),
              if (record.flagged)
                const Text(
                  'Flagged for review',
                  style: TextStyle(
                    color: Color(0xFF774B00),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              for (final entry in record.fields.entries)
                _info(entry.key, entry.value),
              if ((record.fields['Status'], record.fields['Action ID']) case (
                'Pending review',
                final String requestId,
              ))
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => _copyPlayerText(
                      context,
                      requestId,
                      'Correction request ID',
                    ),
                    child: const Text('Copy correction request ID'),
                  ),
                ),
            ],
          ),
        ),
    ];
  }

  List<_PlayerRecord>? _demoRecords(_PlayerTab tab) {
    return switch (tab) {
      _PlayerTab.gameHistory => _demoPlayerRecords(widget.demoSessions),
      _PlayerTab.performance => [
        (
          title: 'Demo performance',
          fields: {
            'Games Played': _player.gamesPlayed,
            'Best Score': _player.bestScore,
            'Streak': _player.streakDays == null
                ? null
                : '${_player.streakDays} days',
          },
          flagged: false,
        ),
      ],
      _PlayerTab.accountActivity => widget.demoActivity,
      _ => null,
    };
  }

  Widget _info(String label, Object? value) {
    final text = switch (value) {
      null => '—',
      List<Object?> entries => entries.join(', '),
      _ => value.toString(),
    };
    return _PlayerDetailLine(label: label, value: text);
  }

  Widget _card(Widget child) => _PlayerPanelSurface(
    child: Padding(padding: const EdgeInsets.all(16), child: child),
  );

  Future<void> _openAction(_Player player, _PlayerAction action) async {
    if (_submitting) return;
    if (action == _PlayerAction.reviewSessions) {
      setState(() {
        _tab = _PlayerTab.gameHistory;
        _flaggedOnly = true;
      });
      return;
    }
    final values = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => _PlayerActionDialog(action: action, player: player),
    );
    if (!mounted || values == null || _submitting) return;

    final service = widget.service;
    if (service == null) {
      final updated = switch (action) {
        _PlayerAction.editProfile => player.copyWith(
          name: values['fullName'],
          username: values['username'],
          email: values['email'],
        ),
        _PlayerAction.suspend => player.copyWith(
          status: _PlayerStatus.suspended,
        ),
        _PlayerAction.reactivate => player.copyWith(
          status: _PlayerStatus.active,
        ),
        _ => player,
      };
      setState(() {
        _player = updated;
        widget.demoActivity.insert(0, (
          title: action.label,
          fields: {
            'When': _playerDate(context, DateTime.now()),
            'Reason': ?values['reason'],
          },
          flagged: false,
        ));
      });
      widget.onChanged(updated);
      _notify('Demo player updated.');
      return;
    }

    final notifyRoster = widget.onChanged;
    final signature = jsonEncode([player.id, action.name, values]);
    final pending = _pendingOperation;
    final id = service.supabase == null
        ? null
        : pending?.signature == signature
        ? pending!.id
        : _adminOperationId();
    if (id != null) _pendingOperation = (signature: signature, id: id);
    setState(() => _submitting = true);
    final accepted = await service.submit(
      player.id,
      action,
      values,
      operationId: id,
    );
    if (accepted) notifyRoster(null);
    if (!mounted) return;
    setState(() {
      _submitting = false;
      if (accepted) {
        _pendingOperation = null;
        _player = player;
        _profile = service.profile(player.id);
      }
    });
    _notify(
      accepted
          ? switch (action) {
              _PlayerAction.recoverPassword =>
                'Password recovery request accepted.',
              _PlayerAction.requestCorrection =>
                'Correction request submitted for review.',
              _PlayerAction.reviewCorrection => 'Correction decision recorded.',
              _ => 'Player account updated.',
            }
          : 'The player service declined the request or could not be reached.',
    );
  }

  void _notify(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

class _PlayerActionDialog extends StatefulWidget {
  const _PlayerActionDialog({required this.action, required this.player});

  final _PlayerAction action;
  final _Player player;

  @override
  State<_PlayerActionDialog> createState() => _PlayerActionDialogState();
}

class _PlayerActionDialogState extends State<_PlayerActionDialog> {
  final _form = GlobalKey<FormState>();
  late final Map<String, String> _fields = switch (widget.action) {
    _PlayerAction.editProfile => {
      'fullName': widget.player.name,
      'username': widget.player.username,
      'email': widget.player.email,
    },
    _PlayerAction.requestCorrection => {'area': 'Scores'},
    _ => {},
  };

  @override
  Widget build(BuildContext context) {
    final action = widget.action;
    final editing = action == _PlayerAction.editProfile;
    final correction = action == _PlayerAction.requestCorrection;
    final recovery = action == _PlayerAction.recoverPassword;
    final review = action == _PlayerAction.reviewCorrection;
    return AlertDialog(
      title: Text(action.label),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                if (editing) ...[
                  _field('fullName', 'Full Name'),
                  _field('username', 'Username'),
                  _field('email', 'Email'),
                ] else if (recovery)
                  const Text(
                    'Send a password recovery request to the account service for this player.',
                  )
                else ...[
                  if (correction) ...[
                    const Text(
                      'Record the discrepancy and its evidence for review by another administrator.',
                    ),
                    DropdownButtonFormField<String>(
                      initialValue: _fields['area'],
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Correction area',
                      ),
                      items: [
                        for (final area in [
                          'Scores',
                          'XP',
                          'Stars',
                          'EcoCoins',
                          'Ownership',
                          'Progression',
                        ])
                          DropdownMenuItem(value: area, child: Text(area)),
                      ],
                      onChanged: (value) {
                        if (value != null) _fields['area'] = value;
                      },
                    ),
                    _field('reference', 'Ticket or evidence reference'),
                  ],
                  if (review) ...[
                    _field('requestId', 'Correction request ID'),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Decision'),
                      items: [
                        for (final decision in [
                          'Approved for authorized repair',
                          'Rejected',
                        ])
                          DropdownMenuItem(
                            value: decision,
                            child: Text(decision),
                          ),
                      ],
                      onChanged: (value) {
                        if (value != null) _fields['decision'] = value;
                      },
                      validator: (value) =>
                          value == null ? 'Select a decision.' : null,
                    ),
                  ],
                  _field('reason', 'Reason', multiline: true),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (_form.currentState!.validate()) {
              Navigator.of(context).pop(_fields);
            }
          },
          child: Text(
            editing
                ? 'Save changes'
                : correction
                ? 'Submit request'
                : 'Confirm',
          ),
        ),
      ],
    );
  }

  Widget _field(String name, String label, {bool multiline = false}) {
    return TextFormField(
      key: ValueKey('player-form-$name'),
      initialValue: _fields[name],
      keyboardType: name == 'email'
          ? TextInputType.emailAddress
          : multiline
          ? TextInputType.multiline
          : TextInputType.text,
      decoration: InputDecoration(labelText: label),
      minLines: multiline ? 2 : 1,
      maxLines: multiline ? 4 : 1,
      onChanged: (value) => _fields[name] = value.trim(),
      validator: (raw) {
        final value = raw?.trim() ?? '';
        if (value.isEmpty) return 'This field is required.';
        if (name == 'reason' && value.runes.length > 1000) {
          return 'Use 1,000 characters or fewer.';
        }
        if (name == 'reference' && value.runes.length > 200) {
          return 'Use 200 characters or fewer.';
        }
        if (name == 'requestId' &&
            !RegExp(r'^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$')
                .hasMatch(value)) {
          return 'Enter the correction request ID from Account Activity.';
        }
        if (name == 'email' &&
            !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value)) {
          return 'Enter a valid email address.';
        }
        return null;
      },
    );
  }
}

class _PlayerDetailLine extends StatelessWidget {
  const _PlayerDetailLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: _muted, fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(flex: 2, child: Text(value)),
      ],
    );
  }
}

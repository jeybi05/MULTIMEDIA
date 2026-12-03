import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../achievements/data/achievement_repository.dart';
import '../achievements/data/shared_achievement_repository.dart';
import '../achievements/hall_of_honors_flow.dart';
import '../achievements/models/achievement_models.dart';
import '../data/campaign_configuration.dart';
import '../data/lobby_repository.dart';
import '../data/mock_lobby_repository.dart';
import '../economy/eco_shop_screen.dart';
import '../economy/eco_store.dart';
import '../economy/daily_challenges.dart';
import '../economy/daily_screen.dart';
import '../economy/cosmetic_catalog.dart';
import '../economy/player_progression.dart';
import '../expedition/expedition_ui.dart';
import '../games/games_screen.dart';
import '../guide/data/archive_repository.dart';
import '../guide/eco_archive_flow.dart';
import '../guide/data/published_archive_content.dart';
import '../leaderboard/data/leaderboard_repository.dart';
import '../leaderboard/data/local_leaderboard_repository.dart';
import '../leaderboard/data/shared_leaderboard_repository.dart';
import '../expedition/supabase_auth_repository.dart';
import '../leaderboard/outpost_records_flow.dart';
import '../models/lobby_data.dart';
import '../navigation/lobby_navigation.dart';
import '../profile/data/profile_repository.dart';
import '../profile/player_record_flow.dart';
import '../settings/data/local_settings_repository.dart';
import '../settings/outpost_control_center_flow.dart';
import '../settings/services/settings_controller.dart';
import '../theme/game_theme.dart';
import '../ui/game_controls.dart';
import 'lobby_hud.dart';
import 'eco_home_dashboard.dart';
import 'mobile_announcements.dart';
import 'player_notifications_screen.dart';
import 'world_map.dart';

class LobbyScreen extends StatefulWidget {
  const LobbyScreen({required this.repository, this.initialData, super.key});

  final LobbyRepository repository;
  final LobbyData? initialData;

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> with WidgetsBindingObserver {
  late Future<LobbyData> _lobby = switch (widget.initialData) {
    final LobbyData data => Future.value(data),
    null => widget.repository.loadLobby(),
  };
  var _active = LobbyDestination.home;
  var _hasOpenedGames = false;
  var _hasOpenedGuide = false;
  var _hasOpenedLeaderboard = false;
  var _hasOpenedProfile = false;
  final _guideFlowKey = GlobalKey<EcoArchiveFlowState>();
  final _guideNavKey = GlobalKey<NavigatorState>();
  final _leaderboardFlowKey = GlobalKey<OutpostRecordsFlowState>();
  final _leaderboardNavKey = GlobalKey<NavigatorState>();
  final _profileFlowKey = GlobalKey<PlayerRecordFlowState>();
  final _profileNavKey = GlobalKey<NavigatorState>();
  late EcoArchiveRepository _archiveRepository = _buildArchiveRepository();
  late LeaderboardRepository _leaderboardRepository =
      _buildLeaderboardRepository();
  late ProfileRepository _profileRepository = _buildProfileRepository();
  late AchievementRepository _achievementRepository =
      _buildAchievementRepository();
  AchievementSnapshot? _achievements;
  bool _celebrating = false;
  bool _dailyReward = false;
  Timer? _dailyReset;
  Timer? _operationsRefresh;
  String? _maintenanceNotice;

  Future<void> _checkOperations() async {
    final client = mobileSupabase;
    if (client == null) return;
    try {
      final status = await client.rpc('ecosort_operations_status').timeout(const Duration(seconds: 8));
      if (!mounted || status is! Map || status['maintenance'] is! bool) return;
      final notice = status['maintenance'] == true
          ? status['message'] as String? ?? 'EcoSort is temporarily undergoing maintenance.'
          : null;
      if (notice != _maintenanceNotice) setState(() => _maintenanceNotice = notice);
    } on Exception {
      // Keep the last confirmed status until the next refresh.
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_checkOperations());
      unawaited(_refreshLevelPresentation());
    }
  }

  bool _refreshingLevelPresentation = false;

  Future<void> _refreshLevelPresentation() async {
    final repo = widget.repository;
    if (repo is! MockLobbyRepository || _refreshingLevelPresentation) return;
    _refreshingLevelPresentation = true;
    try {
      final presentation = await loadCampaignPresentation();
      if (!mounted ||
          !identical(repo, widget.repository) ||
          presentation == null) {
        return;
      }
      if (repo.replaceLevelPresentation(
        presentation.levels,
        modes: presentation.modeAvailability,
      )) {
        setState(() {
          _lobby = repo.loadLobby();
        });
      }
    } finally {
      _refreshingLevelPresentation = false;
    }
  }

  EcoStore? get _ecoStore {
    final repo = widget.repository;
    final progress = repo is MockLobbyRepository ? repo.sortingProgress : null;
    return progress?.rewards == null ? null : EcoStore(progress!);
  }

  Future<void> _openEco(
    EcoPage page,
    LobbyData data, {
    EquipmentSlot? category,
  }) async {
    final store = _ecoStore;
    if (store == null) return;
    await openEcoPage(context, page, store, data.player, category: category);
    if (mounted) await _reloadLobby();
  }

  Future<void> _refreshDaily() async {
    final store = _ecoStore;
    if (store == null) return;
    try {
      final service = DailyService(store.progress);
      final board = await service.preview();
      if (!mounted) return;
      if (_dailyReward != board.hasReward) {
        setState(() => _dailyReward = board.hasReward);
      }
      _dailyReset?.cancel();
      _dailyReset = Timer(
        board.reset.difference(service.now()) +
            const Duration(seconds: 1),
        _refreshDaily,
      );
    } catch (_) {
      // Daily Challenge can retry directly if storage is temporarily unavailable.
    }
  }

  Future<void> _openDaily(LobbyData data, LobbyNavigation navigation) async {
    final store = _ecoStore;
    if (store == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/eco/daily'),
        builder: (dailyContext) => DailyScreen(
          service: DailyService(store.progress),
          play: (mode) {
            Navigator.pop(dailyContext);
            navigation.openStation(data.mode(mode));
          },
        ),
      ),
    );
    if (!mounted) return;
    await _reloadLobby();
    await _celebrateLevel();
  }

  Future<void> _celebrateLevel() async {
    final repo = widget.repository;
    final progress = repo is MockLobbyRepository ? repo.sortingProgress : null;
    final policy = progress?.rewards;
    if (_celebrating ||
        progress == null ||
        policy == null ||
        !mounted ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    _celebrating = true;
    try {
      LevelCelebration? earned;
      await progress.changeEconomy((account, receipts) {
        earned = policy.takeCelebration(account, receipts);
      });
      final gain = earned;
      if (!mounted || gain == null) return;
      final rankNames = (await progress.readEconomy())?.rankNames ?? const <int, String>{};
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => Dialog(
          backgroundColor: Colors.transparent,
          child: SingleChildScrollView(
            child: ExpeditionPanel(
              children: [
                ExplorerMascot(
                  height: 135,
                  cosmetic: equippedCosmetic(
                    repo is MockLobbyRepository
                        ? (widget.initialData?.economy)
                        : null,
                    EquipmentSlot.mascotOutfit,
                  ),
                ),
                ExpeditionHeading(
                  'Level ',
                  'Up!',
                  'Level ${gain.previous} → ${gain.current} · ${rankForLevel(gain.current, names: rankNames)}',
                ),
                const SizedBox(height: 12),
                if (gain.coins > 0 && progress.ecoPlayer == null)
                  Center(
                    child: Text(
                      '+${gain.coins} EcoCoins',
                      style: GameType.text(17, color: GameColors.gold),
                    ),
                  ),
                for (final reward in gain.rewards)
                  Center(child: Text(reward, textAlign: TextAlign.center)),
                const SizedBox(height: 12),
                ExpeditionButton(
                  'Continue',
                  onPressed: () => Navigator.pop(dialogContext),
                ),
                if (gain.rewards.isNotEmpty)
                  ExpeditionLink(
                    'View Collection',
                    onPressed: () async {
                      Navigator.pop(dialogContext);
                      final data = await _lobby;
                      if (mounted) await _openEco(EcoPage.collection, data);
                    },
                  ),
              ],
            ),
          ),
        ),
      );
    } catch (_) {
      // A failed write leaves the celebration pending for the next safe route.
    } finally {
      _celebrating = false;
    }
  }

  @override
  void initState() {
    super.initState();
    if (mobileSupabase != null) {
      WidgetsBinding.instance.addObserver(this);
      unawaited(_checkOperations());
      unawaited(_refreshLevelPresentation());
      _operationsRefresh = Timer.periodic(const Duration(minutes: 1), (_) {
        unawaited(_checkOperations());
        unawaited(_refreshLevelPresentation());
      });
    }
    unawaited(_refreshAchievements(notifyNew: false));
    unawaited(_refreshDaily());
  }

  @override
  void dispose() {
    _dailyReset?.cancel();
    _operationsRefresh?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  EcoArchiveRepository _buildArchiveRepository() {
    final repo = widget.repository;
    return LocalEcoArchiveRepository(
      progress: repo is MockLobbyRepository ? repo.sortingProgress : null,
      isDemoProfile: repo is MockLobbyRepository ? !repo.newPlayer : true,
    );
  }

  LeaderboardRepository _buildLeaderboardRepository() {
    final repo = widget.repository;
    if (mobileSupabase case final client?) {
      return SharedLeaderboardRepository(client, () async => (await _lobby).player,
        accountId: repo is MockLobbyRepository ? repo.sortingProgress?.ecoPlayer : null,
      );
    }
    return LocalLeaderboardRepository(
      playerProvider: () async => (await _lobby).player,
      progress: repo is MockLobbyRepository ? repo.sortingProgress : null,
    );
  }

  ProfileRepository _buildProfileRepository() {
    final repo = widget.repository;
    return LocalProfileRepository(
      lobbyRepository: repo,
      client: mobileSupabase,
      archiveRepository: _archiveRepository,
      progress: repo is MockLobbyRepository ? repo.sortingProgress : null,
    );
  }

  AchievementRepository _buildAchievementRepository() {
    final repo = widget.repository;
    final progress = repo is MockLobbyRepository ? repo.sortingProgress : null;
    if (progress?.ecoPlayer != null) return SharedAchievementRepository(progress!);
    return LocalAchievementRepository(
      lobbyRepository: repo,
      archiveRepository: _archiveRepository,
      progress: progress,
    );
  }

  Future<void> _refreshAchievements({bool notifyNew = true}) async {
    try {
      final snap = await _achievementRepository.loadAchievements();
      if (!mounted) return;
      final prevNew = _achievements?.newlyUnlockedIds ?? const <String>[];
      setState(() => _achievements = snap);
      final notifyAchievements =
          SettingsScope.maybeOf(context)
              ?.state
              .achievementNotificationsEnabled ??
          true;
      if (notifyNew &&
          notifyAchievements &&
          snap.newlyUnlockedIds.isNotEmpty &&
          snap.newlyUnlockedIds.any((id) => !prevNew.contains(id))) {
        final data = await _lobby;
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: GameColors.surface,
            content: Text(
              'Honor unlocked! (${snap.newlyUnlockedIds.length} new)',
              style: GameType.text(13.5, weight: 740),
            ),
            action: SnackBarAction(
              label: 'View',
              textColor: GameColors.gold,
              onPressed: () => _openHonors(data),
            ),
          ),
        );
      }
    } catch (_) {}
  }

  void _openSettings() {
    final repo = widget.repository;
    final progress = repo is MockLobbyRepository ? repo.sortingProgress : null;
    final controller = SettingsScope.maybeOf(context);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/outpost-control-center'),
        builder: (_) => OutpostControlCenterFlow(
          storage: const AndroidSettingsStorage(),
          progress: progress,
          controller: controller,
        ),
      ),
    );
  }

  Widget? _notificationButton() {
    final repo = widget.repository;
    final player = repo is MockLobbyRepository ? repo.sortingProgress?.ecoPlayer : null;
    final client = mobileSupabase;
    if (client == null || player == null || client.auth.currentUser?.id != player) return null;
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: PlayerNotificationButton(
        key: ValueKey(player),
        client: client,
        playerId: player,
      ),
    );
  }

  void _openHonors(LobbyData data) {
    final navigation = LobbyNavigation(
      context,
      data,
      repository: widget.repository,
      reloadLobby: _reloadLobby,
      onCampaignClosed: _celebrateLevel,
    );
    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            settings: const RouteSettings(name: '/hall-of-honors'),
            builder: (_) => HallOfHonorsFlow(
              repository: _achievementRepository,
              player: data.player,
              modes: data.modes,
              onOpenStation: navigation.openStation,
              onOpenGames: () => _select(LobbyDestination.games, navigation),
              onOpenGuide: () => _select(LobbyDestination.guide, navigation),
              onOpenCollection: _ecoStore == null
                  ? null
                  : () => _openEco(EcoPage.collection, data),
              mascotOutfit: equippedCosmetic(
                data.economy,
                EquipmentSlot.mascotOutfit,
              ),
              onChanged: () =>
                  unawaited(_refreshAchievements(notifyNew: false)),
            ),
          ),
        )
        .then((_) {
          if (mounted && _ecoStore != null) unawaited(_reloadLobby());
        });
  }

  @override
  void didUpdateWidget(covariant LobbyScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository) {
      _lobby = widget.repository.loadLobby();
      _archiveRepository = _buildArchiveRepository();
      _leaderboardRepository = _buildLeaderboardRepository();
      _profileRepository = _buildProfileRepository();
      _achievementRepository = _buildAchievementRepository();
      unawaited(_refreshAchievements(notifyNew: false));
      unawaited(_refreshDaily());
    } else if (widget.initialData case final data?
        when data != oldWidget.initialData) {
      _lobby = Future.value(data);
      _leaderboardFlowKey.currentState?.refresh();
      _profileFlowKey.currentState?.refresh();
      if (_ecoStore?.shared == true) {
        unawaited(_refreshAchievements());
        unawaited(_refreshDaily());
      }
    }
  }

  Future<LobbyData> _reloadLobby() {
    final snapshot = widget.repository.loadLobby();
    setState(() {
      _lobby = snapshot;
    });
    _guideFlowKey.currentState?.refresh();
    _leaderboardFlowKey.currentState?.refresh();
    _profileFlowKey.currentState?.refresh();
    unawaited(_refreshAchievements(notifyNew: true));
    unawaited(_refreshDaily());
    return snapshot;
  }

  void _select(LobbyDestination destination, LobbyNavigation navigation) {
    if (destination == _active) {
      if (destination == LobbyDestination.guide) {
        _guideNavKey.currentState?.popUntil((route) => route.isFirst);
      } else if (destination == LobbyDestination.leaderboard) {
        _leaderboardNavKey.currentState?.popUntil((route) => route.isFirst);
      } else if (destination == LobbyDestination.profile) {
        _profileNavKey.currentState?.popUntil((route) => route.isFirst);
      }
      return;
    }
    switch (destination) {
      case LobbyDestination.home:
        setState(() => _active = LobbyDestination.home);
      case LobbyDestination.games:
        setState(() {
          _active = LobbyDestination.games;
          _hasOpenedGames = true;
        });
      case LobbyDestination.guide:
        setState(() {
          _active = LobbyDestination.guide;
          _hasOpenedGuide = true;
        });
        _guideFlowKey.currentState?.refresh();
      case LobbyDestination.leaderboard:
        setState(() {
          _active = LobbyDestination.leaderboard;
          _hasOpenedLeaderboard = true;
        });
        _leaderboardFlowKey.currentState?.refresh();
      case LobbyDestination.profile:
        setState(() {
          _active = LobbyDestination.profile;
          _hasOpenedProfile = true;
        });
        _profileFlowKey.currentState?.refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final atHome = _active == LobbyDestination.home;
    return PopScope(
      canPop: atHome,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_active == LobbyDestination.guide &&
            (_guideFlowKey.currentState?.maybePop() ?? false)) {
          return;
        }
        if (_active == LobbyDestination.leaderboard &&
            (_leaderboardFlowKey.currentState?.maybePop() ?? false)) {
          return;
        }
        if (_active == LobbyDestination.profile &&
            (_profileFlowKey.currentState?.maybePop() ?? false)) {
          return;
        }
        if (!atHome) setState(() => _active = LobbyDestination.home);
      },
      child: Scaffold(
        backgroundColor: _ecoStore == null ? null : const Color(0xff06242b),
        body: Stack(
          fit: StackFit.expand,
          children: [
            if (atHome && _ecoStore != null)
              const Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 520,
                child: EcoHomeScenery(),
              ),
            Offstage(
              offstage: !atHome || _ecoStore != null,
              child: TickerMode(
                enabled: atHome,
                child: const RepaintBoundary(child: TideglassArtwork()),
              ),
            ),
            SafeArea(
              child: FutureBuilder<LobbyData>(
                future: _lobby,
                initialData: widget.initialData,
                builder: (context, snapshot) {
                  final data = snapshot.data;
                  if (data == null) {
                    return Center(
                      child: DecoratedBox(
                        decoration: gamePanel(),
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: snapshot.hasError
                              ? Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'The outpost could not load.',
                                      style: GameType.text(15),
                                    ),
                                    const SizedBox(height: 10),
                                    GameAction(
                                      'Try again',
                                      onPressed: _reloadLobby,
                                    ),
                                  ],
                                )
                              : const CircularProgressIndicator(
                                  semanticsLabel: 'Loading the EcoSort outpost',
                                ),
                        ),
                      ),
                    );
                  }

                  final navigation = LobbyNavigation(
                    context,
                    data,
                    repository: widget.repository,
                    reloadLobby: _reloadLobby,
                    onCampaignClosed: _celebrateLevel,
                    maintenanceNotice: () => _maintenanceNotice,
                  );
                  return Column(
                    children: [
                      ?_notificationButton(),
                      if (_maintenanceNotice case final notice?)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          child: Card(child: ListTile(
                            dense: true,
                            leading: const Icon(Icons.build_circle_outlined),
                            title: const Text('Maintenance'),
                            subtitle: Text(notice, maxLines: 3, overflow: TextOverflow.ellipsis),
                          )),
                        ),
                      Expanded(
                        child: IndexedStack(
                          index: switch (_active) {
                            LobbyDestination.home => 0,
                            LobbyDestination.games => 1,
                            LobbyDestination.guide => 2,
                            LobbyDestination.leaderboard => 3,
                            LobbyDestination.profile => 4,
                          },
                          sizing: StackFit.expand,
                          children: [
                            TickerMode(
                              enabled: atHome,
                              child: data.economy != null
                                  ? EcoHomeDashboard(
                                      data: data,
                                      notices: _homeNotices(atHome),
                                      onProfile: () => _select(
                                        LobbyDestination.profile,
                                        navigation,
                                      ),
                                      onHonors: () => _openHonors(data),
                                      onSettings: _openSettings,
                                      onProgress: navigation.openProgress,
                                      onWallet: () =>
                                          _openEco(EcoPage.wallet, data),
                                      onShop: () =>
                                          _openEco(EcoPage.shop, data),
                                      onDaily: () =>
                                          _openDaily(data, navigation),
                                      onCollection: () =>
                                          _openEco(EcoPage.collection, data),
                                      onWardrobe: () => _openEco(
                                        EcoPage.collection,
                                        data,
                                        category: EquipmentSlot.mascotOutfit,
                                      ),
                                      onStation: navigation.openStation,
                                      onContinue: navigation.openPlay,
                                      dailyReward:
                                          _dailyReward &&
                                          (SettingsScope.maybeOf(context)
                                                  ?.state
                                                  .rewardNotificationsEnabled ??
                                              true),
                                      newGear:
                                          data.economy!.owned.keys.any(
                                            (id) => !data.economy!.seenItems
                                                .contains(id),
                                          ) &&
                                          (SettingsScope.maybeOf(context)
                                                  ?.state
                                                  .rewardNotificationsEnabled ??
                                              true),
                                    )
                                  : _LobbyComposition(
                                      data: data,
                                      notices: _homeNotices(atHome),
                                      navigation: navigation,
                                      honorsBadgeCount:
                                          (SettingsScope.maybeOf(context)
                                                  ?.state
                                                  .rewardNotificationsEnabled ??
                                              true)
                                          ? (_achievements?.badgeCount ?? 0)
                                          : 0,
                                      onOpenHonors: () => _openHonors(data),
                                      onOpenSettings: _openSettings,
                                      onOpenEco: _ecoStore == null
                                          ? null
                                          : (page) => _openEco(page, data),
                                      onOpenProfile: () => _select(
                                        LobbyDestination.profile,
                                        navigation,
                                      ),
                                    ),
                            ),
                            if (_hasOpenedGames)
                              TickerMode(
                                enabled: _active == LobbyDestination.games,
                                child: GamesScreen(
                                  data: data,
                                  onPlay: navigation.openPlay,
                                ),
                              )
                            else
                              const SizedBox.shrink(),
                            if (_hasOpenedGuide)
                              TickerMode(
                                enabled: _active == LobbyDestination.guide,
                                child: EcoArchiveFlow(
                                  key: _guideFlowKey,
                                  navigatorKey: _guideNavKey,
                                  repository: _archiveRepository,
                                  loadPublishedContent:
                                      loadPublishedArchiveContent,
                                ),
                              )
                            else
                              const SizedBox.shrink(),
                            if (_hasOpenedLeaderboard)
                              TickerMode(
                                enabled:
                                    _active == LobbyDestination.leaderboard,
                                child: OutpostRecordsFlow(
                                  key: _leaderboardFlowKey,
                                  navigatorKey: _leaderboardNavKey,
                                  repository: _leaderboardRepository,
                                ),
                              )
                            else
                              const SizedBox.shrink(),
                            if (_hasOpenedProfile)
                              TickerMode(
                                enabled: _active == LobbyDestination.profile,
                                child: PlayerRecordFlow(
                                  key: _profileFlowKey,
                                  navigatorKey: _profileNavKey,
                                  repository: _profileRepository,
                                  achievementSnapshot: _achievements,
                                  onOpenHonors: () => _openHonors(data),
                                  onOpenSettings: _openSettings,
                                  onOpenCollection: _ecoStore == null
                                      ? null
                                      : () =>
                                            _openEco(EcoPage.collection, data),
                                  onOpenWallet: _ecoStore == null
                                      ? null
                                      : () => _openEco(EcoPage.wallet, data),
                                  onProfileUpdated: _reloadLobby,
                                  onPlayRecommendation: navigation.openPlay,
                                  onOpenStation: navigation.openStation,
                                  onOpenGames: () => _select(
                                    LobbyDestination.games,
                                    navigation,
                                  ),
                                  onOpenGuide: () => _select(
                                    LobbyDestination.guide,
                                    navigation,
                                  ),
                                ),
                              )
                            else
                              const SizedBox.shrink(),
                          ],
                        ),
                      ),
                      OutpostNavigation(
                        active: _active,
                        cinematic: data.economy != null,
                        onSelect: (destination) =>
                            _select(destination, navigation),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget? _homeNotices(bool active) => switch (mobileSupabase) {
  final client? => MobileAnnouncements(client: client, active: active),
  null => null,
};

class _LobbyComposition extends StatelessWidget {
  const _LobbyComposition({
    required this.data,
    required this.navigation,
    required this.onOpenProfile,
    required this.onOpenHonors,
    required this.honorsBadgeCount,
    this.onOpenSettings,
    this.onOpenEco,
    this.notices,
  });

  final LobbyData data;
  final LobbyNavigation navigation;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenHonors;
  final int honorsBadgeCount;
  final VoidCallback? onOpenSettings;
  final ValueChanged<EcoPage>? onOpenEco;
  final Widget? notices;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
      final minimumHeight = textScale > 1.4 ? 468.0 : 443.0;
      final composition = SizedBox(
        height: math.max(constraints.maxHeight, minimumHeight),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(13, 10, 13, 0),
              child: LobbyHud(
                data: data,
                onProfile: onOpenProfile,
                onProgress: navigation.openProgress,
                onHonors: onOpenHonors,
                onSettings: onOpenSettings,
                honorsBadgeCount: honorsBadgeCount,
              ),
            ),
            ?notices,
            Expanded(
              child: WorldMap(data: data, onSelect: navigation.openStation),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(13, 0, 13, 8),
              child: ContinueCard(data: data, onPlay: navigation.openPlay),
            ),
            if (onOpenEco case final open?)
              Wrap(
                spacing: 5,
                children: [
                  TextButton(
                    onPressed: () => open(EcoPage.shop),
                    child: const Text('Eco Shop'),
                  ),
                  TextButton(
                    onPressed: () => open(EcoPage.collection),
                    child: const Text('Collection'),
                  ),
                  TextButton(
                    onPressed: () => open(EcoPage.wallet),
                    child: const Text('EcoCoins'),
                  ),
                ],
              ),
          ],
        ),
      );
      if (constraints.maxHeight >= minimumHeight) return composition;
      return SingleChildScrollView(child: composition);
    },
  );
}

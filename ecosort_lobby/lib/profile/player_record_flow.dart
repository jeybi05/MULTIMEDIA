import 'dart:async';

import 'package:flutter/material.dart';

import '../achievements/models/achievement_models.dart';
import '../data/local_sorting_progress.dart';
import '../expedition/account_management.dart';
import '../expedition/expedition_scope.dart';
import '../models/lobby_data.dart';
import '../theme/game_theme.dart';
import '../ui/game_controls.dart';
import 'data/profile_repository.dart';
import 'models/profile_models.dart';
import 'screens/career_progression_screen.dart';
import 'screens/edit_profile_screen.dart';
import 'screens/game_history_screen.dart';
import 'screens/history_detail_screen.dart';
import 'screens/learning_insights_screen.dart';
import 'screens/performance_analytics_screen.dart';
import 'screens/personal_records_screen.dart';
import 'screens/profile_hq_screen.dart';
import 'screens/station_mastery_screen.dart';

class PlayerRecordFlow extends StatefulWidget {
  const PlayerRecordFlow({
    required this.repository,
    required this.onProfileUpdated,
    required this.onPlayRecommendation,
    required this.onOpenStation,
    required this.onOpenGames,
    required this.onOpenGuide,
    this.achievementSnapshot,
    this.onOpenHonors,
    this.onOpenSettings,
    this.onOpenCollection,
    this.onOpenWallet,
    this.progress,
    this.navigatorKey,
    super.key,
  });

  final ProfileRepository repository;
  final Future<void> Function() onProfileUpdated;
  final ValueChanged<PlayRecommendation> onPlayRecommendation;
  final ValueChanged<ModeProgress> onOpenStation;
  final VoidCallback onOpenGames;
  final VoidCallback onOpenGuide;
  final AchievementSnapshot? achievementSnapshot;
  final VoidCallback? onOpenHonors;
  final VoidCallback? onOpenSettings;
  final VoidCallback? onOpenCollection, onOpenWallet;
  final LocalSortingProgress? progress;
  final GlobalKey<NavigatorState>? navigatorKey;

  @override
  State<PlayerRecordFlow> createState() => PlayerRecordFlowState();
}

class PlayerRecordFlowState extends State<PlayerRecordFlow> {
  Future<void> _saveIdentity(String name, String avatarId) async {
    await widget.repository.updateProfile(
      displayName: name,
      avatarId: avatarId,
    );
    await widget.onProfileUpdated();
    await refresh();
  }

  late final GlobalKey<NavigatorState> _navKey =
      widget.navigatorKey ?? GlobalKey<NavigatorState>();
  final ValueNotifier<ProfileSnapshot?> _snapshot = ValueNotifier(null);
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(refresh());
  }

  @override
  void dispose() {
    _snapshot.dispose();
    super.dispose();
  }

  Future<void> refresh() async {
    try {
      final loaded = await widget.repository.loadProfile();
      if (!mounted) return;
      _error = null;
      _snapshot.value = loaded;
    } catch (_) {
      if (!mounted) return;
      _error = 'Player Record could not load.';
      setState(() {});
    }
  }

  bool maybePop() {
    if (_navKey.currentState?.canPop() == true) {
      _navKey.currentState!.pop();
      return true;
    }
    return false;
  }

  void openHistory({GameMode? mode}) {
    _push(
      'history',
      (snap) => GameHistoryScreen(
        history: snap.history,
        initialMode: mode,
        onExploreGames: widget.onOpenGames,
        onInspectEntry: (entry) => openHistoryDetail(entry),
      ),
    );
  }

  void openHistoryDetail(GameHistoryEntry entry) {
    _push(
      'history-${entry.sessionId}',
      (snap) => HistoryDetailScreen(
        entry: entry,
        lobby: snap.lobby,
        onReplayLevel: widget.onPlayRecommendation,
      ),
    );
  }

  void openCareer() {
    _push(
      'career',
      (snap) => CareerProgressionScreen(
        lobby: snap.lobby,
        onOpenStation: widget.onOpenStation,
      ),
    );
  }

  void _push(String name, Widget Function(ProfileSnapshot snap) builder) {
    _navKey.currentState?.push(
      MaterialPageRoute<void>(
        settings: RouteSettings(name: '/profile/$name'),
        builder: (_) => ValueListenableBuilder<ProfileSnapshot?>(
          valueListenable: _snapshot,
          builder: (context, snap, _) {
            if (snap == null) {
              return const Scaffold(
                backgroundColor: GameColors.deep,
                body: Center(child: CircularProgressIndicator()),
              );
            }
            return builder(snap);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ProfileSnapshot?>(
      valueListenable: _snapshot,
      builder: (context, snap, _) {
        if (snap == null) {
          return Center(
            child: _error != null
                ? Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, style: GameType.text(15)),
                        const SizedBox(height: 10),
                        GameAction('Try Again', onPressed: refresh),
                      ],
                    ),
                  )
                : const CircularProgressIndicator(
                    semanticsLabel: 'Loading Player Record',
                  ),
          );
        }

        return Navigator(
          key: _navKey,
          onGenerateRoute: (_) => MaterialPageRoute<void>(
            settings: const RouteSettings(name: '/profile/hq'),
            builder: (_) => ValueListenableBuilder<ProfileSnapshot?>(
              valueListenable: _snapshot,
              builder: (context, live, _) {
                final current = live ?? snap;
                return Scaffold(
                  backgroundColor: GameColors.deep,
                  body: ProfileHqScreen(
                    snapshot: current,
                    achievementSnapshot: widget.achievementSnapshot,
                    onOpenHonors: widget.onOpenHonors,
                    onOpenSettings: widget.onOpenSettings,
                    onOpenCollection: widget.onOpenCollection,
                    onOpenWallet: widget.onOpenWallet,
                    onOpenAccount: ExpeditionScope.maybeOf(context) == null
                        ? null
                        : () => openExpeditionAccount(
                            context,
                            current.lobby,
                            _saveIdentity,
                          ),
                    onRefresh: refresh,
                    onEditProfile: () => _push(
                      'edit',
                      (s) => EditProfileScreen(
                        initialName: s.lobby.player.displayName,
                        initialAvatarId: s.lobby.player.avatarId,
                        avatars: profileAvatarOptions(s.lobby.economy),
                        onSave: _saveIdentity,
                      ),
                    ),
                    onOpenCareer: openCareer,
                    onOpenAnalytics: () => _push(
                      'analytics',
                      (s) => PerformanceAnalyticsScreen(
                        history: s.history,
                        recommendations: s.recommendations,
                        onOpenEcoArchive: widget.onOpenGuide,
                      ),
                    ),
                    onOpenMastery: () => _push(
                      'mastery',
                      (s) => StationMasteryScreen(
                        snapshot: s,
                        onOpenCampaign: widget.onOpenStation,
                        onOpenModeHistory: (mode) => openHistory(mode: mode),
                      ),
                    ),
                    onOpenHistory: () => openHistory(),
                    onOpenRecords: () => _push(
                      'records',
                      (s) => PersonalRecordsScreen(
                        records: s.records,
                        error: s.recordsError,
                        onRefresh: refresh,
                        onInspectEntry: openHistoryDetail,
                      ),
                    ),
                    onOpenInsights: () => _push(
                      'insights',
                      (s) => LearningInsightsScreen(
                        snapshot: s,
                        onOpenEcoArchive: widget.onOpenGuide,
                      ),
                    ),
                    onInspectHistory: openHistoryDetail,
                    onPlayRecommended: widget.onPlayRecommendation,
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';

import '../../theme/game_theme.dart';
import 'data/leaderboard_repository.dart';
import 'models/leaderboard_models.dart';
import 'screens/competitor_detail_screen.dart';
import 'screens/leaderboard_screen.dart';
import 'screens/personal_ranking_screen.dart';
import 'screens/ranking_rules_screen.dart';

class OutpostRecordsFlow extends StatefulWidget {
  const OutpostRecordsFlow({
    required this.repository,
    this.navigatorKey,
    super.key,
  });

  final LeaderboardRepository repository;
  final GlobalKey<NavigatorState>? navigatorKey;

  @override
  State<OutpostRecordsFlow> createState() => OutpostRecordsFlowState();
}

class OutpostRecordsFlowState extends State<OutpostRecordsFlow> {
  late final GlobalKey<NavigatorState> _navKey =
      widget.navigatorKey ?? GlobalKey<NavigatorState>();
  final ValueNotifier<LeaderboardSnapshot?> _snapshot = ValueNotifier(null);
  LeaderboardQuery _query = const LeaderboardQuery();
  bool _loading = true;
  String? _error;
  int _requestToken = 0;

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
    final token = ++_requestToken;
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final loaded = await widget.repository.loadLeaderboard(_query);
      if (!mounted || token != _requestToken) return;
      _snapshot.value = loaded;
      setState(() {
        _loading = false;
        _error = null;
      });
    } catch (_) {
      if (!mounted || token != _requestToken) return;
      setState(() {
        _loading = false;
        _error = 'Outpost Records could not be loaded. Pull or tap Retry.';
      });
    }
  }

  void _updateQuery(LeaderboardQuery next) {
    if (next == _query) return;
    _query = next;
    unawaited(refresh());
  }

  bool maybePop() {
    if (_navKey.currentState?.canPop() == true) {
      _navKey.currentState!.pop();
      return true;
    }
    return false;
  }

  void _push(String name, Widget page) {
    _navKey.currentState?.push(
      MaterialPageRoute<void>(
        settings: RouteSettings(name: '/leaderboard/$name'),
        builder: (_) => page,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Navigator(
      key: _navKey,
      onGenerateRoute: (_) => MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/leaderboard/records'),
        builder: (_) => ValueListenableBuilder<LeaderboardSnapshot?>(
          valueListenable: _snapshot,
          builder: (context, snap, _) => Scaffold(
            backgroundColor: GameColors.deep,
            body: LeaderboardScreen(
              snapshot: snap,
              loading: _loading,
              query: _query,
              errorMessage: _error,
              onQueryChanged: _updateQuery,
              onRefresh: refresh,
              onOpenRules: () => _push('rules', const RankingRulesScreen()),
              onOpenPersonalDetails: () {
                if (snap == null) return;
                _push(
                  'personal',
                  PersonalRankingScreen(
                    personal: snap.personal,
                    availability: snap.availability,
                  ),
                );
              },
              onSelectCompetitor: (entry) => _push(
                'competitor-${entry.publicPlayerId}',
                CompetitorDetailScreen(
                  entry: entry,
                  mode: _query.mode,
                  period: _query.period,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

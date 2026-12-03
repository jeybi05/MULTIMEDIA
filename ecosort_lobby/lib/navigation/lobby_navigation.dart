import 'package:flutter/material.dart';

import '../data/lobby_repository.dart';
import '../data/published_waste_catalog.dart';
import '../economy/cosmetic_catalog.dart';
import '../expedition/supabase_auth_repository.dart';
import '../maze/maze_campaign.dart';
import '../maze/maze_game.dart';
import '../maze/maze_result.dart';
import '../maze/maze_result_screen.dart';
import '../maze/maze_tutorial.dart';
import '../models/level_definition.dart';
import '../models/lobby_data.dart';
import '../models/sorting_result.dart';
import '../quiz/quiz_campaign.dart';
import '../quiz/quiz_game.dart';
import '../quiz/quiz_report.dart';
import '../quiz/quiz_session.dart';
import '../quiz/quiz_tutorial.dart';
import '../theme/game_theme.dart';
import '../ui/game_controls.dart';
import '../ui/game_glyph.dart';
import '../ui/outpost_style.dart';
import '../waste_catcher/campaign_screen.dart';
import '../waste_catcher/gameplay/sorting_game_screen.dart';
import '../waste_catcher/gameplay/sorting_overlays.dart';
import '../waste_catcher/tutorial/tutorial_screen.dart';

enum LobbyDestination {
  home('Home', Glyph.home),
  games('Games', Glyph.games),
  guide('Guide', Glyph.guide),
  leaderboard('Leaderboard', Glyph.podium),
  profile('Profile', Glyph.profile);

  const LobbyDestination(this.label, this.glyph);

  final String label;
  final Glyph glyph;
}

class OutpostNavigation extends StatelessWidget {
  const OutpostNavigation({
    required this.active,
    required this.onSelect,
    this.cinematic = false,
    super.key,
  });

  final LobbyDestination active;
  final ValueChanged<LobbyDestination> onSelect;
  final bool cinematic;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(9, 2, 9, 5),
    child: DecoratedBox(
      decoration: outpostGlass(
        context,
        radius: cinematic ? 24 : 19,
        edge: cinematic ? const Color(0xff71efec) : OutpostColors.metal,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 3, 4, 2),
        child: Row(
          children: [
            for (final tab in LobbyDestination.values)
              Expanded(
                child: _NavStop(
                  tab: tab,
                  active: tab == active,
                  cinematic: cinematic,
                  onPressed: () => onSelect(tab),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class _NavStop extends StatelessWidget {
  const _NavStop({
    required this.tab,
    required this.active,
    required this.onPressed,
    required this.cinematic,
  });

  final LobbyDestination tab;
  final bool active;
  final bool cinematic;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => GamePressable(
    key: ValueKey('nav-${tab.name}'),
    label: tab.label,
    onPressed: onPressed,
    selected: active,
    child: Container(
      width: double.infinity,
      height: 58,
      decoration: cinematic && active
          ? BoxDecoration(
              borderRadius: BorderRadius.circular(21),
              border: Border.all(
                color: OutpostColors.lime.withValues(alpha: .7),
              ),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xff497b23),
                  Color(0xff113e28),
                  Color(0xff82aa19),
                ],
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x79b0ef28),
                  blurRadius: 14,
                  offset: Offset(0, 2),
                ),
              ],
            )
          : null,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 43,
            height: 30,
            alignment: Alignment.center,
            decoration: active && !cinematic
                ? outpostGlass(context, radius: 15, selected: true)
                : null,
            child: GameGlyph(
              tab.glyph,
              size: 25,
              color: active ? OutpostColors.lime : OutpostColors.mist,
            ),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                tab.label,
                style: GameType.text(
                  11,
                  weight: active ? 770 : 590,
                  color: active ? OutpostColors.lime : OutpostColors.mist,
                ),
              ),
            ),
          ),
          const SizedBox(height: 2),
        ],
      ),
    ),
  );
}

class LobbyNavigation {
  const LobbyNavigation(
    this.context,
    this.data, {
    required this.reloadLobby,
    this.repository,
    this.onCampaignClosed,
    this.maintenanceNotice,
  });

  final BuildContext context;
  final LobbyData data;
  final Future<LobbyData> Function() reloadLobby;
  final LobbyRepository? repository;
  final VoidCallback? onCampaignClosed;
  final String? Function()? maintenanceNotice;

  bool _blockedByMaintenance() {
    final message = maintenanceNotice?.call();
    if (message == null) return false;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    return true;
  }

  void open(LobbyDestination destination) {
    switch (destination) {
      case LobbyDestination.home:
      case LobbyDestination.games:
        return;
      case LobbyDestination.guide:
        _show('Guide', 'FIELD NOTES', Glyph.guide, GameColors.mint, [
          _paragraph(
            'The waste guide will open in a later update. The game stations show the materials and topics covered today.',
          ),
        ]);
      case LobbyDestination.leaderboard:
        _show('Leaderboard', 'OUTPOST RECORDS', Glyph.podium, GameColors.gold, [
          _paragraph(
            'The community leaderboard will open in a later update. You can view your personal best now.',
          ),
          _PanelLink(
            label: 'Player Progress',
            subtitle: 'Personal best and level records',
            glyph: Glyph.progress,
            tint: GameColors.mint,
            onPress: openProgress,
          ),
        ]);
      case LobbyDestination.profile:
        _show('Profile', 'PLAYER RECORD', Glyph.profile, GameColors.mint, [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.asset(
                  GameAssets.avatar,
                  width: 52,
                  height: 52,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data.player.displayName,
                      style: GameType.text(17, weight: 770),
                    ),
                    Text(
                      'Level ${data.player.level} · ${compactNumber(data.player.totalXp)} XP',
                      style: GameType.text(13, color: GameColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          _PanelLink(
            label: 'Player Progress',
            subtitle: 'Levels, stars and best score',
            glyph: Glyph.progress,
            tint: GameColors.mint,
            onPress: openProgress,
          ),
          _PanelLink(
            label: 'Game History',
            subtitle: 'Scores and recent runs',
            glyph: Glyph.history,
            tint: GameColors.lavender,
            onPress: openHistory,
          ),
        ]);
    }
  }

  void openStation(ModeProgress mode) {
    if (_blockedByMaintenance()) return;
    if (mode.game.mode == GameMode.catcher && mode.available) {
      _openWasteCatcher(mode);
      return;
    }
    if (mode.game.mode == GameMode.maze && mode.available) {
      _openMaze(mode);
      return;
    }
    if (mode.game.mode == GameMode.quiz && mode.available) {
      _openQuiz(mode);
      return;
    }
    final game = mode.game;
    final tint = GameColors.forMode(game.mode);
    final nextLevel = mode.nextLevel;
    final replayLevel = mode.replayLevel;
    final level = nextLevel ?? replayLevel;
    final status = !mode.available
        ? 'Station closed'
        : level == null
        ? 'No levels available'
        : nextLevel == null
        ? 'All levels cleared'
        : 'Level ${nextLevel.number} available';
    _show(game.name, game.station.toUpperCase(), modeGlyph(game.mode), tint, [
      _paragraph(game.description),
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [for (final topic in game.topics) _Topic(topic, tint)],
      ),
      _ProgressLine(
        title: '${mode.cleared} of ${mode.totalPublishedLevels} levels cleared',
        subtitle: status,
        progress: mode.completion,
        tint: tint,
      ),
      if (mode.available && level != null)
        GameAction(
          nextLevel == null
              ? 'Replay Level ${level.number}'
              : 'Open Level ${level.number}',
          tint: tint,
          onPressed: () => openPlay(
            PlayRecommendation(mode, level, replay: nextLevel == null),
          ),
        ),
    ]);
  }

  void openPlay(PlayRecommendation next) {
    if (_blockedByMaintenance()) return;
    final launch = next.mode.launchLevel(next.level);
    if (launch == null) return;
    if (launch.mode.game.mode == GameMode.catcher) {
      _openWasteCatcher(launch.mode, initialLevelId: launch.level.selectionId);
      return;
    }
    if (launch.mode.game.mode == GameMode.maze) {
      _openMaze(launch.mode, initialLevelId: launch.level.selectionId);
      return;
    }
    _openQuiz(launch.mode, initialLevelId: launch.level.selectionId);
  }

  void _openQuiz(ModeProgress mode, {String? initialLevelId}) {
    Navigator.of(context)
        .push<void>(
          MaterialPageRoute(
            settings: const RouteSettings(name: '/quiz/levels'),
            builder: (routeContext) => QuizCampaignScreen(
              mode: mode,
              initialLevelId: initialLevelId,
              onRefresh: () async => (await reloadLobby()).mode(GameMode.quiz),
              onPlay: (launch) => Navigator.of(routeContext).push<String>(
                MaterialPageRoute(
                  settings: const RouteSettings(name: '/quiz/play'),
                  builder: (_) => QuizGameScreen(
                    launch: launch,
                    saveResult: _saveQuizResult,
                    loadConfiguration: mobileSupabaseConfigured,
                  ),
                ),
              ),
              onTutorial: (canPlay) async {
                final repo = repository;
                return await Navigator.of(routeContext).push<bool>(
                      MaterialPageRoute(
                        settings: const RouteSettings(name: '/quiz/tutorial'),
                        builder: (_) => QuizTutorialScreen(
                          canPlay: canPlay,
                          onComplete: () async {
                            if (repo is QuizProgressRepository) {
                              await repo.completeQuizTutorial();
                            }
                          },
                        ),
                      ),
                    ) ??
                    false;
              },
            ),
          ),
        )
        .then((_) => onCampaignClosed?.call());
  }

  Future<QuizReward> _saveQuizResult(QuizResult result) async {
    final repo = repository;
    final before = (repo == null ? data : await repo.loadLobby()).mode(
      GameMode.quiz,
    );
    final previous = before.levels
        .where((level) => level.selectionId == result.levelId)
        .firstOrNull;
    final xp = repo is QuizProgressRepository
        ? await repo.recordQuizResult(result)
        : 0;
    final after = (await reloadLobby()).mode(GameMode.quiz);
    final next = result.completed
        ? after.publishedLevels
              .where(
                (entry) =>
                    entry.state == LevelState.available &&
                    (entry.definition?.prerequisiteIds.contains(
                          result.levelId,
                        ) ??
                        false),
              )
              .firstOrNull
        : null;
    final newlyUnlocked =
        next != null &&
        before.levels.any(
          (entry) =>
              entry.selectionId == next.selectionId &&
              entry.state == LevelState.locked,
        );
    return QuizReward(
      xp: xp,
      previousBest: previous?.personalBestScore,
      next: next == null ? null : after.launchLevel(next),
      unlocked: newlyUnlocked ? next : null,
      campaignCleared: after.isComplete,
    );
  }

  void _openMaze(ModeProgress mode, {String? initialLevelId}) {
    Navigator.of(context)
        .push<void>(
          MaterialPageRoute(
            settings: const RouteSettings(name: '/maze/levels'),
            builder: (routeContext) => MazeCampaignScreen(
              mode: mode,
              initialLevelId: initialLevelId,
              onRefresh: () async => (await reloadLobby()).mode(GameMode.maze),
              onPlay: (launch) => Navigator.of(routeContext).push<String>(
                MaterialPageRoute(
                  settings: const RouteSettings(name: '/maze/play'),
                  builder: (_) => MazeGameScreen(
                    launch: launch,
                    saveResult: _saveMazeResult,
                    loadCatalog: mobileSupabaseConfigured ? loadPublishedWasteCatalog : null,
                    boardTheme: equippedCosmetic(
                      data.economy,
                      EquipmentSlot.mazeTheme,
                    )?.color,
                    boardArtwork: equippedCosmetic(
                      data.economy,
                      EquipmentSlot.mazeTheme,
                    )?.art,
                  ),
                ),
              ),
              onTutorial: (canPlay) async {
                final repo = repository;
                return await Navigator.of(routeContext).push<bool>(
                      MaterialPageRoute(
                        settings: const RouteSettings(name: '/maze/tutorial'),
                        builder: (_) => MazeTutorialScreen(
                          canPlay: canPlay,
                          onComplete: () async {
                            if (repo is MazeProgressRepository) {
                              await repo.completeMazeTutorial();
                            }
                          },
                        ),
                      ),
                    ) ??
                    false;
              },
            ),
          ),
        )
        .then((_) => onCampaignClosed?.call());
  }

  Future<MazeReward> _saveMazeResult(MazeResult result) async {
    final repo = repository;
    final before = (repo == null ? data : await repo.loadLobby()).mode(
      GameMode.maze,
    );
    final previous = before.levels
        .where((entry) => entry.selectionId == result.levelId)
        .firstOrNull;
    final xp = repo is MazeProgressRepository
        ? await repo.recordMazeResult(result)
        : 0;
    final after = (await reloadLobby()).mode(GameMode.maze);
    final successor = result.completed
        ? after.publishedLevels
              .where(
                (entry) =>
                    entry.state == LevelState.available &&
                    (entry.definition?.prerequisiteIds.contains(
                          result.levelId,
                        ) ??
                        false),
              )
              .firstOrNull
        : null;
    final wasLocked =
        successor != null &&
        before.levels.any(
          (entry) =>
              entry.selectionId == successor.selectionId &&
              entry.state == LevelState.locked,
        );
    return MazeReward(
      xp: xp,
      previousBest: previous?.personalBestScore,
      next: successor == null ? null : after.launchLevel(successor),
      unlocked: wasLocked ? successor : null,
      campaignCleared: after.isComplete,
    );
  }

  void _openWasteCatcher(ModeProgress mode, {String? initialLevelId}) {
    Navigator.of(context)
        .push<void>(
          MaterialPageRoute(
            settings: const RouteSettings(name: '/waste-catcher/levels'),
            builder: (screenContext) {
              final navigation = LobbyNavigation(
                screenContext,
                data,
                repository: repository,
                reloadLobby: reloadLobby,
              );
              return WasteCatcherLevelScreen(
                campaign: Future.value(mode),
                initialLevelId: initialLevelId,
                onRetry: () async =>
                    (await reloadLobby()).mode(GameMode.catcher),
                onPlay: navigation._playCatcher,
                onHowToPlay: navigation._showCatcherTutorial,
              );
            },
          ),
        )
        .then((_) => onCampaignClosed?.call());
  }

  Future<String?> _playCatcher(PlayRecommendation next) async {
    final launch = next.mode.launchLevel(next.level);
    if (launch == null) return null;
    if (launch.level.definition?.settings == null) {
      _showPlayPreview(launch);
      return null;
    }
    return Navigator.of(context).push<String?>(
      MaterialPageRoute(
        settings: RouteSettings(name: '/waste-catcher/play', arguments: launch),
        builder: (_) => SortingGameScreen(
          launch: launch,
          saveResult: _saveSortingResult,
          loadCatalog: mobileSupabaseConfigured ? loadPublishedWasteCatalog : null,
          arenaBackground: equippedCosmetic(
            data.economy,
            EquipmentSlot.catcherBackground,
          )?.art,
          binSkin: equippedCosmetic(
            data.economy,
            EquipmentSlot.catcherBinSkin,
          )?.id,
          binArtwork: equippedCosmetic(
            data.economy,
            EquipmentSlot.catcherBinSkin,
          )?.binArtwork ?? const {},
        ),
      ),
    );
  }

  Future<SavedSortingRun> _saveSortingResult(SortingResult result) async {
    final repo = repository;
    final before = repo != null ? await repo.loadLobby() : data;
    final beforeMode = before.mode(GameMode.catcher);
    final beforeLevel = beforeMode.levels
        .where((l) => l.selectionId == result.levelId)
        .firstOrNull;

    final xp = repo is SortingProgressRepository
        ? await repo.recordSortingResult(result)
        : 0;
    final updated = await reloadLobby();
    final afterMode = updated.mode(GameMode.catcher);
    final afterLevel = afterMode.levels
        .where((l) => l.selectionId == result.levelId)
        .firstOrNull;

    final lockedBefore = {
      for (final l in beforeMode.publishedLevels)
        if (l.state == LevelState.locked) l.selectionId,
    };
    final unlocked = [
      for (final l in afterMode.publishedLevels)
        if (l.state == LevelState.available &&
            lockedBefore.contains(l.selectionId))
          l,
    ];

    CampaignStage? stageCompleted;
    if (result.completed) {
      final stage = afterLevel?.definition?.stage;
      if (stage != null) {
        final stageLevelsAfter = afterMode.publishedLevels
            .where((l) => l.definition?.stage?.id == stage.id)
            .toList();
        final allClearedAfter =
            stageLevelsAfter.isNotEmpty &&
            stageLevelsAfter.every((l) => l.state == LevelState.cleared);
        final stageLevelsBefore = beforeMode.publishedLevels.where(
          (l) => l.definition?.stage?.id == stage.id,
        );
        final wasClearedBefore =
            stageLevelsBefore.isNotEmpty &&
            stageLevelsBefore.every((l) => l.state == LevelState.cleared);
        if (allClearedAfter && !wasClearedBefore) {
          stageCompleted = stage;
        }
      }
    }

    PlayRecommendation? nextLevel;
    if (result.completed && !afterMode.isComplete) {
      final candidate =
          unlocked.firstOrNull ??
          afterMode.publishedLevels
              .where(
                (l) =>
                    l.state == LevelState.available &&
                    l.number > (afterLevel?.number ?? 0),
              )
              .firstOrNull ??
          afterMode.nextLevel;
      if (candidate != null) {
        nextLevel = afterMode.launchLevel(candidate);
      }
    }

    return SavedSortingRun(
      xp,
      afterMode,
      previousPlayer: before.player,
      updatedPlayer: updated.player,
      previousBestScore: beforeLevel?.personalBestScore,
      previousStars: beforeLevel?.stars ?? 0,
      unlockedLevels: List.unmodifiable(unlocked),
      stageCompleted: stageCompleted,
      campaignCompleted: afterMode.isComplete,
      nextLevel: nextLevel,
    );
  }

  void _showPlayPreview(PlayRecommendation next) {
    final launch = next.mode.launchLevel(next.level);
    if (launch == null) return;
    final game = launch.mode.game;
    final tint = GameColors.forMode(game.mode);
    final level = launch.level;
    final catcher = game.mode == GameMode.catcher;
    _show(
      'Level ${level.number}',
      catcher ? 'GAMEPLAY PREVIEW' : game.name.toUpperCase(),
      modeGlyph(game.mode),
      tint,
      [
        if (catcher) _paragraph(level.title),
        _ProgressLine(
          title: launch.replay ? 'Replay available' : 'Ready to play',
          subtitle:
              '${launch.mode.cleared} of ${launch.mode.totalPublishedLevels} levels cleared',
          progress: launch.mode.completion,
          tint: tint,
        ),
        _paragraph('Gameplay for this level will open in a later update.'),
      ],
      settings: catcher
          ? RouteSettings(
              name: '/waste-catcher/play-preview',
              arguments: launch,
            )
          : null,
    );
  }

  Future<String?> _showCatcherTutorial(
    ModeProgress mode,
    LevelProgress? level,
  ) async {
    final exit = await Navigator.of(context).push<TutorialExit>(
      MaterialPageRoute(
        settings: RouteSettings(
          name: '/waste-catcher/how-to-play',
          arguments: (mode: mode.game.mode, levelId: level?.selectionId),
        ),
        builder: (_) => CatcherTutorialScreen(mode: mode, level: level),
      ),
    );
    if (!context.mounted ||
        exit != TutorialExit.startPlaying ||
        level == null) {
      return null;
    }
    final launch = mode.launchLevel(level);
    if (launch == null) return null;
    return _playCatcher(launch);
  }

  void openProgress() {
    final latest = data.latestActivity;
    final completion = data.latestCompletion;
    _show('Player Progress', 'RANGER LOG', Glyph.progress, GameColors.mint, [
      _ProgressLine(
        title: '${data.completedLevels} of ${data.totalLevels} levels cleared',
        subtitle: '${(data.completion * 100).round()}% complete',
        progress: data.completion,
        tint: GameColors.mint,
      ),
      Wrap(
        spacing: 9,
        runSpacing: 9,
        children: [
          _Stat('Games played', compactNumber(data.player.gamesPlayed)),
          _Stat('Best score', compactNumber(data.player.bestScore)),
          _Stat(
            'Stars earned',
            '${data.totalStars}/${data.totalPossibleStars}',
          ),
        ],
      ),
      if (latest != null || completion != null)
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (latest != null)
              _paragraph('Latest score · ${compactNumber(latest.score)}'),
            if (completion != null)
              _paragraph(
                'Last cleared · ${data.mode(completion.mode).game.name}, Level ${completion.level}',
              ),
          ],
        ),
      _PanelLink(
        label: 'Game History',
        subtitle: 'See recent activity',
        glyph: Glyph.history,
        tint: GameColors.lavender,
        onPress: openHistory,
      ),
    ]);
  }

  void openHistory() {
    _show('Game History', 'RANGER LOG', Glyph.history, GameColors.lavender, [
      if (data.activity.isEmpty)
        _paragraph('Your first game will appear here after you play.'),
      for (final event in data.activity)
        _ActivityLine(event: event, mode: data.mode(event.mode)),
    ]);
  }

  Text _paragraph(String value) => Text(
    value,
    style: GameType.text(14, color: GameColors.muted, height: 1.35),
  );

  void _show(
    String title,
    String kicker,
    Glyph glyph,
    Color tint,
    List<Widget> body, {
    RouteSettings? settings,
  }) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      routeSettings: settings,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0xB0061519),
      sheetAnimationStyle: reduced
          ? AnimationStyle.noAnimation
          : const AnimationStyle(
              duration: Duration(milliseconds: 260),
              reverseDuration: Duration(milliseconds: 190),
            ),
      builder: (sheetContext) => _GamePanel(
        title: title,
        kicker: kicker,
        glyph: glyph,
        tint: tint,
        body: body,
      ),
    );
  }
}

class _GamePanel extends StatelessWidget {
  const _GamePanel({
    required this.title,
    required this.kicker,
    required this.glyph,
    required this.tint,
    required this.body,
  });

  final String title;
  final String kicker;
  final Glyph glyph;
  final Color tint;
  final List<Widget> body;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxWidth: 540,
      maxHeight: MediaQuery.sizeOf(context).height * .75,
    ),
    child: DecoratedBox(
      decoration: gamePanel(radius: 24, edge: tint.withValues(alpha: .64)),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 9),
            Container(
              width: 34,
              height: 3,
              decoration: BoxDecoration(
                color: GameColors.edge,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 13, 12, 13),
              child: Row(
                children: [
                  IconTile(glyph, tint),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(kicker, style: GameType.label(12, color: tint)),
                        const SizedBox(height: 4),
                        Semantics(
                          header: true,
                          child: Text(
                            title,
                            style: GameType.text(24, weight: 790, height: 1.05),
                          ),
                        ),
                      ],
                    ),
                  ),
                  GamePressable(
                    label: 'Close $title',
                    onPressed: () => Navigator.of(context).pop(),
                    child: const SizedBox.square(
                      dimension: 48,
                      child: Center(
                        child: GameGlyph(
                          Glyph.close,
                          size: 21,
                          color: GameColors.muted,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: GameColors.edge),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(17, 14, 17, 17),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var index = 0; index < body.length; index++) ...[
                      if (index != 0) const SizedBox(height: 11),
                      body[index],
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _PanelLink extends StatelessWidget {
  const _PanelLink({
    required this.label,
    required this.subtitle,
    required this.glyph,
    required this.tint,
    required this.onPress,
  });

  final String label;
  final String subtitle;
  final Glyph glyph;
  final Color tint;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) => GamePressable(
    label: '$label, $subtitle',
    onPressed: onPress,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: GameColors.raised,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: GameColors.edge),
      ),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Row(
          children: [
            IconTile(glyph, tint, size: 34),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: GameType.text(14, weight: 730)),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GameType.text(11, color: GameColors.muted),
                  ),
                ],
              ),
            ),
            const GameGlyph(Glyph.chevron, size: 19, color: GameColors.muted),
          ],
        ),
      ),
    ),
  );
}

class _ProgressLine extends StatelessWidget {
  const _ProgressLine({
    required this.title,
    required this.subtitle,
    required this.progress,
    required this.tint,
  });

  final String title;
  final String subtitle;
  final double progress;
  final Color tint;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: GameType.text(16, weight: 760)),
      const SizedBox(height: 3),
      Text(subtitle, style: GameType.text(13, color: GameColors.muted)),
      const SizedBox(height: 7),
      AnimatedMeter(value: progress, label: title, tint: tint, height: 7),
    ],
  );
}

class _Topic extends StatelessWidget {
  const _Topic(this.value, this.tint);

  final String value;
  final Color tint;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: tint.withValues(alpha: .10),
      border: Border.all(color: tint.withValues(alpha: .35)),
      borderRadius: BorderRadius.circular(99),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      child: Text(value, style: GameType.text(12, color: tint, weight: 650)),
    ),
  );
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: GameColors.raised,
      border: Border.all(color: GameColors.edge),
      borderRadius: BorderRadius.circular(11),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: GameType.text(18, weight: 780)),
          const SizedBox(height: 3),
          Text(label, style: GameType.text(11, color: GameColors.muted)),
        ],
      ),
    ),
  );
}

class _ActivityLine extends StatelessWidget {
  const _ActivityLine({required this.event, required this.mode});

  final GameActivity event;
  final ModeProgress mode;

  @override
  Widget build(BuildContext context) {
    final date = MaterialLocalizations.of(context)
        .formatShortDate(event.playedAt);
    return Row(
      children: [
        IconTile(
          modeGlyph(mode.game.mode),
          GameColors.forMode(mode.game.mode),
          size: 34,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(mode.game.name, style: GameType.text(14, weight: 740)),
              const SizedBox(height: 3),
              Text(
                'Level ${event.level} · ${event.completed ? 'Cleared' : 'Attempted'} · $date',
                style: GameType.text(11, color: GameColors.muted),
              ),
            ],
          ),
        ),
        const SizedBox(width: 5),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              compactNumber(event.score),
              style: GameType.text(14, weight: 780),
            ),
            Text(
              '${event.stars} stars',
              style: GameType.text(11, color: GameColors.gold),
            ),
          ],
        ),
      ],
    );
  }
}

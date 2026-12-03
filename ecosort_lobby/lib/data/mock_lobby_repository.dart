import 'package:flutter/foundation.dart';

import '../economy/reward_policy.dart';
import '../economy/cosmetic_catalog.dart';
import '../maze/maze_levels.dart';
import '../maze/maze_result.dart';
import '../models/level_definition.dart';
import '../models/lobby_data.dart';
import '../models/sorting_result.dart';
import '../quiz/quiz_levels.dart';
import '../quiz/quiz_session.dart';
import 'campaign_configuration.dart';
import 'lobby_repository.dart';
import 'local_sorting_progress.dart';
import 'mock_waste_catcher_levels.dart';

class MockLobbyRepository
    implements
        SortingProgressRepository,
        MazeProgressRepository,
        QuizProgressRepository {
  const MockLobbyRepository({
    this.newPlayer = false,
    this.sortingProgress,
    this.levelPresentation,
    this.modeAvailability,
  });

  final bool newPlayer;
  final LocalSortingProgress? sortingProgress;
  final Map<String, LevelPresentation>? levelPresentation;
  final Map<GameMode, bool>? modeAvailability;

  bool replaceLevelPresentation(
    Map<String, LevelPresentation> levels, {
    Map<GameMode, bool>? modes,
  }) {
    final currentModes = modeAvailability;
    final modesChanged =
        currentModes != null && modes != null && !mapEquals(currentModes, modes);
    if (modesChanged) {
      currentModes
        ..clear()
        ..addAll(modes);
    }
    final current = levelPresentation;
    if (current == null) return modesChanged;
    if (current.length == levels.length && levels.entries.every((entry) {
      final before = current[entry.key];
      return before != null &&
          before.title == entry.value.title &&
          before.difficulty == entry.value.difficulty &&
          before.available == entry.value.available;
    })) {
      return modesChanged;
    }
    current
      ..clear()
      ..addAll(levels);
    return true;
  }

  static final games = List<GameDefinition>.unmodifiable([
    GameDefinition(
      mode: GameMode.catcher,
      name: 'Waste Catcher',
      station: 'Sorting Depot',
      description:
          'Grab falling waste and drag each item into the correct bin.',
      topics: ['Biodegradable', 'Recyclable', 'Residual', 'Special Waste'],
      levelCount: mockWasteCatcherLevels.length,
    ),
    GameDefinition(
      mode: GameMode.maze,
      name: 'Maze Waste Sorting',
      station: 'Living Maze',
      description:
          'Trace a path through the maze to guide each material to its bin.',
      topics: ['Paper', 'Organic', 'Plastic', 'Glass', 'Metal'],
      levelCount: mazeLevels.length,
    ),
    GameDefinition(
      mode: GameMode.quiz,
      name: 'Eco Quiz',
      station: 'Field Laboratory',
      description: 'Put your knowledge of recycling and responsible disposal to the test.',
      topics: ['Waste segregation', 'Recycling', 'Responsible disposal'],
      levelCount: quizLevels.length,
    ),
  ]);

  @override
  Future<LobbyData> loadLobby() async {
    final receipts = await sortingProgress?.read() ?? const <SortingReceipt>[];
    final savedProfile = await sortingProgress?.readPlayerProfile();
    final levelNumbers = {
      for (final (i, level) in mockWasteCatcherLevels.indexed)
        level.id: (GameMode.catcher, i + 1),
      for (final (i, level) in mazeLevels.indexed)
        level.definition.id: (GameMode.maze, i + 1),
      for (final (i, level) in quizLevels.indexed)
        level.definition.id: (GameMode.quiz, i + 1),
    };
    final activity = <GameActivity>[
      if (!newPlayer) ..._sampleActivity(),
      for (final record in receipts)
        if (levelNumbers[record.levelId] case (final mode, final number))
          GameActivity(
            mode: mode,
            level: number,
            score: record.score,
            stars: record.stars,
            completed: record.completed,
            playedAt: record.at,
          ),
    ]..sort((a, b) => b.playedAt.compareTo(a.playedAt));
    final economy = await sortingProgress?.readEconomy();
    final xp = receipts.fold(
      (newPlayer ? 0 : 1260) + (economy?.rewardXp ?? 0),
      (total, record) => total + record.xp,
    );
    final level = playerLevelFor(xp);
    final avatar = equippedCosmetic(economy, EquipmentSlot.playerAvatar);
    final banner = equippedCosmetic(economy, EquipmentSlot.profileBanner);
    final title = equippedCosmetic(economy, EquipmentSlot.playerTitle);
    final frame = equippedCosmetic(economy, EquipmentSlot.avatarBorder);
    return LobbyData(
      economy: economy,
      player: PlayerSummary(
        displayName: savedProfile?.displayName ?? 'Mika Reyes',
        username: await sortingProgress?.readPlayerUsername(),
        avatarId: avatar?.id ?? savedProfile?.avatarId ?? 'mika',
        avatarBorder: frame?.color,
        avatarFrame: frame?.art,
        equippedAvatarArt: avatar?.art,
        profileBanner: banner?.art,
        cosmeticTitle: title?.included == false ? title?.name : null,
        rankNames: economy?.rankNames ?? const {},
        level: level,
        totalXp: xp,
        levelStartXp: (level - 1) * xpPerLevel,
        nextLevelXp: level * xpPerLevel,
        gamesPlayed: (newPlayer ? 0 : 9) + receipts.length,
        bestScore: _bestScore(activity) ?? 0,
      ),
      preferredMode: GameMode.catcher,
      modes: List.unmodifiable([
        _campaign(games[0], mockWasteCatcherLevels, activity, receipts),
        _campaign(
          games[1],
          mazeLevels.map((level) => level.definition).toList(),
          activity,
          receipts,
        ),
        _campaign(
          games[2],
          quizLevels.map((level) => level.definition).toList(),
          activity,
          receipts,
        ),
      ]),
      activity: activity,
    );
  }

  @override
  Future<int> recordSortingResult(SortingResult result) async {
    final snapshot = await loadLobby();
    final mode = snapshot.mode(GameMode.catcher);
    final level = mode.levels
        .where((level) => level.selectionId == result.levelId)
        .firstOrNull;
    if (level == null || !level.published || level.state == LevelState.locked) {
      return 0;
    }
    return await sortingProgress?.record(
          result,
          alreadyCleared: level.state == LevelState.cleared,
        ) ??
        0;
  }

  @override
  Future<int> recordMazeResult(MazeResult result) async {
    final mode = (await loadLobby()).mode(GameMode.maze);
    final level = mode.levels
        .where((level) => level.selectionId == result.levelId)
        .firstOrNull;
    if (level == null ||
        !level.published ||
        level.state == LevelState.locked ||
        level.definition?.stage?.id != result.stageId) {
      return 0;
    }
    return await sortingProgress?.recordMaze(
          result,
          alreadyCleared: level.state == LevelState.cleared,
        ) ??
        0;
  }

  @override
  Future<void> completeMazeTutorial() async {
    await sortingProgress?.completeMazeTutorial();
  }

  @override
  Future<int> recordQuizResult(QuizResult result) async {
    if (result.practice) return 0;
    final mode = (await loadLobby()).mode(GameMode.quiz);
    final level = mode.levels
        .where((level) => level.selectionId == result.levelId)
        .firstOrNull;
    if (level == null ||
        !level.published ||
        level.state == LevelState.locked ||
        level.definition?.stage?.id != result.stageId) {
      return 0;
    }
    return await sortingProgress?.recordQuiz(
          result,
          alreadyCleared: level.state == LevelState.cleared,
        ) ??
        0;
  }

  @override
  Future<void> completeQuizTutorial() async {
    await sortingProgress?.completeQuizTutorial();
  }

  ModeProgress _campaign(
    GameDefinition game,
    List<LevelDefinition> definitions,
    List<GameActivity> activity,
    List<SortingReceipt> receipts,
  ) {
    final attempts = activity.where((entry) => entry.mode == game.mode);
    final levelIds = definitions.map((level) => level.id).toSet();
    final completes = <String, int>{
      if (!newPlayer)
        for (final entry in demoClearStars.entries)
          if (levelIds.contains(entry.key)) entry.key: entry.value,
    };
    for (final record in receipts.where(
      (record) => record.completed && levelIds.contains(record.levelId),
    )) {
      final previous = completes[record.levelId];
      if (previous == null || record.stars > previous) {
        completes[record.levelId] = record.stars;
      }
    }
    return ModeProgress(
      game: game,
      available: modeAvailability?[game.mode] ?? true,
      personalBestScore: _bestScore(attempts),
      levels: List.unmodifiable([
        for (final (index, level) in definitions.indexed)
          LevelProgress(
            index + 1,
            completes.containsKey(level.id)
                ? LevelState.cleared
                : level.prerequisiteIds.every(completes.containsKey)
                ? LevelState.available
                : LevelState.locked,
            stars: completes[level.id] ?? 0,
            definition: levelPresentation?[level.id]?.apply(level) ?? level,
            personalBestScore: _bestScore(
              attempts.where((entry) => entry.level == index + 1),
            ),
          ),
      ]),
    );
  }

  static List<GameActivity> _sampleActivity() => List.unmodifiable([
    GameActivity(
      mode: GameMode.catcher,
      level: 2,
      score: 1840,
      stars: 3,
      completed: true,
      playedAt: DateTime(2026, 11, 27, 15, 40),
    ),
    GameActivity(
      mode: GameMode.quiz,
      level: 2,
      score: 900,
      stars: 3,
      completed: true,
      playedAt: DateTime(2026, 11, 27, 14, 15),
    ),
    GameActivity(
      mode: GameMode.maze,
      level: 2,
      score: 320,
      stars: 0,
      completed: false,
      playedAt: DateTime(2026, 11, 26, 20),
    ),
    GameActivity(
      mode: GameMode.maze,
      level: 1,
      score: 680,
      stars: 2,
      completed: true,
      playedAt: DateTime(2026, 11, 26, 19, 55),
    ),
  ]);

  static int? _bestScore(Iterable<GameActivity> activity) {
    int? best;
    for (final game in activity) {
      if (best == null || game.score > best) best = game.score;
    }
    return best;
  }
}

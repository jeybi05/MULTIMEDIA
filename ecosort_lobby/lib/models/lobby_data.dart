import 'dart:math' as math;
import 'dart:ui' show Color;

import '../economy/player_progression.dart';
import '../economy/economy_account.dart';
import '../economy/cosmetic_catalog.dart';

import 'level_definition.dart';

enum GameMode { catcher, maze, quiz }

enum LevelState { locked, available, cleared }

enum LevelAccess { locked, available, cleared, disabled }

final class GameDefinition {
  const GameDefinition({
    required this.mode,
    required this.name,
    required this.station,
    required this.description,
    required this.topics,
    this.levelCount = 5,
  });

  final GameMode mode;
  final String name;
  final String station;
  final String description;
  final List<String> topics;
  final int levelCount;
}

final class LevelProgress {
  const LevelProgress(
    this.number,
    this.state, {
    this.stars = 0,
    this.definition,
    this.personalBestScore,
  });

  final int number;
  final LevelState state;
  final int stars;
  final LevelDefinition? definition;
  final int? personalBestScore;

  String get selectionId => definition?.id ?? number.toString();
  String get title => definition?.title ?? 'Level $number';
  bool get published => definition?.published ?? true;
  int get maxStars => definition?.maxStars ?? 3;
}

final class ModeProgress {
  const ModeProgress({
    required this.game,
    required this.levels,
    this.available = true,
    this.personalBestScore,
  });

  final GameDefinition game;
  final List<LevelProgress> levels;
  final bool available;
  final int? personalBestScore;

  Iterable<LevelProgress> get publishedLevels =>
      levels.where((level) => level.published);
  int get totalPublishedLevels => publishedLevels.length;
  int get cleared => publishedLevels
      .where((level) => level.state == LevelState.cleared)
      .length;
  int get stars => publishedLevels.fold(0, (sum, level) => sum + level.stars);
  int get maxStars =>
      publishedLevels.fold(0, (sum, level) => sum + level.maxStars);
  double get completion =>
      totalPublishedLevels == 0 ? 0 : cleared / totalPublishedLevels;
  bool get hasPlayed => cleared > 0 || personalBestScore != null;
  bool get isComplete =>
      totalPublishedLevels > 0 && cleared == totalPublishedLevels;

  LevelAccess accessFor(LevelProgress level) {
    if (!available || !level.published || level.definition?.enabled == false) {
      return LevelAccess.disabled;
    }
    return switch (level.state) {
      LevelState.cleared => LevelAccess.cleared,
      LevelState.available => LevelAccess.available,
      LevelState.locked => LevelAccess.locked,
    };
  }

  PlayRecommendation? launchLevel(LevelProgress level) {
    if (!levels.contains(level)) return null;
    return switch (accessFor(level)) {
      LevelAccess.available => PlayRecommendation(this, level),
      LevelAccess.cleared => PlayRecommendation(this, level, replay: true),
      LevelAccess.locked || LevelAccess.disabled => null,
    };
  }

  PlayRecommendation? get launch {
    final level = nextLevel ?? replayLevel;
    return level == null ? null : launchLevel(level);
  }

  LevelProgress? get nextLevel => _findLevel(LevelAccess.available);

  LevelProgress? get replayLevel => _findLevel(LevelAccess.cleared, last: true);

  LevelProgress? _findLevel(LevelAccess access, {bool last = false}) {
    LevelProgress? match;
    for (final level in publishedLevels) {
      if (accessFor(level) != access) continue;
      final current = match;
      if (current == null ||
          (last
              ? level.number > current.number
              : level.number < current.number)) {
        match = level;
      }
    }
    return match;
  }
}

final class PlayerSummary {
  const PlayerSummary({
    required this.displayName,
    required this.level,
    required this.totalXp,
    required this.levelStartXp,
    required this.nextLevelXp,
    required this.gamesPlayed,
    required this.bestScore,
    this.avatarId = 'mika',
    this.username,
    this.avatarBorder,
    this.avatarFrame,
    this.equippedAvatarArt,
    this.profileBanner,
    this.cosmeticTitle,
    this.rankNames = const {},
  });

  final String displayName;
  final int level;
  final int totalXp;
  final int levelStartXp;
  final int nextLevelXp;
  final int gamesPlayed;
  final int bestScore;
  final String avatarId;
  final String? username;
  final Color? avatarBorder;
  final String? profileBanner, cosmeticTitle, avatarFrame, equippedAvatarArt;
  final Map<int, String> rankNames;

  String get avatarAsset => equippedAvatarArt ?? avatarAssetForId(avatarId);
  String get rank => rankForLevel(level, names: rankNames);

  int get xpTarget => math.max(0, nextLevelXp - levelStartXp);
  int get xpInLevel => (totalXp - levelStartXp).clamp(0, xpTarget);
  double get xpProgress => xpTarget == 0 ? 0 : xpInLevel / xpTarget;
}

String avatarAssetForId(String id) =>
    itemsById[id]?.art ?? legacyAvatars['mika']!;

final class GameActivity {
  const GameActivity({
    required this.mode,
    required this.level,
    required this.score,
    required this.stars,
    required this.completed,
    required this.playedAt,
  });

  final GameMode mode;
  final int level;
  final int score;
  final int stars;
  final bool completed;
  final DateTime playedAt;
}

final class PlayRecommendation {
  const PlayRecommendation(this.mode, this.level, {this.replay = false});

  final ModeProgress mode;
  final LevelProgress level;
  final bool replay;
}

final class LobbyData {
  const LobbyData({
    required this.player,
    required this.modes,
    required this.activity,
    this.preferredMode,
    this.economy,
  });

  final PlayerSummary player;
  final List<ModeProgress> modes;

  /// Most recent first.
  final List<GameActivity> activity;
  final GameMode? preferredMode;
  final EcoAccount? economy;

  int get totalLevels =>
      modes.fold(0, (sum, mode) => sum + mode.totalPublishedLevels);
  int get completedLevels => modes.fold(0, (sum, mode) => sum + mode.cleared);
  int get totalStars => modes.fold(0, (sum, mode) => sum + mode.stars);
  int get totalPossibleStars =>
      modes.fold(0, (sum, mode) => sum + mode.maxStars);
  double get completion => totalLevels == 0 ? 0 : completedLevels / totalLevels;

  ModeProgress mode(GameMode id) =>
      modes.firstWhere((mode) => mode.game.mode == id);

  GameActivity? get latestActivity => activity.firstOrNull;
  GameActivity? get latestCompletion {
    for (final game in activity) {
      if (game.completed) return game;
    }
    return null;
  }

  PlayRecommendation? get recommendation {
    final orderedModes = [
      ...modes.where((mode) => mode.game.mode == preferredMode),
      ...modes.where((mode) => mode.game.mode != preferredMode),
    ];
    for (final mode in orderedModes) {
      final level = mode.nextLevel;
      if (level != null) return PlayRecommendation(mode, level);
    }
    for (final mode in orderedModes) {
      final level = mode.replayLevel;
      if (level != null) return PlayRecommendation(mode, level, replay: true);
    }
    return null;
  }
}

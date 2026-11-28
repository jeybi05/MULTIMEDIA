import '../../data/lobby_repository.dart';
import '../../data/local_sorting_progress.dart';
import '../../guide/data/archive_repository.dart';
import '../../models/lobby_data.dart';
import '../models/profile_models.dart';
import '../services/profile_analytics.dart';

abstract interface class ProfileRepository {
  Future<ProfileSnapshot> loadProfile();
  Future<void> updateProfile({
    required String displayName,
    required String avatarId,
  });
}

final class LocalProfileRepository implements ProfileRepository {
  LocalProfileRepository({
    required this.lobbyRepository,
    required this.archiveRepository,
    this.progress,
    this.analytics = const ProfileAnalyticsService(),
  });

  final LobbyRepository lobbyRepository;
  final EcoArchiveRepository archiveRepository;
  final LocalSortingProgress? progress;
  final ProfileAnalyticsService analytics;

  String? _memoryName;
  String? _memoryAvatarId;

  @override
  Future<ProfileSnapshot> loadProfile() async {
    final lobby = await lobbyRepository.loadLobby();
    final archive = await archiveRepository.loadArchive();
    final receipts = await progress?.read() ?? const <SortingReceipt>[];
    final effectiveLobby = _memoryName == null && _memoryAvatarId == null
        ? lobby
        : LobbyData(
            player: PlayerSummary(
              displayName: _memoryName ?? lobby.player.displayName,
              avatarId: _memoryAvatarId ?? lobby.player.avatarId,
              level: lobby.player.level,
              totalXp: lobby.player.totalXp,
              levelStartXp: lobby.player.levelStartXp,
              nextLevelXp: lobby.player.nextLevelXp,
              gamesPlayed: lobby.player.gamesPlayed,
              bestScore: lobby.player.bestScore,
            ),
            modes: lobby.modes,
            activity: lobby.activity,
            preferredMode: lobby.preferredMode,
          );
    return analytics.buildSnapshot(
      lobby: effectiveLobby,
      archive: archive,
      receipts: receipts,
    );
  }

  @override
  Future<void> updateProfile({
    required String displayName,
    required String avatarId,
  }) async {
    final trimmed = displayName.trim();
    if (progress != null) {
      await progress!.savePlayerProfile(
        displayName: trimmed,
        avatarId: avatarId,
      );
    } else {
      _memoryName = trimmed;
      _memoryAvatarId = avatarId;
    }
  }
}

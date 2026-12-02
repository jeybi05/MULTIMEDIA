import 'package:supabase/supabase.dart';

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
    this.client,
    this.analytics = const ProfileAnalyticsService(),
  });

  final LobbyRepository lobbyRepository;
  final EcoArchiveRepository archiveRepository;
  final LocalSortingProgress? progress;
  final SupabaseClient? client;
  final ProfileAnalyticsService analytics;

  String? _memoryName;
  String? _memoryAvatarId;

  @override
  Future<ProfileSnapshot> loadProfile() async {
    try {
      await progress?.refreshPlayerIdentity();
    } on Exception {
      // The current account can still see its last saved identity.
    }
    final lobby = await lobbyRepository.loadLobby();
    final archive = await archiveRepository.loadArchive();
    final receipts = await progress?.read() ?? const <SortingReceipt>[];
    final effectiveLobby = _memoryName == null && _memoryAvatarId == null
        ? lobby
        : LobbyData(
            player: PlayerSummary(
              displayName: _memoryName ?? lobby.player.displayName,
              username: lobby.player.username,
              avatarId: _memoryAvatarId ?? lobby.player.avatarId,
              level: lobby.player.level,
              totalXp: lobby.player.totalXp,
              levelStartXp: lobby.player.levelStartXp,
              nextLevelXp: lobby.player.nextLevelXp,
              rankNames: lobby.player.rankNames,
              gamesPlayed: lobby.player.gamesPlayed,
              bestScore: lobby.player.bestScore,
            ),
            modes: lobby.modes,
            activity: lobby.activity,
            preferredMode: lobby.preferredMode,
          );
    final local = analytics.buildSnapshot(
      lobby: effectiveLobby,
      archive: archive,
      receipts: receipts,
    );
    if (progress?.ecoPlayer case final player?) {
      List<PersonalRecordItem> records = const [];
      String? error;
      try {
        final online = client;
        if (online == null) throw StateError('Shared records are unavailable.');
        final response =
            await online
                    .rpc(
                      'ecosort_personal_records',
                      params: {'expected_player': player},
                    )
                    .timeout(const Duration(seconds: 8))
                as List;
        records = response
            .cast<Map<String, dynamic>>()
            .map(_confirmedRecord)
            .toList();
      } on Exception {
        error = 'Shared personal records could not load. Refresh to try again.';
      }
      return ProfileSnapshot(
        lobby: local.lobby,
        archive: local.archive,
        history: local.history,
        overallPerformance: local.overallPerformance,
        stations: local.stations,
        records: records,
        classificationInsights: local.classificationInsights,
        materialInsights: local.materialInsights,
        recommendations: local.recommendations,
        recordsError: error,
      );
    }
    return local;
  }

  PersonalRecordItem _confirmedRecord(Map<String, dynamic> row) {
    final mode = GameMode.values.byName(row['mode'] as String);
    final receipt = SortingReceipt.fromJson(
      row['receipt'] as Map<String, dynamic>,
    );
    final metric = row['metric'] as String;
    final title = row['title'] as String;
    final duration = Duration(milliseconds: row['durationMs'] as int);
    final accuracy = (row['accuracy'] as num).toDouble();
    return PersonalRecordItem(
      title: metric,
      value: switch (metric) {
        'Best accuracy' => '${accuracy.toStringAsFixed(2)}%',
        'Highest stars' => '${receipt.stars} / 3 stars',
        'Fastest clear' =>
          '${(duration.inMilliseconds / 1000).toStringAsFixed(2)} s',
        _ => '${receipt.score} pts',
      },
      mode: mode,
      missionTitle: title,
      recordedAt: receipt.at,
      entry: GameHistoryEntry(
        receipt: receipt,
        mode: mode,
        levelNumber: row['level'] as int,
        levelTitle: title,
        stageName: row['stage'] as String,
        playedAt: receipt.at,
        accuracy: accuracy,
        correct: row['correct'] as int,
        incorrect: row['incorrect'] as int,
        missed: row['missed'] as int,
        duration: duration,
      ),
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

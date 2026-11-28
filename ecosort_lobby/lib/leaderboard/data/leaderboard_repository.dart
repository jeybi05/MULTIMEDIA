import '../models/leaderboard_models.dart';

abstract interface class LeaderboardRepository {
  Future<LeaderboardSnapshot> loadLeaderboard(LeaderboardQuery query);
}

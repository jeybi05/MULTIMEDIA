import '../maze/maze_result.dart';
import '../models/lobby_data.dart';
import '../models/sorting_result.dart';
import '../quiz/quiz_session.dart';

/// Supplies the authenticated player's lobby snapshot.
abstract interface class LobbyRepository {
  Future<LobbyData> loadLobby();
}

abstract interface class SortingProgressRepository implements LobbyRepository {
  Future<int> recordSortingResult(SortingResult result);
}

abstract interface class MazeProgressRepository implements LobbyRepository {
  Future<int> recordMazeResult(MazeResult result);
  Future<void> completeMazeTutorial();
}

abstract interface class QuizProgressRepository implements LobbyRepository {
  Future<int> recordQuizResult(QuizResult result);
  Future<void> completeQuizTutorial();
}

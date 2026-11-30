import '../../data/local_sorting_progress.dart';
import '../../data/mock_waste_catalog.dart';
import '../../data/waste_item_repository.dart';
import '../../quiz/quiz_bank.dart';
import '../../quiz/quiz_question.dart';
import '../data/archive_catalog_data.dart';
import '../models/archive_models.dart';
import '../services/archive_evidence.dart';

abstract interface class EcoArchiveRepository {
  Future<ArchiveSnapshot> loadArchive();
  Future<ArchiveSnapshot> toggleBookmark(String itemId);
  Future<ArchiveSnapshot> recordViewed(String itemId);
}

final class LocalEcoArchiveRepository implements EcoArchiveRepository {
  LocalEcoArchiveRepository({
    WasteItemRepository? catalog,
    this.progress,
    List<QuizQuestion>? quizQuestions,
    this.policy = const MasteryPolicy(),
    this.isDemoProfile = true,
  }) : catalog = catalog ?? defaultWasteItemRepository,
       quizQuestions = quizQuestions ?? localQuizQuestions;

  final WasteItemRepository catalog;
  final LocalSortingProgress? progress;
  final List<QuizQuestion> quizQuestions;
  final MasteryPolicy policy;
  final bool isDemoProfile;

  final _extractor = const ArchiveEvidenceExtractor();
  final _memoryBookmarks = <String>[];
  final _memoryRecentViews = <String>[];

  late final Map<String, List<QuizTopic>> _topicsByItem = _buildTopicsIndex();

  Map<String, List<QuizTopic>> _buildTopicsIndex() {
    final map = <String, Set<QuizTopic>>{};
    for (final question in quizQuestions) {
      if (question.itemId case final id?) {
        map.putIfAbsent(id, () => <QuizTopic>{}).add(question.topic);
      }
      if (question.task case MatchTask(:final answers)) {
        for (final id in answers.keys) {
          map.putIfAbsent(id, () => <QuizTopic>{}).add(question.topic);
        }
      }
    }
    return {
      for (final entry in map.entries) entry.key: entry.value.toList(),
    };
  }

  @override
  Future<ArchiveSnapshot> loadArchive() async {
    final items = catalog.all();
    final receipts = await progress?.read() ?? const <SortingReceipt>[];
    final bookmarks =
        await progress?.readArchiveBookmarks() ?? List<String>.from(_memoryBookmarks);
    final recentViews =
        await progress?.readArchiveRecentViews() ?? List<String>.from(_memoryRecentViews);

    final statsByItem = _extractor.extract(receipts);
    final bookmarkSet = bookmarks.toSet();
    final hasRecorded = receipts.isNotEmpty;

    final specimens = [
      for (final item in items)
        () {
          final stats = statsByItem[item.id] ?? SpecimenStats(itemId: item.id);
          return ArchiveSpecimen(
            item: item,
            stats: stats,
            discoveryState: policy.evaluate(stats),
            isBookmarked: bookmarkSet.contains(item.id),
            info: supplementalInfoFor(item),
            quizTopics: _topicsByItem[item.id] ?? const [],
          );
        }(),
    ];

    return ArchiveSnapshot(
      specimens: specimens,
      recentViewIds: recentViews,
      policy: policy,
      hasRecordedGameplay: hasRecorded,
      isDemoProfile: isDemoProfile,
      specimenStats: statsByItem,
      bookmarkedIds: bookmarkSet,
    );
  }

  @override
  Future<ArchiveSnapshot> toggleBookmark(String itemId) async {
    if (progress != null) {
      await progress!.toggleArchiveBookmark(itemId);
    } else {
      if (_memoryBookmarks.contains(itemId)) {
        _memoryBookmarks.remove(itemId);
      } else {
        _memoryBookmarks.insert(0, itemId);
      }
    }
    return loadArchive();
  }

  @override
  Future<ArchiveSnapshot> recordViewed(String itemId) async {
    if (!RegExp(r'^[a-z0-9][a-z0-9_-]{0,63}$').hasMatch(itemId)) return loadArchive();
    if (progress != null) {
      await progress!.recordArchiveView(itemId);
    } else {
      _memoryRecentViews.remove(itemId);
      _memoryRecentViews.insert(0, itemId);
      if (_memoryRecentViews.length > 20) {
        _memoryRecentViews.removeRange(20, _memoryRecentViews.length);
      }
    }
    return loadArchive();
  }
}

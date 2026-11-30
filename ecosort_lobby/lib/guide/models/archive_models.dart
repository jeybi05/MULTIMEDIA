import '../../models/level_definition.dart';
import '../../models/maze_material.dart';
import '../../models/waste_item.dart';
import '../../quiz/quiz_question.dart';

enum DiscoveryState {
  undiscovered('Undiscovered'),
  discovered('Discovered'),
  learning('Learning'),
  mastered('Mastered');

  const DiscoveryState(this.label);
  final String label;
}

class MasteryPolicy {
  const MasteryPolicy({
    this.minAttempts = 5,
    this.minAccuracyPercent = 80,
    this.minCorrect = 3,
  });

  final int minAttempts;
  final double minAccuracyPercent;
  final int minCorrect;

  DiscoveryState evaluate(SpecimenStats stats) {
    if (stats.encounters == 0) return DiscoveryState.undiscovered;
    final accuracy = stats.accuracy;
    if (stats.attempts >= minAttempts &&
        stats.correct >= minCorrect &&
        accuracy != null &&
        accuracy >= minAccuracyPercent) {
      return DiscoveryState.mastered;
    }
    if (stats.attempts > 0) return DiscoveryState.learning;
    return DiscoveryState.discovered;
  }
}

class SpecimenStats {
  const SpecimenStats({
    required this.itemId,
    this.encounters = 0,
    this.correct = 0,
    this.incorrect = 0,
    this.missed = 0,
    this.lastEncounteredAt,
  });

  final String itemId;
  final int encounters;
  final int correct;
  final int incorrect;
  final int missed;
  final DateTime? lastEncounteredAt;

  int get attempts => correct + incorrect;

  double? get accuracy => attempts == 0 ? null : (correct * 100.0) / attempts;

  double masteryProgress(MasteryPolicy policy) {
    if (encounters == 0) return 0;
    final attemptRatio = (attempts / policy.minAttempts).clamp(0.0, 1.0);
    final accRatio = ((accuracy ?? 0) / policy.minAccuracyPercent).clamp(
      0.0,
      1.0,
    );
    return (attemptRatio * 0.55 + accRatio * 0.45).clamp(0.0, 1.0);
  }
}

class SpecimenSupplementalInfo {
  const SpecimenSupplementalInfo({
    this.keywords = const [],
    this.commonSources = const [],
    this.preparation = '',
    this.recyclingConsiderations = '',
    this.commonMistakes = '',
  });

  final List<String> keywords;
  final List<String> commonSources;
  final String preparation;
  final String recyclingConsiderations;
  final String commonMistakes;
}

class ArchiveSpecimen {
  const ArchiveSpecimen({
    required this.item,
    required this.stats,
    required this.discoveryState,
    required this.isBookmarked,
    required this.info,
    required this.quizTopics,
    this.lastViewedAt,
    this.education = const {},
  });

  final WasteItemDefinition item;
  final SpecimenStats stats;
  final DiscoveryState discoveryState;
  final bool isBookmarked;
  final SpecimenSupplementalInfo info;
  final List<QuizTopic> quizTopics;
  final DateTime? lastViewedAt;
  final Map<String, String> education;
  String? get disposalGuidance => education['guidance'] ?? item.disposalMethod;
  String get description => education['description'] ?? item.explanation;
  String? get safetyReminder => education['safety'] ?? item.handlingPrecaution;

  String get id => item.id;
  String get name => item.name;
  WasteClassification get category => item.category;
  MazeMaterial? get mazeMaterial => item.mazeMaterial;
  bool get isDiscovered => discoveryState != DiscoveryState.undiscovered;
  bool get isMastered => discoveryState == DiscoveryState.mastered;

  bool matchesQuery(String query) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return true;
    final haystack = <String>[
      item.name,
      item.id,
      item.category.label,
      ?item.mazeMaterial?.label,
      description,
      if (item.recognitionTip != null) item.recognitionTip!,
      ?disposalGuidance,
      ?safetyReminder,
      ?education['sources'],
      ...info.keywords,
      ...info.commonSources,
    ];
    return haystack.any((entry) => entry.toLowerCase().contains(normalized));
  }
}

class ClassificationGuide {
  const ClassificationGuide({
    required this.category,
    required this.artAsset,
    required this.tagline,
    required this.definition,
    required this.belongs,
    required this.doesNotBelong,
    required this.preparation,
    required this.disposalGuidance,
    required this.environmentalSignificance,
    required this.commonMistakes,
    required this.safetyConsiderations,
    required this.localPolicyNote,
  });

  final WasteClassification category;
  final String artAsset;
  final String tagline;
  final String definition;
  final List<String> belongs;
  final List<String> doesNotBelong;
  final String preparation;
  final String disposalGuidance;
  final String environmentalSignificance;
  final String commonMistakes;
  final String safetyConsiderations;
  final String localPolicyNote;
}

enum ArchiveStatusFilter {
  all('All'),
  discovered('Discovered'),
  undiscovered('Undiscovered'),
  mastered('Mastered'),
  bookmarked('Bookmarked');

  const ArchiveStatusFilter(this.label);
  final String label;
}

enum ArchiveSort {
  alphabetical('A–Z'),
  recentlyDiscovered('Recent'),
  mostMisclassified('Needs Practice'),
  masteryProgress('Mastery');

  const ArchiveSort(this.label);
  final String label;
}

class LearningRecommendation {
  const LearningRecommendation({
    required this.title,
    required this.description,
    this.category,
    this.specimenId,
    this.topic,
  });

  final String title;
  final String description;
  final WasteClassification? category;
  final String? specimenId;
  final QuizTopic? topic;
}

typedef ArchiveEntries = Map<String, Map<String, String>>;

class PublishedArchiveContent {
  const PublishedArchiveContent({
    this.specimens = const {},
    this.classifications = const {},
    this.articles = const {},
    this.catalog = const [],
  });

  final ArchiveEntries specimens;
  final ArchiveEntries classifications;
  final ArchiveEntries articles;
  final List<WasteItemDefinition> catalog;

  List<String>? classificationExamples(
    WasteClassification category,
    String key,
  ) {
    return classifications[category.name]?[key]
        ?.split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
  }
}

class ArchiveSnapshot {
  const ArchiveSnapshot({
    required this.specimens,
    required this.recentViewIds,
    required this.policy,
    required this.hasRecordedGameplay,
    required this.isDemoProfile,
    this.content = const PublishedArchiveContent(),
    this.specimenStats = const {},
    this.bookmarkedIds = const {},
  });

  final List<ArchiveSpecimen> specimens;
  final List<String> recentViewIds;
  final MasteryPolicy policy;
  final bool hasRecordedGameplay;
  final bool isDemoProfile;
  final PublishedArchiveContent content;
  final Map<String, SpecimenStats> specimenStats;
  final Set<String> bookmarkedIds;

  ArchiveSnapshot withPublishedContent(PublishedArchiveContent content) {
    final bundledIds = specimens.map((entry) => entry.id).toSet();
    return ArchiveSnapshot(
      specimens: [
        for (final specimen in specimens)
          if (content.specimens[specimen.id] case final education?)
            ArchiveSpecimen(
              item: specimen.item,
              stats: specimen.stats,
              discoveryState: specimen.discoveryState,
              isBookmarked: specimen.isBookmarked,
              info: specimen.info,
              quizTopics: specimen.quizTopics,
              lastViewedAt: specimen.lastViewedAt,
              education: education,
            )
          else
            specimen,
        for (final item in content.catalog)
          if (!bundledIds.contains(item.id))
            ArchiveSpecimen(
              item: item,
              stats: specimenStats[item.id] ?? SpecimenStats(itemId: item.id),
              discoveryState: policy.evaluate(
                specimenStats[item.id] ?? SpecimenStats(itemId: item.id),
              ),
              isBookmarked: bookmarkedIds.contains(item.id),
              info: const SpecimenSupplementalInfo(),
              quizTopics: const [],
              education: content.specimens[item.id] ?? const {},
            ),
      ],
      recentViewIds: recentViewIds,
      policy: policy,
      hasRecordedGameplay: hasRecordedGameplay,
      isDemoProfile: isDemoProfile,
      content: content,
      specimenStats: specimenStats,
      bookmarkedIds: bookmarkedIds,
    );
  }

  int get totalCount => specimens.length;
  int get discoveredCount => specimens.where((s) => s.isDiscovered).length;
  int get undiscoveredCount => totalCount - discoveredCount;
  int get masteredCount => specimens.where((s) => s.isMastered).length;
  int get bookmarkedCount => specimens.where((s) => s.isBookmarked).length;
  double get completionPercent =>
      totalCount == 0 ? 0 : (discoveredCount * 100.0) / totalCount;

  ArchiveSpecimen? byId(String id) =>
      specimens.where((s) => s.id == id).firstOrNull;

  List<ArchiveSpecimen> forCategory(WasteClassification category) =>
      specimens.where((s) => s.category == category).toList();

  List<ArchiveSpecimen> get recentlyViewed => [
    for (final id in recentViewIds) ?byId(id),
  ];

  List<ArchiveSpecimen> get recentlyDiscovered {
    final list =
        specimens.where((s) => s.stats.lastEncounteredAt != null).toList()
          ..sort(
            (a, b) => b.stats.lastEncounteredAt!.compareTo(
              a.stats.lastEncounteredAt!,
            ),
          );
    return list;
  }

  List<ArchiveSpecimen> get frequentlyMisclassified {
    final list = specimens.where((s) => s.stats.incorrect > 0).toList()
      ..sort((a, b) {
        final cmp = b.stats.incorrect.compareTo(a.stats.incorrect);
        if (cmp != 0) return cmp;
        return (a.stats.accuracy ?? 100).compareTo(b.stats.accuracy ?? 100);
      });
    return list;
  }

  ArchiveSpecimen? get featuredSpecimen {
    if (frequentlyMisclassified.isNotEmpty) {
      return frequentlyMisclassified.first;
    }
    if (recentlyDiscovered.isNotEmpty) return recentlyDiscovered.first;
    return specimens.firstOrNull;
  }
}

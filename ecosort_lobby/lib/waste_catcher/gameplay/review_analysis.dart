import '../../models/level_definition.dart';
import '../../models/sorting_result.dart';
import '../../models/waste_item.dart';

enum ReviewFilter { all, correct, incorrect, missed }

final class CategoryPerformance {
  const CategoryPerformance({
    required this.category,
    required this.encountered,
    required this.correct,
    required this.incorrect,
    required this.missed,
  });

  final WasteClassification category;
  final int encountered;
  final int correct;
  final int incorrect;
  final int missed;

  int get mistakes => incorrect + missed;
  double? get accuracyPercent =>
      encountered == 0 ? null : (correct / encountered * 100).clamp(0, 100);
}

final class ConfusedClassificationPair {
  const ConfusedClassificationPair({
    required this.expected,
    required this.selected,
    required this.count,
  });

  final WasteClassification expected;
  final WasteClassification selected;
  final int count;
}

final class ReviewRecommendation {
  const ReviewRecommendation({
    required this.title,
    required this.message,
    required this.category,
  });

  final String title;
  final String message;
  final WasteClassification? category;
}

final class ReviewAnalysis {
  const ReviewAnalysis({
    required this.totalOutcomes,
    required this.filterCounts,
    required this.categories,
    required this.strongestCategory,
    required this.weakestCategory,
    required this.confusedPairs,
    required this.recommendations,
  });

  final int totalOutcomes;
  final Map<ReviewFilter, int> filterCounts;
  final List<CategoryPerformance> categories;
  final WasteClassification? strongestCategory;
  final WasteClassification? weakestCategory;
  final List<ConfusedClassificationPair> confusedPairs;
  final List<ReviewRecommendation> recommendations;

  factory ReviewAnalysis.fromResult(SortingResult result) {
    final events = result.events;
    var correctCount = 0;
    var incorrectCount = 0;
    var missedCount = 0;

    final catStats = {
      for (final c in WasteClassification.values)
        c: [0, 0, 0, 0], // enc, ok, wrong, miss
    };
    final confusions = <(WasteClassification, WasteClassification), int>{};

    for (final e in events) {
      final bucket = catStats[e.correctBin]!;
      bucket[0]++;
      switch (e.outcome) {
        case SortOutcome.correct:
          correctCount++;
          bucket[1]++;
        case SortOutcome.incorrect:
          incorrectCount++;
          bucket[2]++;
          if (e.selectedBin case final picked?) {
            confusions[(e.correctBin, picked)] =
                (confusions[(e.correctBin, picked)] ?? 0) + 1;
          }
        case SortOutcome.missed:
          missedCount++;
          bucket[3]++;
      }
    }

    final categories = List<CategoryPerformance>.unmodifiable([
      for (final c in WasteClassification.values)
        CategoryPerformance(
          category: c,
          encountered: catStats[c]![0],
          correct: catStats[c]![1],
          incorrect: catStats[c]![2],
          missed: catStats[c]![3],
        ),
    ]);

    // Strongest category requires >= 2 encountered items and > 0 correct sorts
    final eligibleStrong =
        categories.where((c) => c.encountered >= 2 && c.correct > 0).toList()
          ..sort((a, b) {
            final cmp = b.accuracyPercent!.compareTo(a.accuracyPercent!);
            if (cmp != 0) return cmp;
            final sample = b.encountered.compareTo(a.encountered);
            return sample != 0
                ? sample
                : a.category.index.compareTo(b.category.index);
          });
    final strongest = eligibleStrong.firstOrNull?.category;

    // Weakest category requires at least 1 mistake (incorrect or missed)
    final eligibleWeak = categories.where((c) => c.mistakes > 0).toList()
      ..sort((a, b) {
        final cmp = b.mistakes.compareTo(a.mistakes);
        if (cmp != 0) return cmp;
        final accuracy = a.accuracyPercent!.compareTo(b.accuracyPercent!);
        return accuracy != 0
            ? accuracy
            : a.category.index.compareTo(b.category.index);
      });
    final weakest = eligibleWeak.firstOrNull?.category;

    final confusedPairs =
        [
          for (final entry in confusions.entries)
            ConfusedClassificationPair(
              expected: entry.key.$1,
              selected: entry.key.$2,
              count: entry.value,
            ),
        ]..sort((a, b) {
          final count = b.count.compareTo(a.count);
          if (count != 0) return count;
          final expected = a.expected.index.compareTo(b.expected.index);
          return expected != 0
              ? expected
              : a.selected.index.compareTo(b.selected.index);
        });

    final recommendations = _generateRecommendations(
      result: result,
      categories: categories,
      confusedPairs: confusedPairs,
      weakest: weakest,
    );

    return ReviewAnalysis(
      totalOutcomes: events.length,
      filterCounts: Map.unmodifiable({
        ReviewFilter.all: events.length,
        ReviewFilter.correct: correctCount,
        ReviewFilter.incorrect: incorrectCount,
        ReviewFilter.missed: missedCount,
      }),
      categories: categories,
      strongestCategory: strongest,
      weakestCategory: weakest,
      confusedPairs: List.unmodifiable(confusedPairs),
      recommendations: List.unmodifiable(recommendations),
    );
  }
}

List<ReviewRecommendation> _generateRecommendations({
  required SortingResult result,
  required List<CategoryPerformance> categories,
  required List<ConfusedClassificationPair> confusedPairs,
  required WasteClassification? weakest,
}) {
  final recs = <ReviewRecommendation>[];

  if (confusedPairs.isNotEmpty) {
    final top = confusedPairs.first;
    final prefix =
        '${top.count} ${top.expected.label.toLowerCase()} '
        '${top.count == 1 ? "item went" : "items went"} into the ${top.selected.label} bin.';
    recs.add(
      ReviewRecommendation(
        title: 'Classification Improvement',
        message:
            '$prefix Inspect those items and compare their material and condition before your next shift.',
        category: top.expected,
      ),
    );
  }

  final specialPerf = categories.firstWhere(
    (c) => c.category == WasteClassification.special,
  );
  if (specialPerf.incorrect > 0) {
    recs.add(
      const ReviewRecommendation(
        title: 'Special Waste Awareness',
        message: 'Batteries, electronics, lamps, and chemical containers need separate Special Waste collection rather than household bins.',
        category: WasteClassification.special,
      ),
    );
  }

  final firstMiss = result.events
      .where((e) => e.outcome == SortOutcome.missed)
      .firstOrNull;
  if (firstMiss != null) {
    recs.add(
      ReviewRecommendation(
        title: 'Sorting Efficiency',
        message:
            '${result.missed} ${result.missed == 1 ? "item reached" : "items reached"} the bottom unsorted. Inspect the ${firstMiss.itemName.toLowerCase()} to learn its shape, then try grabbing falling items earlier.',
        category: null,
      ),
    );
  }

  if (result.incorrect == 0 && result.missed == 0 && result.events.isNotEmpty) {
    recs.add(
      const ReviewRecommendation(
        title: 'Consistent Segregation',
        message: 'Every recorded item in this shift went into its proper bin. Keep steady accuracy as later levels speed up.',
        category: null,
      ),
    );
  } else if (recs.isEmpty && weakest != null) {
    recs.add(
      ReviewRecommendation(
        title: 'Targeted Practice',
        message:
            'Review the ${weakest.label} items from this attempt to strengthen recognition.',
        category: weakest,
      ),
    );
  }

  return recs.take(3).toList(growable: false);
}

String fallbackDisposalMethod(WasteClassification category) =>
    switch (category) {
      WasteClassification.biodegradable => 'Use a local compost, food-scrap, or yard-waste stream that accepts this item.',
      WasteClassification.recyclable => 'Empty, lightly rinse if needed, keep dry, and place in the designated recycling stream where accepted locally.',
      WasteClassification.residual => 'Secure in the general residual waste bin so contaminated or mixed-layer items do not spoil recycling.',
      WasteClassification.special => 'Check which designated local collection accepts this item and follow its handling instructions.',
    };

String fallbackEnvironmentalImpact(WasteClassification category) =>
    switch (category) {
      WasteClassification.biodegradable => 'Diverting organics into composting returns nutrients to soil and reduces landfill methane.',
      WasteClassification.recyclable => 'Clean recovery reduces raw material extraction and keeps high-value paper, glass, metal, and plastics in circulation.',
      WasteClassification.residual => 'Properly isolating non-recyclable or soiled items protects clean recycling batches from contamination.',
      WasteClassification.special => 'Separate handling prevents heavy metals, batteries, and chemical residues from leaking into soil and waterways.',
    };

String fallbackRecognitionTip(WasteItemDefinition item) =>
    item.recognitionTip ??
    switch (item.category) {
      WasteClassification.biodegradable =>
        'Look for natural plant, food-scrap, or untreated yard origin.',
      WasteClassification.recyclable => 'Check for clean, dry, unsoiled paper, metal, glass, or accepted rigid containers.',
      WasteClassification.residual => 'Look for food-soiled surfaces, hygiene use, or bonded multi-layer wrappers.',
      WasteClassification.special => 'Watch for batteries, electronics, cords, bulbs, or chemical hazard labels.',
    };

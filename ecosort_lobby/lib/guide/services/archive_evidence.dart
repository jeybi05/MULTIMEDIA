import '../../data/local_sorting_progress.dart';
import '../../models/level_definition.dart';
import '../../quiz/quiz_question.dart';
import '../models/archive_models.dart';

class ArchiveEvidenceExtractor {
  const ArchiveEvidenceExtractor();

  Map<String, SpecimenStats> extract(List<SortingReceipt> receipts) {
    final seenSessions = <String>{};
    final accumulators = <String, _MutableStats>{};

    void recordOutcome(
      String itemId, {
      required bool isCorrect,
      required bool isIncorrect,
      required bool isMissed,
      required DateTime at,
    }) {
      if (itemId.trim().isEmpty) return;
      final acc = accumulators.putIfAbsent(itemId, () => _MutableStats(itemId));
      acc.encounters++;
      if (isCorrect) acc.correct++;
      if (isIncorrect) acc.incorrect++;
      if (isMissed) acc.missed++;
      if (acc.lastEncounteredAt == null || at.isAfter(acc.lastEncounteredAt!)) {
        acc.lastEncounteredAt = at;
      }
    }

    for (final receipt in receipts) {
      if (!seenSessions.add(receipt.id)) continue;
      final payload = receipt.result;
      final mode = payload['gameModeId'] as String?;

      if (mode == 'maze' || payload['deliveries'] is List) {
        final deliveries = payload['deliveries'] as List<dynamic>? ?? const [];
        for (final raw in deliveries) {
          if (raw is! Map) continue;
          final itemId = raw['itemId'] as String?;
          final outcome = raw['outcome'] as String?;
          if (itemId == null || outcome == null) continue;
          recordOutcome(
            itemId,
            isCorrect: outcome == 'correct',
            isIncorrect: outcome == 'incorrect',
            isMissed: outcome == 'unfinished',
            at: receipt.at,
          );
        }
      } else if (mode == 'quiz' || payload['outcomes'] is List) {
        final outcomes = payload['outcomes'] as List<dynamic>? ?? const [];
        for (final raw in outcomes) {
          if (raw is! Map) continue;
          final type = raw['type'] as String?;
          final mark = raw['mark'] as String?;
          final specimens = raw['specimens'] as List<dynamic>? ?? const [];
          if (type == null || mark == null) continue;
          if (mark == 'unanswered') continue;

          // Only infer item-level evidence from item-specific challenge types.
          if ((type == 'visual' || type == 'material') && specimens.length == 1) {
            final spec = specimens.first;
            if (spec is Map && spec['id'] is String) {
              recordOutcome(
                spec['id'] as String,
                isCorrect: mark == 'correct',
                isIncorrect: mark == 'incorrect',
                isMissed: false,
                at: receipt.at,
              );
            }
          } else if (type == 'matching' && raw['parts'] is Map) {
            final parts = raw['parts'] as Map;
            for (final entry in parts.entries) {
              final itemId = entry.key;
              final ok = entry.value;
              if (itemId is String && ok is bool) {
                recordOutcome(
                  itemId,
                  isCorrect: ok,
                  isIncorrect: !ok,
                  isMissed: false,
                  at: receipt.at,
                );
              }
            }
          }
        }
      } else if (payload['events'] is List) {
        final events = payload['events'] as List<dynamic>;
        for (final raw in events) {
          if (raw is! Map) continue;
          final itemId = raw['itemId'] as String?;
          final outcome = raw['outcome'] as String?;
          if (itemId == null || outcome == null) continue;
          recordOutcome(
            itemId,
            isCorrect: outcome == 'correct',
            isIncorrect: outcome == 'incorrect',
            isMissed: outcome == 'missed',
            at: receipt.at,
          );
        }
      }
    }

    return {
      for (final entry in accumulators.entries) entry.key: entry.value.freeze(),
    };
  }

  List<LearningRecommendation> recommendations(ArchiveSnapshot snapshot) {
    final list = <LearningRecommendation>[];
    final misclassified = snapshot.frequentlyMisclassified;
    if (misclassified.isNotEmpty) {
      final top = misclassified.first;
      final tip = switch (top.category) {
        WasteClassification.recyclable =>
          'Review ${top.name} and clean-stream preparation before sorting recyclables.',
        WasteClassification.residual =>
          'Review ${top.name} to spot contaminated or multi-layer residual packaging.',
        WasteClassification.special =>
          'Review ${top.name} and safe separate handling for special household waste.',
        WasteClassification.biodegradable =>
          'Review ${top.name} and compostable organic segregation.',
      };
      list.add(
        LearningRecommendation(
          title: 'Practice ${top.name}',
          description:
              '${top.stats.incorrect} incorrect sort${top.stats.incorrect == 1 ? '' : 's'} recorded. $tip',
          category: top.category,
          specimenId: top.id,
        ),
      );
    }

    // Category-level recommendation if any category has weak accuracy
    WasteClassification? weakestCategory;
    double weakestAcc = 101;
    for (final category in WasteClassification.values) {
      final items = snapshot.forCategory(category);
      final correct = items.fold(0, (sum, s) => sum + s.stats.correct);
      final attempts = items.fold(0, (sum, s) => sum + s.stats.attempts);
      if (attempts >= 2) {
        final acc = (correct * 100.0) / attempts;
        if (acc < 85 && acc < weakestAcc) {
          weakestAcc = acc;
          weakestCategory = category;
        }
      }
    }
    if (weakestCategory != null) {
      list.add(
        LearningRecommendation(
          title: 'Review ${weakestCategory.label}',
          description:
              'Current category accuracy is ${weakestAcc.round()}%. Check what belongs and common mistakes.',
          category: weakestCategory,
          topic: switch (weakestCategory) {
            WasteClassification.biodegradable => QuizTopic.organics,
            WasteClassification.recyclable => QuizTopic.materials,
            WasteClassification.residual => QuizTopic.sorting,
            WasteClassification.special => QuizTopic.special,
          },
        ),
      );
    }

    if (list.isEmpty && snapshot.undiscoveredCount > 0) {
      list.add(
        LearningRecommendation(
          title: 'Discover New Specimens',
          description:
              '${snapshot.undiscoveredCount} specimen${snapshot.undiscoveredCount == 1 ? '' : 's'} remain undiscovered. Play Sorting Depot, Living Maze, or Field Laboratory to log them.',
        ),
      );
    }

    return list;
  }
}

class _MutableStats {
  _MutableStats(this.itemId);
  final String itemId;
  int encounters = 0;
  int correct = 0;
  int incorrect = 0;
  int missed = 0;
  DateTime? lastEncounteredAt;

  SpecimenStats freeze() => SpecimenStats(
    itemId: itemId,
    encounters: encounters,
    correct: correct,
    incorrect: incorrect,
    missed: missed,
    lastEncounteredAt: lastEncounteredAt,
  );
}

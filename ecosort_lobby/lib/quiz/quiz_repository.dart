import 'dart:math';

import '../data/mock_waste_catalog.dart';
import '../data/waste_item_repository.dart';
import '../models/waste_item.dart';
import 'quiz_bank.dart';
import 'quiz_levels.dart';
import 'quiz_question.dart';

abstract interface class QuizQuestionRepository {
  List<QuizRound> select(QuizLevel level, Random random);
  QuizRound practice(String id, Random random);
}

final class QuizRound {
  QuizRound(this.question, Map<String, WasteItemDefinition> specimens, Random random)
      : specimens = Map.unmodifiable(specimens),
        options = List.unmodifiable(switch (question.task) {
          ChoiceTask(:final options) => question.kind == QuizKind.truth ? options : (options.toList()..shuffle(random)),
          MatchTask(:final destinations) => destinations.toList()..shuffle(random),
          SequenceTask() => const <QuizOption>[],
        }),
        itemOrder = List.unmodifiable(specimens.keys.toList()..shuffle(random)),
        initialOrder = List.unmodifiable(switch (question.task) {
          SequenceTask task => _initialSequence(task, random),
          _ => const <String>[],
        });

  final QuizQuestion question;
  final Map<String, WasteItemDefinition> specimens;
  final List<QuizOption> options;
  final List<String> itemOrder, initialOrder;

  WasteItemDefinition? get specimen => specimens[question.itemId];
  String label(String id) => switch (question.task) {
    ChoiceTask(:final options) => options.firstWhere((option) => option.id == id).label,
    MatchTask(:final destinations) => destinations.firstWhere((option) => option.id == id).label,
    SequenceTask(:final steps) => steps.firstWhere((step) => step.id == id).label,
  };

  static List<String> _initialSequence(SequenceTask task, Random random) {
    final shuffled = task.steps.map((step) => step.id).toList()..shuffle(random);
    for (var attempt = 0; attempt <= task.acceptedOrders.length; attempt++) {
      if (!task.grade(QuizOrder(shuffled)).correct) return shuffled;
      shuffled.shuffle(random);
    }
    final working = <String>[];
    List<String>? find() {
      if (working.length == shuffled.length) {
        return task.grade(QuizOrder(working)).correct ? null : working.toList();
      }
      for (final id in shuffled) {
        if (working.contains(id)) continue;
        working.add(id);
        final order = find();
        working.removeLast();
        if (order != null) return order;
      }
      return null;
    }
    return find() ?? (throw const FormatException('Sequence has no unsolved arrangement.'));
  }
}

final class LocalQuizQuestionRepository implements QuizQuestionRepository {
  LocalQuizQuestionRepository(Iterable<QuizQuestion> questions, this.catalog)
      : questions = List.unmodifiable(questions);

  final List<QuizQuestion> questions;
  final WasteItemRepository catalog;

  late final _questionsById = {for (final question in questions) question.id: question};
  late final _itemIds = <String>{
    for (final question in questions) ..._specimenIds(question),
  };
  late final _items = {for (final item in catalog.resolve(_itemIds.toList())) item.id: item};
  late final _bankErrors = validate();

  List<String> validate({Set<String>? assets}) {
    final errors = <String>[];
    final ids = <String>{};
    for (final question in questions) {
      void issue(String reason) => errors.add('${question.id}: $reason');
      if (!ids.add(question.id) || question.id.trim().isEmpty) issue('duplicate or empty stable ID');
      if (question.prompt.trim().isEmpty || question.explanation.trim().isEmpty) issue('missing prompt or explanation');
      if (question.difficulty < 1 || question.difficulty > 3 || question.version < 1) issue('invalid content metadata');
      for (final id in _specimenIds(question)) {
        final item = _items[id];
        if (item == null) {
          issue('unknown catalog specimen $id');
        } else if (assets != null && !assets.contains(item.asset)) {
          issue('missing specimen asset ${item.asset}');
        }
      }
      if (assets != null && question.art != null && !assets.contains(question.art)) issue('missing artwork ${question.art}');
      switch (question.task) {
        case ChoiceTask(:final options, :final answer):
          if (question.kind == QuizKind.matching || question.kind == QuizKind.sequence) issue('wrong task shape');
          if (!_validOptions(options) || !options.any((value) => value.id == answer)) issue('invalid options or answer key');
          if (question.kind == QuizKind.truth &&
              (options.length != 2 || !options.map((option) => option.id).toSet().containsAll(['true','false']))) {
            issue('true-or-false needs the two canonical IDs');
          }
          if (question.kind == QuizKind.scenario && (options.length < 3 || question.art == null)) issue('scenario needs at least three actions and an illustration');
          if (question.kind == QuizKind.visual || question.kind == QuizKind.material) {
            final material = question.kind == QuizKind.material;
            final item = _items[question.itemId];
            final expected = material ? item?.mazeMaterial?.name : item?.category.name;
            final schema = (material ? materialOptions : generalOptions).map((option) => option.id).toSet();
            if (expected != answer || options.length != schema.length || !schema.containsAll(options.map((option) => option.id))) {
              issue('specimen key or classification system does not match shared catalog');
            }
          }
        case MatchTask(:final destinations, :final answers, :final materials):
          if (question.kind != QuizKind.matching || answers.length < 2 || answers.length > 6 ||
              !_validOptions(destinations)) {
            issue('invalid matching structure');
          }
          for (final entry in answers.entries) {
            final item = _items[entry.key];
            final expected = materials ? item?.mazeMaterial?.name : item?.category.name;
            if (expected != entry.value || !destinations.any((option) => option.id == entry.value)) {
              issue('invalid mapping for ${entry.key}');
            }
          }
        case SequenceTask(:final steps, :final acceptedOrders):
          final stepIds = steps.map((step) => step.id).toSet();
          final permutations = _factorial(steps.length.clamp(0, 6));
          if (question.kind != QuizKind.sequence || !_validOptions(steps) || steps.length < 3 || steps.length > 6 ||
              acceptedOrders.isEmpty || acceptedOrders.any((order) => order.length != stepIds.length ||
                !order.toSet().containsAll(stepIds)) ||
              acceptedOrders.map((order) => order.join('\u0000')).toSet().length != acceptedOrders.length ||
              acceptedOrders.length >= permutations) {
            issue('invalid sequence or accepted alternative');
          }
      }
    }
    return errors;
  }

  Iterable<String> _specimenIds(QuizQuestion question) sync* {
    if (question.itemId case final id?) yield id;
    if (question.task case MatchTask(:final answers)) yield* answers.keys;
  }

  bool _validOptions(List<QuizOption> values) => values.length >= 2 &&
      values.map((value) => value.id).toSet().length == values.length &&
      values.map((value) => value.label.trim().toLowerCase()).toSet().length == values.length &&
      values.every((value) => value.id.trim().isNotEmpty && value.label.trim().isNotEmpty);

  int _factorial(int number) => number <= 1 ? 1 : number * _factorial(number - 1);

  QuizRound _round(QuizQuestion question, Random random) => QuizRound(question, Map.unmodifiable({
    for (final id in _specimenIds(question)) id: _items[id]!,
  }), random);

  void _requireValidBank() {
    if (_bankErrors.isNotEmpty) throw FormatException(_bankErrors.join('\n'));
  }

  @override
  List<QuizRound> select(QuizLevel level, Random random) {
    _requireValidBank();
    final count = level.slots.length;
    if (count == 0 || level.energy < 1 || level.minimumCorrect < 1 || level.minimumCorrect > count ||
        level.minimumAccuracy < 0 || level.minimumAccuracy > 100 ||
        level.target < 0 || level.target > count * level.rules.correct ||
        (level.seconds != null && level.seconds! <= 0)) {
      throw FormatException('Invalid mission rules for ${level.definition.id}.');
    }
    final used = <String>{};
    final topicCounts = <QuizTopic,int>{};
    final stage = level.definition.stage!.order;
    final chosen = <int,QuizQuestion>{};
    // Reserve constrained slots first so a broad slot cannot take a required specimen.
    final indices = List.generate(count, (index) => index)..sort((a,b) {
      int specificity(QuizSlot slot) => (slot.tag == null ? 0 : 2) + (slot.topic == null ? 0 : 1);
      final difference = specificity(level.slots[b]) - specificity(level.slots[a]);
      return difference == 0 ? a.compareTo(b) : difference;
    });
    for (final index in indices) {
      final slot = level.slots[index];
      final eligible = questions.where((question) => question.active && question.kind == slot.kind &&
        !used.contains(question.id) &&
        (slot.tag == null || question.tag == slot.tag) &&
        (slot.topic == null || question.topic == slot.topic) &&
        (question.difficulty <= 2 || stage >= 2 || question.kind == QuizKind.sequence)).toList();
      if (eligible.isEmpty) throw FormatException('No eligible questions for ${level.definition.id} slot $index.');
      final lowest = eligible.map((question) => topicCounts[question.topic] ?? 0).reduce(min);
      final balanced = eligible.where((question) => (topicCounts[question.topic] ?? 0) == lowest).toList();
      final question = balanced[random.nextInt(balanced.length)];
      chosen[index] = question;
      used.add(question.id);
      topicCounts.update(question.topic, (count) => count + 1, ifAbsent: () => 1);
    }
    return List.unmodifiable([for (var index = 0; index < count; index++) _round(chosen[index]!, random)]);
  }

  @override
  QuizRound practice(String id, Random random) {
    _requireValidBank();
    final question = _questionsById[id];
    if (question == null || !question.active) throw FormatException('Unknown practice question $id.');
    return _round(question, random);
  }
}

final defaultQuizRepository = LocalQuizQuestionRepository(localQuizQuestions, defaultWasteItemRepository);


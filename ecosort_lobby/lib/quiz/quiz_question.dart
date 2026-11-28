enum QuizKind {
  visual('Waste identification'),
  material('Material recognition'),
  truth('True or false'),
  scenario('Field scenario'),
  matching('Matching'),
  sequence('Sequence');

  const QuizKind(this.label);
  final String label;
}

enum QuizTopic {
  sorting('Waste segregation'),
  materials('Material recovery'),
  organics('Organics'),
  special('Special waste'),
  prevention('Waste prevention'),
  coast('Waterways & cleanup'),
  collection('Collection systems');

  const QuizTopic(this.label);
  final String label;
}

class QuizOption {
  const QuizOption(this.id, this.label);
  final String id, label;
}

sealed class QuizResponse {
  const QuizResponse();
  Object toJson();
}

class QuizChoice extends QuizResponse {
  const QuizChoice(this.option);
  final String option;
  @override
  Object toJson() => option;
}

class QuizMatches extends QuizResponse {
  QuizMatches(Map<String, String> assignments) : assignments = Map.unmodifiable(assignments);
  final Map<String, String> assignments;
  @override
  Object toJson() => assignments;
}

class QuizOrder extends QuizResponse {
  QuizOrder(Iterable<String> steps) : steps = List.unmodifiable(steps);
  final List<String> steps;
  @override
  Object toJson() => steps;
}

sealed class QuizTask {
  const QuizTask();
  bool accepts(QuizResponse response);
  QuizGrade grade(QuizResponse response);
  String expectedFor(String id);
  QuizResponse get answerKey;
}

class ChoiceTask extends QuizTask {
  ChoiceTask(Iterable<QuizOption> options, this.answer) : options = List.unmodifiable(options);
  final List<QuizOption> options;
  final String answer;
  @override
  bool accepts(QuizResponse response) => response is QuizChoice &&
      options.any((option) => option.id == response.option);
  @override
  QuizGrade grade(QuizResponse response) => QuizGrade({
    'choice': response is QuizChoice && response.option == answer,
  });
  @override
  String expectedFor(String _) => answer;
  @override
  QuizResponse get answerKey => QuizChoice(answer);
}

class MatchTask extends QuizTask {
  MatchTask(Iterable<QuizOption> destinations, Map<String, String> answers, {required this.materials})
      : destinations = List.unmodifiable(destinations), answers = Map.unmodifiable(answers);
  final List<QuizOption> destinations;
  /// Shared catalog item ID to destination ID. Several items may share a destination.
  final Map<String, String> answers;
  final bool materials;
  @override
  bool accepts(QuizResponse response) => response is QuizMatches &&
      response.assignments.length == answers.length &&
      response.assignments.entries.every((entry) =>
          answers.containsKey(entry.key) && destinations.any((option) => option.id == entry.value));
  @override
  QuizGrade grade(QuizResponse response) => QuizGrade({
    for (final entry in answers.entries)
      entry.key: response is QuizMatches && response.assignments[entry.key] == entry.value,
  });
  @override
  String expectedFor(String id) => answers[id]!;
  @override
  QuizResponse get answerKey => QuizMatches(answers);
}

class SequenceTask extends QuizTask {
  SequenceTask(Iterable<QuizOption> steps, Iterable<Iterable<String>> acceptedOrders)
      : steps = List.unmodifiable(steps),
        acceptedOrders = List.unmodifiable(acceptedOrders.map(List<String>.unmodifiable));
  final List<QuizOption> steps;
  final List<List<String>> acceptedOrders;
  @override
  bool accepts(QuizResponse response) => response is QuizOrder &&
      response.steps.length == steps.length &&
      response.steps.toSet().containsAll(steps.map((step) => step.id));
  @override
  QuizGrade grade(QuizResponse response) {
    final submitted = response is QuizOrder ? response.steps : const <String>[];
    var best = <String, bool>{};
    var bestScore = -1;
    for (final order in acceptedOrders) {
      final parts = {
        for (final (index, id) in order.indexed)
          id: submitted.length > index && submitted[index] == id,
      };
      final score = parts.values.where((value) => value).length;
      if (score > bestScore) { best = parts; bestScore = score; }
    }
    return QuizGrade(best);
  }
  @override
  String expectedFor(String id) => acceptedOrders.first.indexOf(id).toString();
  @override
  QuizResponse get answerKey => QuizOrder(acceptedOrders.first);
}

class QuizGrade {
  QuizGrade(Map<String, bool> parts) : parts = Map.unmodifiable(parts);
  final Map<String, bool> parts;
  bool get correct => parts.isNotEmpty && parts.values.every((value) => value);
  int get correctParts => parts.values.where((value) => value).length;
}

class QuizQuestion {
  const QuizQuestion({
    required this.id, required this.kind, required this.topic, required this.difficulty,
    required this.prompt, required this.task, required this.explanation,
    this.itemId, this.art, this.tag, this.active = true, this.version = 1,
  });

  final String id, prompt, explanation;
  final QuizKind kind;
  final QuizTopic topic;
  final int difficulty, version;
  final QuizTask task;
  final String? itemId, art, tag;
  final bool active;
}


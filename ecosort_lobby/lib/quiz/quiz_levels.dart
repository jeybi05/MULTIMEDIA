import '../models/level_definition.dart';
import 'quiz_question.dart';

const quizHall = 'assets/art/quiz/laboratory.jpg';
const quizStages = [
  CampaignStage('quiz-foundations', 'Research Foundations', 1, 'assets/art/quiz/foundations.jpg'),
  CampaignStage('quiz-materials', 'Material Discovery', 2, 'assets/art/quiz/materials.jpg'),
  CampaignStage('quiz-fieldwork', 'Environmental Investigation', 3, 'assets/art/quiz/fieldwork.jpg'),
  CampaignStage('quiz-mastery', 'Eco Research Mastery', 4, 'assets/art/quiz/mastery.jpg'),
];

typedef QuizSlot = ({QuizKind kind, QuizTopic? topic, String? tag});
QuizSlot _slot(QuizKind kind, {QuizTopic? topic, String? tag}) => (kind: kind, topic: topic, tag: tag);

class QuizLevel {
  const QuizLevel({
    required this.definition, required this.slots, required this.minimumCorrect,
    required this.minimumAccuracy, required this.target, required this.energy, required this.xp,
    required this.seconds, required this.rules, this.partialScores = false,
  });

  final LevelDefinition definition;
  final List<QuizSlot> slots;
  final int minimumCorrect, minimumAccuracy, target, energy, xp;
  final int? seconds;
  final SortingRules rules;
  final bool partialScores;
}

const _v = QuizKind.visual;
const _m = QuizKind.material;
const _t = QuizKind.truth;
const _s = QuizKind.scenario;
const _p = QuizKind.matching;
const _o = QuizKind.sequence;

final quizLevels = List<QuizLevel>.unmodifiable([
  _level(1, 'First Research Mission', [_v,_t,_v,_s,_t], 'Identify everyday specimens and choose responsible disposal.'),
  _level(2, 'Know Your Waste', [_v,_s,_v,_t,_p], 'Compare familiar items and build your first specimen matches.'),
  _level(3, 'Four Waste Classifications', [_v,_v,_p,_v,_s,_t], 'Use the four general waste classifications.'),
  _level(4, 'Everyday Eco Decisions', [_s,_t,_s,_o,_p,_v], 'Choose practical actions and order a simple procedure.'),
  _level(5, 'Foundation Assessment', [_v,_t,_s,_p,_o,_s], 'Put everyday sorting and prevention skills together.'),
  _level(6, 'Paper Investigation', [_m,_m,_t,_p,_s,_o], 'Investigate clean paper, coatings, and collection.', tags: ['paper','paper']),
  _level(7, 'Organic Discovery', [_m,_t,_m,_s,_o,_p], 'Recognize organics and choose an accepted route.', tags: ['organic','organic'], topic: QuizTopic.organics),
  _level(8, 'Plastic and Glass Analysis', [_m,_m,_m,_p,_s,_o], 'Distinguish rigid plastic and accepted glass containers.', tags: ['plastic','glass','plastic']),
  _level(9, 'Metal Recovery', [_m,_t,_m,_p,_s,_o,_v], 'Identify metal packaging and prepare it for recovery.', tags: ['metal','metal']),
  _level(10, 'Material Classification Challenge', [_m,_m,_p,_m,_s,_t,_o], 'Use the five material categories across a mixed bench.'),
  _level(11, 'Household Investigation', [_s,_v,_s,_p,_o,_t,_s], 'Apply source segregation and safe collection at home.', topic: QuizTopic.special),
  _level(12, 'School Eco Mission', [_s,_t,_s,_p,_o,_v,_s], 'Analyze school waste and prevent contamination.', topic: QuizTopic.prevention),
  _level(13, 'Community Cleanup', [_s,_o,_t,_s,_p,_v,_s], 'Select safe steps for shared cleanup work.', topic: QuizTopic.collection),
  _level(14, 'Coastal Protection', [_s,_t,_o,_s,_p,_m,_s], 'Investigate litter and safe action near waterways.', topic: QuizTopic.coast),
  _level(15, 'Environmental Case Study', [_s,_p,_v,_s,_o,_t,_m,_s], 'Combine field decisions with material evidence.'),
  _level(16, 'Advanced Material Analysis', [_m,_p,_m,_o,_v,_t,_s,_p], 'Audit related specimens using two classification systems.'),
  _level(17, 'Research Cross-Examination', [_t,_v,_p,_o,_s,_m,_t,_p], 'Distinguish assumptions from evidence under time pressure.'),
  _level(18, 'Environmental Decision Lab', [_s,_p,_o,_s,_m,_t,_o,_v], 'Choose and order actions in multi-step cases.', topic: QuizTopic.prevention),
  _level(19, 'Eco Research Expert', [_m,_s,_t,_p,_o,_v,_s,_p,_o], 'Complete layered tasks while protecting research energy.'),
  _level(20, 'Tideglass Research Master', [_v,_m,_t,_s,_p,_o,_p,_s,_o,_m], 'Complete a full laboratory assessment across all six challenge types.'),
]);

QuizLevel? quizLevelFor(String id) => quizLevels.where((level) => level.definition.id == id).firstOrNull;

QuizLevel _level(int number, String title, List<QuizKind> recipe, String description, {
  List<String> tags = const [], QuizTopic? topic,
}) {
  final stage = quizStages[(number - 1) ~/ 5];
  final accuracy = switch (stage.order) { 1 => 60, 2 => 66, 3 => 70, _ => 75 };
  final correct = (recipe.length * accuracy / 100).ceil();
  final seconds = number < 4 ? null : recipe.fold(14, (total, kind) =>
      total + switch (kind) {_p || _o => 27, _s => 21, _ => 13});
  var materialSlot = 0;
  var scenarioSlot = 0;
  return QuizLevel(
    definition: LevelDefinition(
      id: 'quiz-l$number', title: title, description: description,
      difficulty: const ['Beginner','Intermediate','Advanced','Expert'][stage.order - 1],
      objectives: ['Submit all ${recipe.length} answers', 'At least $correct correct · $accuracy% accuracy',
        'Earn ${correct * 100} points', if (seconds != null) '$seconds seconds of answer time'],
      stage: stage, prerequisiteIds: [if (number > 1) 'quiz-l${number - 1}'],
    ),
    slots: List.unmodifiable([
      for (final kind in recipe)
        if (kind == _m && materialSlot < tags.length)
          _slot(kind, tag: tags[materialSlot++])
        else if (kind == _s && topic != null && scenarioSlot++ == 0)
          _slot(kind, topic: topic)
        else _slot(kind),
    ]),
    minimumCorrect: correct, minimumAccuracy: accuracy, target: correct * 100,
    energy: stage.order < 3 ? 5 : stage.order == 3 ? 4 : 3,
    xp: 90 + (number - 1) * 10, seconds: seconds,
    rules: SortingRules(incorrectPenalty: 0, comboMultipliers: number < 4 ? const {} : const {3:1.2, 5:1.5}),
  );
}


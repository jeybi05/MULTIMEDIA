import 'dart:math';

import 'package:ecosort/data/mock_waste_catalog.dart';
import 'package:ecosort/quiz/quiz_bank.dart';
import 'package:ecosort/quiz/quiz_levels.dart';
import 'package:ecosort/quiz/quiz_question.dart';
import 'package:ecosort/quiz/quiz_repository.dart';
import 'package:ecosort/quiz/quiz_session.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('bank assets, stable IDs, shared classification and all six question types are valid', () async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    expect(defaultQuizRepository.validate(assets: manifest.listAssets().toSet()), isEmpty);
    expect(localQuizQuestions.length, greaterThanOrEqualTo(120));
    expect(localQuizQuestions.map((question) => question.kind).toSet(), QuizKind.values.toSet());
    expect(localQuizQuestions.where((question) => question.kind == QuizKind.material)
        .any((question) => ['battery','mask','phone'].contains(question.itemId)), isFalse);
  });

  test('all 20 missions select unique valid questions and award a perfect first clear', () {
    expect(quizLevels.length, 20);
    for (final level in quizLevels) {
      final first = defaultQuizRepository.select(level, Random(42));
      final again = defaultQuizRepository.select(level, Random(42));
      expect(first.map((round) => round.question.id), again.map((round) => round.question.id));
      for (final seed in [0, 7, 21, 81]) {
        final rounds = defaultQuizRepository.select(level, Random(seed));
        expect(rounds.map((round) => round.question.id).toSet().length, level.slots.length);
        final session = QuizSession(level: level, rounds: rounds, random: Random(seed));
        for (final round in rounds) {
          final task = round.question.task;
          if (task is SequenceTask) expect(task.grade(QuizOrder(round.initialOrder)).correct, isFalse);
          expect(session.submit(round.question.id, task.answerKey), isTrue);
          expect(session.submit(round.question.id, task.answerKey), isFalse);
          session.next();
        }
        expect(session.result?.completed, isTrue, reason: level.definition.id);
        expect(session.result?.stars, 3);
        expect(session.result?.accuracy, 100);
        expect(session.result?.xp, level.xp);
        expect(session.result?.outcomes.length, rounds.length);
        session.dispose();
      }
    }
  });

  test('incomplete maps, forged moves and duplicate sequence steps are rejected', () {
    final round = defaultQuizRepository.practice('match-paper-test', Random(1));
    final task = round.question.task as MatchTask;
    expect(task.answers.values.toSet().length, lessThan(task.answers.length));
    expect(task.accepts(QuizMatches({'office-paper': 'recyclable'})), isFalse);
    expect(task.accepts(QuizMatches({...task.answers, 'office-paper':'fake'})), isFalse);
    expect(task.grade(task.answerKey).correct, isTrue);
    final sequence = defaultQuizRepository.practice('order-batch-card', Random(3)).question.task as SequenceTask;
    expect(sequence.accepts(QuizOrder(List.filled(sequence.steps.length, sequence.steps.first.id))), isFalse);
    final alternatives = SequenceTask(sequence.steps, [
      sequence.acceptedOrders.first, sequence.acceptedOrders.first.reversed,
    ]);
    expect(alternatives.grade(QuizOrder(sequence.acceptedOrders.first.reversed)).correct, isTrue);
  });

  test('mission clock freezes on feedback and pause, then records unanswered work on timeout', () {
    final level = quizLevels[3];
    final rounds = defaultQuizRepository.select(level, Random(1));
    final game = QuizSession(level: level, rounds: rounds, random: Random(0));
    game.advance(const Duration(seconds: 2));
    game.submit(game.round.question.id, game.round.question.task.answerKey);
    final left = game.timeLeft;
    game.advance(const Duration(seconds: 20));
    expect(game.timeLeft, left);
    game.pause();
    game.advance(const Duration(seconds: 20));
    game.resume();
    expect(game.phase, QuizPhase.feedback);
    game.next();
    expect(game.submit(rounds.first.question.id, rounds.first.question.task.answerKey), isFalse);
    game.advance(game.timeLeft!);
    final result = game.result!;
    expect(result.failure, QuizFailure.time);
    expect(result.correct, 1);
    expect(result.count(QuizMark.unanswered), rounds.length - 1);
    expect(result.outcomes.skip(1).every((outcome) => outcome.response == null), isTrue);
    expect(result.accuracy, 100);
    expect(result.xp, 0);
    expect(() => result.outcomes.clear(), throwsUnsupportedError);
    game.resume();
    game.next();
    expect(game.result, same(result));
    game.dispose();
  });

  test('bad bank data fails validation before play', () {
    final specimen = localQuizQuestions.first;
    final bank = LocalQuizQuestionRepository([specimen, specimen,
      QuizQuestion(id:'broken', kind:QuizKind.visual, topic:QuizTopic.special,
        difficulty:0, prompt:'', explanation:'', itemId:'ghost',
        task: ChoiceTask([const QuizOption('same','A'),const QuizOption('same','A')], 'wrong')),
    ], defaultWasteItemRepository);
    expect(bank.validate(), hasLength(greaterThanOrEqualTo(5)));
    expect(() => bank.select(quizLevels.first, Random(0)), throwsFormatException);
  });
}


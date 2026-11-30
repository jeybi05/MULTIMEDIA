import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/sorting_result.dart';
import 'quiz_levels.dart';
import 'quiz_question.dart';
import 'quiz_repository.dart';

enum QuizPhase { answering, feedback, paused, complete, failed, abandoned }
enum QuizFailure { time, energy, objectives }
enum QuizMark { correct, incorrect, unanswered }

class QuizOutcome {
  const QuizOutcome({
    required this.round, required this.response, required this.grade,
    required this.points, required this.energyChange, required this.timeSpent,
  });
  final QuizRound round;
  final QuizResponse? response;
  final QuizGrade? grade;
  final int points, energyChange;
  final Duration timeSpent;
  QuizMark get mark => response == null ? QuizMark.unanswered :
      grade!.correct ? QuizMark.correct : QuizMark.incorrect;

  Map<String, Object?> toJson() {
    final question = round.question;
    final task = question.task;
    final choices = task is SequenceTask ? task.steps : round.options;
    return {
      'questionId': question.id, 'version': question.version,
      'type': question.kind.name, 'topic': question.topic.name, 'prompt': question.prompt,
      'mark': mark.name, 'response': response?.toJson(),
      'expected': task.answerKey.toJson(),
      if (task is SequenceTask) 'acceptedOrders': task.acceptedOrders,
      'parts': grade?.parts, 'points': points, 'energyChange': energyChange,
      'elapsedMs': timeSpent.inMilliseconds, 'explanation': question.explanation,
      'art': ?question.art,
      'options': [for (final option in choices) {'id': option.id, 'label': option.label}],
      'specimens': [for (final item in round.specimens.values) {
        'id': item.id, 'name': item.name, 'asset': item.asset,
        'explanation': item.explanation, 'recognitionTip': ?item.recognitionTip,
        'disposalMethod': ?item.disposalMethod,
      }],
    };
  }
}

class QuizResult {
  QuizResult({required this.levelId, required this.stageId, required this.sessionId,
    required this.startedAt, required this.endedAt, required this.elapsed,
    required this.score, required this.energy, required this.bestStreak, required this.stars,
    required this.xp, required this.failure, required Iterable<QuizOutcome> outcomes,
    this.practice = false, this.configurationVersion, this.quizVersion}) : outcomes = List.unmodifiable(outcomes);

  final String levelId, stageId, sessionId;
  final DateTime startedAt, endedAt;
  final Duration elapsed;
  final int score, energy, bestStreak, stars, xp;
  final bool practice;
  final int? configurationVersion, quizVersion;
  final QuizFailure? failure;
  final List<QuizOutcome> outcomes;

  bool get completed => failure == null;
  int count(QuizMark mark) => outcomes.where((outcome) => outcome.mark == mark).length;
  int get correct => count(QuizMark.correct);
  int get answered => outcomes.length - count(QuizMark.unanswered);
  double get accuracy => sortingAccuracy(correct, answered);

  Map<String,Object?> toJson() => {
    'gameModeId': 'quiz', 'stageId': stageId,
    'configurationVersion': ?configurationVersion, 'quizVersion': ?quizVersion,
    'startedAt': startedAt.toIso8601String(), 'durationMs': elapsed.inMilliseconds,
    'energy': energy, 'bestStreak': bestStreak, 'accuracy': accuracy,
    'failureReason': failure?.name, 'outcomes': outcomes.map((outcome) => outcome.toJson()).toList(),
  };
}

class QuizSession extends ChangeNotifier {
  QuizSession({
    required this.level, required Iterable<QuizRound> rounds, required Random random,
    this.practice = false, this.configurationVersion, this.quizVersion, DateTime Function()? now,
  }) : rounds = List.unmodifiable(rounds), energy = level.energy, _now = now ?? DateTime.now,
       _sessionId = newCampaignSessionId() {
    if (this.rounds.isEmpty || (!practice && this.rounds.length != level.slots.length)) {
      throw const FormatException('Mission question count does not match its definition.');
    }
    _startedAt = _now();
  }

  final QuizLevel level;
  final List<QuizRound> rounds;
  final bool practice;
  final int? configurationVersion, quizVersion;
  final DateTime Function() _now;
  final String _sessionId;
  late final DateTime _startedAt;
  final _outcomes = <QuizOutcome>[];
  QuizPhase _phase = QuizPhase.answering;
  QuizPhase _beforePause = QuizPhase.answering;
  QuizResult? _result;
  Duration elapsed = Duration.zero, _questionElapsed = Duration.zero;
  int index = 0, score = 0, energy, streak = 0, bestStreak = 0, correct = 0;

  QuizPhase get phase => _phase;
  QuizResult? get result => _result;
  QuizRound get round => rounds[index];
  QuizOutcome? get latest => _outcomes.lastOrNull;
  double get accuracy => sortingAccuracy(correct, _outcomes.where((event) => event.response != null).length);
  Duration? get timeLeft => level.seconds == null || practice ? null : Duration(seconds: level.seconds!) - elapsed;

  void advance(Duration delta) {
    if (_phase != QuizPhase.answering || delta <= Duration.zero) return;
    final left = timeLeft;
    final step = left != null && delta > left ? left : delta;
    elapsed += step;
    _questionElapsed += step;
    if (timeLeft == Duration.zero) _finish(QuizFailure.time);
    notifyListeners();
  }

  bool submit(String questionId, QuizResponse answer) {
    if (_phase != QuizPhase.answering || round.question.id != questionId ||
        !round.question.task.accepts(answer)) {
      return false;
    }
    final rules = level.rules;
    final grade = round.question.task.grade(answer);
    final previousScore = score;
    final previousEnergy = energy;
    if (grade.correct) {
      streak++;
      bestStreak = max(bestStreak, streak);
      correct++;
      final threshold = rules.comboMultipliers.keys.where((threshold) => streak >= threshold).fold(0, max);
      score += (rules.correct * (rules.comboMultipliers[threshold] ?? 1)).round();
    } else {
      streak = 0;
      energy = max(0, energy - rules.incorrectLifeCost);
      final partial = level.partialScores && grade.parts.length > 1
        ? (rules.correct * grade.correctParts / grade.parts.length).floor() : 0;
      score = max(0, score + partial - rules.incorrectPenalty);
    }
    _outcomes.add(QuizOutcome(round: round, response: answer, grade: grade,
      points: score - previousScore, energyChange: energy - previousEnergy, timeSpent: _questionElapsed));
    _phase = QuizPhase.feedback;
    notifyListeners();
    return true;
  }

  void next() {
    if (_phase != QuizPhase.feedback) return;
    if (practice && latest!.mark != QuizMark.correct) {
      _finish(QuizFailure.objectives);
    } else if (energy == 0) {
      _finish(QuizFailure.energy);
    } else if (index + 1 == rounds.length) {
      final passed = practice || (correct >= level.minimumCorrect &&
          accuracy >= level.minimumAccuracy && score >= level.target);
      _finish(passed ? null : QuizFailure.objectives);
    } else {
      index++;
      _questionElapsed = Duration.zero;
      _phase = QuizPhase.answering;
    }
    notifyListeners();
  }

  void pause() {
    if (_phase != QuizPhase.answering && _phase != QuizPhase.feedback) return;
    _beforePause = _phase;
    _phase = QuizPhase.paused;
    notifyListeners();
  }

  void resume() {
    if (_phase != QuizPhase.paused) return;
    _phase = _beforePause;
    notifyListeners();
  }

  void abandon() {
    if (_result != null || _phase == QuizPhase.abandoned) return;
    _phase = QuizPhase.abandoned;
    notifyListeners();
  }

  void _finish(QuizFailure? failure) {
    if (_result != null || _phase == QuizPhase.abandoned) return;
    for (var remaining = _outcomes.length; remaining < rounds.length; remaining++) {
      _outcomes.add(QuizOutcome(round: rounds[remaining], response: null, grade: null,
        points: 0, energyChange: 0, timeSpent: remaining == index ? _questionElapsed : Duration.zero));
    }
    final stars = failure != null || practice ? 0 :
        correct == rounds.length && energy == level.energy ? 3 :
        accuracy >= max(85, level.minimumAccuracy) && energy >= 2 ? 2 : 1;
    _result = QuizResult(
      levelId: level.definition.id, stageId: level.definition.stage?.id ?? 'quiz-practice',
      sessionId: _sessionId,
      startedAt: _startedAt, endedAt: _now(), elapsed: elapsed, score: score,
      energy: energy, bestStreak: bestStreak, stars: stars, xp: stars == 0 ? 0 : level.xp,
      failure: failure, outcomes: _outcomes, practice: practice,
      configurationVersion: configurationVersion, quizVersion: quizVersion,
    );
    _phase = failure == null ? QuizPhase.complete : QuizPhase.failed;
  }
}


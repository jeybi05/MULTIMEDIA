import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../theme/game_theme.dart';
import '../ui/outpost_style.dart';
import '../waste_catcher/gameplay/sorting_audio.dart';
import 'quiz_console.dart';
import 'quiz_levels.dart';
import 'quiz_session.dart';
import 'quiz_repository.dart';
import 'quiz_style.dart';

const _lessons = [
  (
    'Welcome to Field Laboratory',
    'Inspect specimens and solve environmental challenges. Each submitted response leads to a short research note that explains the answer.',
    <String>[],
  ),
  (
    'Inspect a specimen',
    'Tap the specimen display to zoom. Choose the general waste stream used by Tideglass, then submit.',
    ['visual-banana'],
  ),
  (
    'Identify its material',
    'Use the specimen’s main material group. Material questions and general sorting questions use separate categories.',
    ['material-aluminum'],
  ),
  (
    'Test a claim',
    'Read the whole statement before choosing True or False.',
    ['claim-symbols'],
  ),
  (
    'Solve a field case',
    'Use the situation and its collection instructions to choose the best action.',
    ['case-used-battery'],
  ),
  (
    'Match the specimens',
    'Tap a specimen then a destination, or hold and drag. Reassign or remove matches before you submit.',
    ['match-starter'],
  ),
  (
    'Arrange the workflow',
    'Drag the step grips or use the arrows to put the steps in order.',
    ['order-batch-card'],
  ),
  (
    'Read the instruments',
    'A fully correct response earns points and can build your streak. A wrong answer costs one energy. Timed missions spend answer time only while you work on a question.',
    <String>[],
  ),
  (
    'Practice research mission',
    'Complete three challenges using the same controls as a campaign mission.',
    ['visual-tissue', 'match-paper-test', 'order-weigh-station'],
  ),
  (
    'Ready for the laboratory',
    'Your training is complete. Use the specimen deck and the research notes to reason through each new mission.',
    <String>[],
  ),
];

class QuizTutorialScreen extends StatefulWidget {
  const QuizTutorialScreen({
    required this.canPlay,
    required this.onComplete,
    this.repository,
    super.key,
  });
  final bool canPlay;
  final Future<void> Function() onComplete;
  final QuizQuestionRepository? repository;

  @override
  State<QuizTutorialScreen> createState() => _QuizTutorialScreenState();
}

class _QuizTutorialScreenState extends State<QuizTutorialScreen> {
  final _audio = SortingAudio();
  var _index = 0;
  QuizSession? _practice;
  bool _saving = false, _saved = false, _saveFailed = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_prepare());
  }

  Future<void> _prepare() async {
    await _audio.prepare();
    if (mounted) setState(() {});
  }

  void _go(int index) {
    _audio.cue('button');
    final ids = _lessons[index].$3;
    _practice?.dispose();
    setState(() {
      _index = index;
      _practice = null;
      _error = null;
      if (ids.isNotEmpty) {
        try {
          final random = Random(index + 91);
          final questions = widget.repository ?? defaultQuizRepository;
          _practice = QuizSession(
            level: quizLevels.first,
            random: random,
            practice: true,
            rounds: ids.map((id) => questions.practice(id, random)),
          );
        } on FormatException catch (error) {
          debugPrint('Field Laboratory tutorial unavailable: $error');
          _error = 'This practice exercise could not be loaded.';
        }
      }
    });
    if (index == _lessons.length - 1) unawaited(_record());
  }

  Future<void> _record() async {
    if (_saved || _saving) return;
    setState(() {
      _saving = true;
      _saveFailed = false;
    });
    try {
      await widget.onComplete();
      _saved = true;
    } catch (_) {
      _saveFailed = true;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _back() {
    if (_index == 0) {
      Navigator.pop(context, false);
    } else {
      _go(_index - 1);
    }
  }

  @override
  void dispose() {
    _practice?.dispose();
    _audio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lesson = _lessons[_index];
    final practice = _practice;
    final finalLesson = _index == _lessons.length - 1;
    final feedback = practice?.phase == QuizPhase.feedback
        ? practice?.latest
        : null;
    return PopScope<bool>(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        backgroundColor: labDark,
        appBar: outpostAppBar(
          context,
          title: 'Lab Training',
          leading: BackButton(onPressed: _back),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, widget.canPlay),
              key: const ValueKey('quiz-skip'),
              child: const Text(
                'Skip Tutorial',
                style: TextStyle(color: labAccent),
              ),
            ),
          ],
        ),
        body: OutpostBackdrop(
          child: SafeArea(
            top: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 550),
                child: practice == null
                    ? ListView(
                        padding: const EdgeInsets.all(14),
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(17),
                            child: const SizedBox(
                              height: 183,
                              child: LabArt(quizHall),
                            ),
                          ),
                          const SizedBox(height: 14),
                          _LessonHeading(
                            number: _index,
                            title: lesson.$1,
                            body: lesson.$2,
                          ),
                          const SizedBox(height: 13),
                          if (_error case final error?)
                            Text(
                              error,
                              style: const TextStyle(color: labWrong),
                            ),
                          if (_saveFailed)
                            TextButton(
                              onPressed: _record,
                              child: const Text(
                                'Training could not save. Try again.',
                              ),
                            ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(14, 4, 14, 0),
                            child: _LessonHeading(
                              number: _index,
                              title: lesson.$1,
                              body: lesson.$2,
                              compact: true,
                            ),
                          ),
                          Expanded(
                            child: QuizConsole(
                              key: ValueKey((practice, practice.index)),
                              round: practice.round,
                              feedback: feedback,
                              reducedMotion: _audio.reducedMotion,
                              nextLabel: feedback?.mark == QuizMark.incorrect
                                  ? 'Retry Practice'
                                  : practice.index + 1 == practice.rounds.length
                                  ? 'Continue'
                                  : 'Next Practice Question',
                              onInteract: () =>
                                  _audio.cue('button', tactile: true),
                              onSubmit: (answer) {
                                if (!practice.submit(
                                  practice.round.question.id,
                                  answer,
                                )) {
                                  return;
                                }
                                _audio.cue(
                                  practice.latest?.mark == QuizMark.correct
                                      ? 'correct'
                                      : 'incorrect',
                                  tactile: true,
                                );
                                setState(() {});
                              },
                              onNext: () {
                                if (feedback?.mark == QuizMark.incorrect) {
                                  _go(_index);
                                } else {
                                  practice.next();
                                  if (practice.result?.completed == true) {
                                    _go(_index + 1);
                                  } else {
                                    setState(() {});
                                  }
                                }
                              },
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
        bottomNavigationBar: practice != null
            ? null
            : SafeArea(
                top: false,
                minimum: const EdgeInsets.fromLTRB(14, 6, 14, 9),
                child: LabAction(
                  finalLesson
                      ? (widget.canPlay
                            ? 'Start Playing'
                            : 'Return to Campaign')
                      : _error == null
                      ? 'Continue'
                      : 'Retry Practice',
                  key: const ValueKey('quiz-training-continue'),
                  onPress: _saving
                      ? null
                      : () {
                          if (_error != null) {
                            _go(_index);
                          } else if (finalLesson) {
                            Navigator.pop(context, widget.canPlay);
                          } else {
                            _go(_index + 1);
                          }
                        },
                ),
              ),
      ),
    );
  }
}

class _LessonHeading extends StatelessWidget {
  const _LessonHeading({
    required this.number,
    required this.title,
    this.body,
    this.compact = false,
  });
  final int number;
  final String title;
  final String? body;
  final bool compact;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'TRAINING ${number + 1} / ${_lessons.length}',
        style: outpostLabel(11, color: labGold),
      ),
      const SizedBox(height: 5),
      OutpostTitle(title, size: compact ? 21 : 29),
      if (body case final copy?) ...[
        const SizedBox(height: 7),
        Text(
          copy,
          style: GameType.text(15, height: 1.28, color: GameColors.muted),
        ),
      ],
    ],
  );
}

import 'package:flutter/material.dart';

import '../theme/game_theme.dart';
import 'quiz_challenge.dart';
import 'quiz_question.dart';
import 'quiz_report.dart';
import 'quiz_repository.dart';
import 'quiz_session.dart';
import 'quiz_style.dart';

class QuizConsole extends StatefulWidget {
  const QuizConsole({
    required this.round,
    required this.feedback,
    required this.onSubmit,
    required this.onNext,
    required this.onInteract,
    required this.reducedMotion,
    this.nextLabel = 'Next Question',
    super.key,
  });

  final QuizRound round;
  final QuizOutcome? feedback;
  final ValueChanged<QuizResponse> onSubmit;
  final VoidCallback onNext, onInteract;
  final bool reducedMotion;
  final String nextLabel;

  @override
  State<QuizConsole> createState() => _QuizConsoleState();
}

class _QuizConsoleState extends State<QuizConsole> {
  late QuizResponse? _draft = widget.round.question.kind == QuizKind.sequence
      ? QuizOrder(widget.round.initialOrder)
      : null;
  final _scroll = ScrollController();

  @override
  void didUpdateWidget(covariant QuizConsole oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.feedback != widget.feedback) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scroll.hasClients) _scroll.jumpTo(0);
      });
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final feedback = widget.feedback;
    final draft = _draft;
    final canSubmit =
        draft != null && widget.round.question.task.accepts(draft);
    final reducedMotion =
        widget.reducedMotion || MediaQuery.disableAnimationsOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Scrollbar(
            controller: _scroll,
            child: SingleChildScrollView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 16),
              child: feedback == null
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        QuizWorkstation(
                          round: widget.round,
                          reducedMotion: reducedMotion,
                        ),
                        const SizedBox(height: 13),
                        QuizInput(
                          round: widget.round,
                          draft: draft,
                          onDraft: (response) =>
                              setState(() => _draft = response),
                          onInteract: widget.onInteract,
                        ),
                      ],
                    )
                  : TweenAnimationBuilder<double>(
                      duration: reducedMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 170),
                      tween: Tween(begin: .66, end: 1),
                      builder: (_, value, child) =>
                          Opacity(opacity: value, child: child),
                      child: Container(
                        decoration: labSurface(
                          context,
                          edge: quizMarkTint(feedback.mark),
                        ),
                        padding: const EdgeInsets.all(15),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Semantics(
                              liveRegion: true,
                              child: Row(
                                children: [
                                  Icon(
                                    feedback.mark == QuizMark.correct
                                        ? Icons.check_circle_outline
                                        : Icons.info_outline,
                                    size: 23,
                                    color: quizMarkTint(feedback.mark),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      quizMarkLabel(feedback.mark),
                                      style: GameType.text(
                                        24,
                                        weight: 840,
                                        color: quizMarkTint(feedback.mark),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              widget.round.specimen?.name ??
                                  widget.round.question.kind.label,
                              style: GameType.text(
                                15,
                                weight: 730,
                                color: labGold,
                              ),
                            ),
                            if (feedback.grade case final grade?
                                when grade.parts.length > 1)
                              Text(
                                '${grade.correctParts} / ${grade.parts.length} parts correct',
                                style: GameType.text(
                                  14,
                                  color: GameColors.muted,
                                ),
                              ),
                            const SizedBox(height: 9),
                            QuizAnswerEvidence(event: feedback),
                          ],
                        ),
                      ),
                    ),
            ),
          ),
        ),
        DecoratedBox(
          decoration: const BoxDecoration(
            color: labDark,
            border: Border(top: BorderSide(color: labLine)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
            child: LabAction(
              feedback != null
                  ? widget.nextLabel
                  : switch (widget.round.question.kind) {
                      QuizKind.matching => 'Submit Matches',
                      QuizKind.sequence => 'Submit Order',
                      _ => 'Submit Answer',
                    },
              key: ValueKey(feedback == null ? 'quiz-submit' : 'quiz-next'),
              icon: feedback == null
                  ? Icons.fact_check_outlined
                  : Icons.arrow_forward_rounded,
              onPress: feedback != null
                  ? widget.onNext
                  : canSubmit
                  ? () => widget.onSubmit(draft)
                  : null,
            ),
          ),
        ),
      ],
    );
  }
}

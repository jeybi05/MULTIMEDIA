import 'package:flutter/material.dart';

import '../ui/waste_artwork.dart';

import '../models/waste_item.dart';
import '../theme/game_theme.dart';
import '../ui/outpost_style.dart';
import 'quiz_levels.dart';
import 'quiz_question.dart';
import 'quiz_repository.dart';
import 'quiz_style.dart';

class QuizWorkstation extends StatelessWidget {
  const QuizWorkstation({
    required this.round,
    required this.reducedMotion,
    super.key,
  });
  final QuizRound round;
  final bool reducedMotion;

  void _inspect(BuildContext context, WasteItemDefinition item) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: labPanel,
      sheetAnimationStyle:
          reducedMotion || MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
      builder: (context) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Specimen inspection',
                      style: GameType.text(19, weight: 820),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close inspection',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              SizedBox(
                height: (MediaQuery.sizeOf(context).height * .44).clamp(
                  170.0,
                  420.0,
                ),
                child: InteractiveViewer(
                  maxScale: 4,
                  child: Center(
                    child: Image(
                      image: wasteArtworkProvider(item.asset),
                      semanticLabel: item.name,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
              Text(
                'Pinch to zoom',
                style: GameType.text(13, color: GameColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final question = round.question;
    final item = round.specimen;
    final showcase = item != null || question.art != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showcase)
          ClipRRect(
            borderRadius: BorderRadius.circular(17),
            child: Stack(
              children: [
                Positioned.fill(
                  child: LabArt(
                    question.art ?? quizHall,
                    shade: .86,
                    alignment: Alignment.centerRight,
                  ),
                ),
                if (item != null)
                  Semantics(
                    label: 'Inspect specimen. ${item.name}',
                    button: true,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        key: const ValueKey('quiz-inspect'),
                        onTap: () => _inspect(context, item),
                        child: SizedBox(
                          height: 144,
                          width: double.infinity,
                          child: Stack(
                            children: [
                              Center(
                                child: SizedBox.square(
                                  dimension: 130,
                                  child: CustomPaint(
                                    painter: const LabDial(),
                                    child: Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Image(
                                        image: wasteArtworkProvider(item.asset),
                                        fit: BoxFit.contain,
                                        excludeFromSemantics: true,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const Positioned(
                                right: 9,
                                bottom: 9,
                                child: _InspectBadge(),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  const SizedBox(height: 119, width: double.infinity),
              ],
            ),
          ),
        if (showcase) const SizedBox(height: 10),
        Row(
          children: [
            Icon(quizIcon(question.kind), size: 17, color: labGold),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                question.kind.label.toUpperCase(),
                style: outpostLabel(12, color: labGold),
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        Semantics(
          header: true,
          child: Text(
            question.prompt,
            style: GameType.text(22, height: 1.17, weight: 825),
          ),
        ),
      ],
    );
  }
}

class _InspectBadge extends StatelessWidget {
  const _InspectBadge();
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: labDark,
      border: Border.all(color: labLine),
      borderRadius: BorderRadius.circular(9),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Icon(Icons.zoom_in_rounded, size: 22, color: labAccent),
    ),
  );
}

class QuizInput extends StatefulWidget {
  const QuizInput({
    required this.round,
    required this.draft,
    required this.onDraft,
    required this.onInteract,
    super.key,
  });
  final QuizRound round;
  final QuizResponse? draft;
  final ValueChanged<QuizResponse?> onDraft;
  final VoidCallback onInteract;

  @override
  State<QuizInput> createState() => _QuizInputState();
}

class _QuizInputState extends State<QuizInput> {
  String? _heldItem;

  void _setAnswer(QuizResponse? response) {
    widget.onInteract();
    widget.onDraft(response);
  }

  @override
  Widget build(BuildContext context) => switch (widget.round.question.task) {
    ChoiceTask() => _choice(),
    MatchTask() => _matching(),
    SequenceTask() => _sequence(),
  };

  Widget _choice() {
    final draft = widget.draft;
    final active = draft is QuizChoice ? draft.option : null;
    final truth = widget.round.question.kind == QuizKind.truth;
    Widget button(int index, QuizOption option) {
      final isSelected = active == option.id;
      return _AnswerSurface(
        key: ValueKey('quiz-option-${option.id}'),
        selected: isSelected,
        onTap: () => _setAnswer(QuizChoice(option.id)),
        child: Row(
          children: [
            _Token(
              truth
                  ? (option.id == 'true' ? '✓' : '×')
                  : String.fromCharCode(65 + index),
              highlighted: isSelected,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                option.label,
                style: GameType.text(15, weight: 690, height: 1.2),
              ),
            ),
            if (isSelected)
              const Icon(
                Icons.check_circle_outline,
                color: labAccent,
                size: 18,
              ),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, box) {
        final inline =
            truth &&
            box.maxWidth >= 270 &&
            MediaQuery.textScalerOf(context).scale(16) <= 24;
        final controls = [
          for (final (index, option) in widget.round.options.indexed)
            button(index, option),
        ];
        if (inline) {
          return Row(
            children: [
              Expanded(child: controls.first),
              const SizedBox(width: 8),
              Expanded(child: controls.last),
            ],
          );
        }
        return Column(
          children: [
            for (final control in controls)
              Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: control,
              ),
          ],
        );
      },
    );
  }

  Widget _matching() {
    final round = widget.round;
    final draft = widget.draft;
    final assignments = draft is QuizMatches
        ? draft.assignments
        : const <String, String>{};
    final held = _heldItem;
    void assign(String id, QuizOption destination) {
      if (!round.specimens.containsKey(id)) return;
      _setAnswer(QuizMatches({...assignments, id: destination.id}));
      setState(() => _heldItem = null);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Select a specimen, then tap a destination. You can also hold and drag.',
          style: GameType.text(13, color: GameColors.muted, height: 1.23),
        ),
        const SizedBox(height: 9),
        for (final id in round.itemOrder)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: LongPressDraggable<String>(
              data: id,
              feedback: Material(
                color: labPanel,
                borderRadius: BorderRadius.circular(9),
                child: Padding(
                  padding: const EdgeInsets.all(9),
                  child: Text(
                    round.specimens[id]!.name,
                    style: GameType.text(13, color: labAccent),
                  ),
                ),
              ),
              child: _AnswerSurface(
                key: ValueKey('quiz-specimen-$id'),
                selected: held == id,
                onTap: () {
                  widget.onInteract();
                  setState(() => _heldItem = held == id ? null : id);
                },
                child: Row(
                  children: [
                    Image(
                      image: wasteArtworkProvider(round.specimens[id]!.asset),
                      width: 39,
                      height: 34,
                      excludeFromSemantics: true,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            round.specimens[id]!.name,
                            style: GameType.text(14, weight: 750),
                          ),
                          if (assignments[id] case final assigned?)
                            Text(
                              round.label(assigned),
                              style: GameType.text(12, color: labAccent),
                            )
                          else
                            Text(
                              held == id
                                  ? 'Select a destination'
                                  : 'Unassigned',
                              style: GameType.text(12, color: GameColors.muted),
                            ),
                        ],
                      ),
                    ),
                    if (assignments.containsKey(id))
                      IconButton(
                        tooltip:
                            'Remove assignment for ${round.specimens[id]!.name}',
                        onPressed: () => _setAnswer(
                          QuizMatches({...assignments}..remove(id)),
                        ),
                        icon: const Icon(Icons.close_rounded, size: 18),
                      ),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 6,
          runSpacing: 5,
          children: [
            for (final bay in round.options)
              DragTarget<String>(
                onWillAcceptWithDetails: (details) =>
                    round.specimens.containsKey(details.data),
                onAcceptWithDetails: (details) => assign(details.data, bay),
                builder: (context, candidates, _) => OutlinedButton(
                  key: ValueKey('quiz-match-${bay.id}'),
                  onPressed: held == null ? null : () => assign(held, bay),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    foregroundColor: labAccent,
                    disabledForegroundColor: GameColors.muted,
                    backgroundColor: candidates.isEmpty
                        ? labPanel
                        : OutpostColors.selected,
                    side: BorderSide(color: held == null ? labLine : labAccent),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  child: Text(bay.label),
                ),
              ),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          '${assignments.length} / ${round.itemOrder.length} assigned',
          style: GameType.text(13, color: labCool),
        ),
      ],
    );
  }

  Widget _sequence() {
    final draft = widget.draft;
    final ids = draft is QuizOrder ? draft.steps : widget.round.initialOrder;
    void reorder(int from, int to) {
      final order = ids.toList();
      final step = order.removeAt(from);
      order.insert(to, step);
      _setAnswer(QuizOrder(order));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Hold a grip to drag, or use the arrows to position each step.',
          style: GameType.text(13, color: GameColors.muted),
        ),
        const SizedBox(height: 8),
        ReorderableListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          itemCount: ids.length,
          onReorderItem: reorder,
          itemBuilder: (context, index) {
            final id = ids[index];
            return Padding(
              key: ValueKey(id),
              padding: const EdgeInsets.only(bottom: 6),
              child: DecoratedBox(
                decoration: labSurface(context),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 2, 4),
                  child: Row(
                    children: [
                      ReorderableDelayedDragStartListener(
                        index: index,
                        child: SizedBox(
                          width: 39,
                          height: 48,
                          child: Center(
                            child: _Token('${index + 1}', highlighted: false),
                          ),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          widget.round.label(id),
                          style: GameType.text(14, weight: 680, height: 1.21),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Move step ${index + 1} up',
                        key: ValueKey('quiz-step-up-$index'),
                        onPressed: index == 0
                            ? null
                            : () => reorder(index, index - 1),
                        icon: const Icon(Icons.keyboard_arrow_up, size: 20),
                      ),
                      IconButton(
                        tooltip: 'Move step ${index + 1} down',
                        key: ValueKey('quiz-step-down-$index'),
                        onPressed: index + 1 == ids.length
                            ? null
                            : () => reorder(index, index + 1),
                        icon: const Icon(Icons.keyboard_arrow_down, size: 20),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _Token extends StatelessWidget {
  const _Token(this.text, {required this.highlighted});
  final String text;
  final bool highlighted;
  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
    decoration: BoxDecoration(
      color: highlighted ? labAccent : labDark,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: labLine),
    ),
    alignment: Alignment.center,
    child: Text(
      text,
      style: GameType.text(
        14,
        weight: 820,
        color: highlighted ? labDark : labAccent,
      ),
    ),
  );
}

class _AnswerSurface extends StatelessWidget {
  const _AnswerSurface({
    required this.selected,
    required this.onTap,
    required this.child,
    super.key,
  });
  final bool selected;
  final VoidCallback onTap;
  final Widget child;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: Material(
      color: selected ? OutpostColors.selected : labPanel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selected ? labAccent : labLine,
          width: selected ? 1.6 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 50),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
          child: child,
        ),
      ),
    ),
  );
}

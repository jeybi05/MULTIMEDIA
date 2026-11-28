import 'package:flutter/material.dart';

import '../../models/sorting_result.dart';
import '../../theme/game_theme.dart';
import '../../ui/outpost_style.dart';
import '../../ui/game_controls.dart';
import '../../ui/game_glyph.dart';
import 'sorting_session.dart';

class SortingHud extends StatelessWidget {
  const SortingHud({
    required this.session,
    required this.number,
    required this.onPause,
    super.key,
  });
  final SortingSession session;
  final int number;
  final VoidCallback onPause;

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      border: Border.all(color: OutpostColors.metal),
      borderRadius: BorderRadius.circular(17),
      color: GameColors.surface,
    ),
    child: Stack(
      children: [
        if (session.level.stage case final stage?)
          Positioned.fill(
            child: Image.asset(
              stage.art,
              fit: BoxFit.cover,
              alignment: Alignment.center,
              excludeFromSemantics: true,
            ),
          ),
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xF3072026),
                  Color(0xA60A2328),
                  Color(0xEC081E24),
                ],
              ),
            ),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 7, 2),
              child: Row(
                children: [
                  Container(
                    height: 39,
                    width: 39,
                    alignment: Alignment.center,
                    decoration: outpostGlass(
                      context,
                      radius: 9,
                      selected: true,
                    ),
                    child: Text(
                      number.toString().padLeft(2, '0'),
                      style: outpostLabel(20, color: OutpostColors.lime),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          session.level.stage?.name.toUpperCase() ??
                              'SORTING DEPOT',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: outpostLabel(11, color: GameColors.gold),
                        ),
                        OutpostTitle(
                          session.level.title,
                          size: 19,
                          maxLines: 2,
                        ),
                      ],
                    ),
                  ),
                  GamePressable(
                    key: const ValueKey('pause-sorting'),
                    label: 'Pause',
                    onPressed: onPause,
                    child: const SizedBox.square(
                      dimension: 48,
                      child: Center(
                        child: Icon(
                          Icons.pause_rounded,
                          color: OutpostColors.lime,
                          size: 30,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            ListenableBuilder(
              listenable: session,
              builder: (context, _) {
                final seconds = (session.timeLeft.inMilliseconds / 1000).ceil();
                final tint = seconds <= 10
                    ? const Color(0xFFFF8B78)
                    : GameColors.orange;
                final target = session.settings.targetScore ?? 0;
                return Padding(
                  padding: const EdgeInsets.fromLTRB(9, 2, 9, 7),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          _Dial(
                            'SCORE',
                            '${compactNumber(session.score)} / ${compactNumber(target)}',
                            GameColors.gold,
                          ),
                          _Dial(
                            'TIME',
                            '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}',
                            tint,
                          ),
                          _Dial(
                            'LIVES',
                            '${session.remainingLives}',
                            session.remainingLives <= 1
                                ? const Color(0xFFFF8B78)
                                : GameColors.mint,
                          ),
                          _Dial(
                            'ACCURACY',
                            session.processed == 0
                                ? '—'
                                : '${session.accuracy.round()}%',
                            GameColors.ink,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          minHeight: 3,
                          value: target <= 0
                              ? 1
                              : (session.score / target).clamp(0, 1),
                          backgroundColor: const Color(0xFF26464C),
                          color: GameColors.orange,
                          semanticsLabel: 'Target score progress',
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ],
    ),
  );
}

class _Dial extends StatelessWidget {
  const _Dial(this.label, this.value, this.color);
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        children: [
          SizedBox(
            height: 16,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: outpostLabel(11, color: GameColors.muted),
                ),
              ),
            ),
          ),
          SizedBox(
            height: 22,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  style: GameType.text(17, weight: 830, color: color),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class SortingTelemetry extends StatelessWidget {
  const SortingTelemetry(this.session, {super.key});
  final SortingSession session;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: session,
    builder: (context, _) {
      final latest = session.latest;
      final age = latest == null ? null : session.elapsed - latest.elapsed;
      final recent = age != null && age < const Duration(milliseconds: 3400);
      final outside = session.invalidReleaseAt;
      final invalid =
          outside != null &&
          session.elapsed - outside < const Duration(milliseconds: 1400) &&
          (latest == null || outside > latest.elapsed);
      final accuracy = session.settings.requiredAccuracyPercent?.round() ?? 0;
      final (signal, detail, tint, glyph) = switch ((
        invalid,
        recent ? latest : null,
      )) {
        (true, _) => (
          'Outside the bins',
          'Release inside a marked opening.',
          GameColors.orange,
          Glyph.compass,
        ),
        (
          _,
          SortingEvent(
            outcome: SortOutcome.correct,
            :final scoreChange,
            :final selectedBin,
          ),
        ) =>
          (
            'Sorted correctly  +$scoreChange',
            selectedBin!.label,
            GameColors.mint,
            Glyph.check,
          ),
        (
          _,
          SortingEvent(
            outcome: SortOutcome.incorrect,
            :final itemName,
            :final correctBin,
          ),
        ) =>
          (
            'Wrong bin',
            '$itemName → ${correctBin.label}',
            const Color(0xFFFF9281),
            Glyph.catcher,
          ),
        (_, SortingEvent(outcome: SortOutcome.missed, :final itemName)) => (
          'Missed waste',
          '$itemName slipped past the sorting deck.',
          GameColors.orange,
          Glyph.history,
        ),
        _ => (
          'Shift objective',
          '${session.settings.minimumProcessed} items · $accuracy% accuracy · target score',
          GameColors.gold,
          Glyph.compass,
        ),
      };

      return Container(
        padding: const EdgeInsets.fromLTRB(10, 6, 10, 7),
        decoration: BoxDecoration(
          color: const Color(0xFF102B32),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF3B5C5B)),
        ),
        child: Column(
          children: [
            Row(
              children: [
                GameGlyph(glyph, size: 18, color: tint),
                const SizedBox(width: 6),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      signal,
                      style: GameType.text(14, weight: 820, color: tint),
                    ),
                  ),
                ),
                if (session.hasCombo)
                  Text(
                    '${session.combo}× combo',
                    style: outpostLabel(12, color: GameColors.gold),
                  ),
              ],
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: SizedBox(
                height: 18,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    detail,
                    style: GameType.text(12, color: GameColors.muted),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                _Dial('SORTED', '${session.correct}', GameColors.mint),
                _Dial('WRONG', '${session.incorrect}', const Color(0xFFFF9281)),
                _Dial('MISSED', '${session.missed}', GameColors.gold),
              ],
            ),
          ],
        ),
      );
    },
  );
}

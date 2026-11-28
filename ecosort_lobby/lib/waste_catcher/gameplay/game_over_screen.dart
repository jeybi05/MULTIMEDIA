import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/level_definition.dart';
import '../../models/lobby_data.dart';
import '../../models/sorting_result.dart';
import '../../theme/game_theme.dart';
import '../../ui/outpost_style.dart';
import '../../ui/game_controls.dart';
import '../../ui/game_glyph.dart';
import '../../ui/waste_bin_badge.dart';
import 'sorting_audio.dart';
import 'sorting_overlays.dart';

const shiftEndedBannerArt = 'assets/art/arena/shift_ended.jpg';

class GameOverOverlay extends StatefulWidget {
  const GameOverOverlay({
    required this.launch,
    required this.result,
    required this.saved,
    required this.saveFailed,
    required this.retrySave,
    required this.audio,
    required this.onRestart,
    required this.onExit,
    this.onReview,
    super.key,
  });

  final PlayRecommendation launch;
  final SortingResult result;
  final SavedSortingRun? saved;
  final bool saveFailed;
  final VoidCallback retrySave;
  final SortingAudio audio;
  final VoidCallback onRestart;
  final VoidCallback onExit;
  final VoidCallback? onReview;

  @override
  State<GameOverOverlay> createState() => _GameOverOverlayState();
}

class _GameOverOverlayState extends State<GameOverOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 680),
  );
  bool _reviewing = false;
  bool _acting = false;

  bool get _reducedMotion =>
      widget.audio.reducedMotion || MediaQuery.disableAnimationsOf(context);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_reducedMotion) {
        _controller.value = 1.0;
      } else {
        _controller.forward();
      }
    });
  }

  void _trigger(VoidCallback action) {
    if (_acting) return;
    _acting = true;
    widget.audio.cue('button');
    action();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.result;
    final level = widget.launch.level;
    final stageName = level.definition?.stage?.name ?? 'Sorting Depot';
    final reason = _resolveFailureReason(result, level.definition?.settings);

    return Stack(
      fit: StackFit.expand,
      children: [
        const ModalBarrier(dismissible: false, color: Color(0xE0031319)),
        SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    final t = _reducedMotion
                        ? 1.0
                        : Curves.easeOutCubic.transform(_controller.value);
                    return Opacity(
                      opacity: t,
                      child: Transform.translate(
                        offset: Offset(0, (1 - t) * 14),
                        child: child,
                      ),
                    );
                  },
                  child: Container(
                    width: double.infinity,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFF19363D), Color(0xFF091E24)],
                      ),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: GameColors.orange.withValues(alpha: .64),
                        width: 1.3,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0xC2000B11),
                          blurRadius: 28,
                          offset: Offset(0, 10),
                        ),
                      ],
                    ),
                    child: _reviewing
                        ? Padding(
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                            child: _MistakeReviewBody(
                              result: result,
                              onBack: () {
                                widget.audio.cue('button');
                                setState(() => _reviewing = false);
                              },
                            ),
                          )
                        : _GameOverBody(
                            launch: widget.launch,
                            result: result,
                            saved: widget.saved,
                            saveFailed: widget.saveFailed,
                            retrySave: widget.retrySave,
                            stageName: stageName,
                            reason: reason,
                            onTryAgain: () => _trigger(widget.onRestart),
                            onExit: () => _trigger(widget.onExit),
                            onReview: () {
                              widget.audio.cue('button');
                              if (widget.onReview case final open?) {
                                open();
                              } else {
                                setState(() => _reviewing = true);
                              }
                            },
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _GameOverBody extends StatelessWidget {
  const _GameOverBody({
    required this.launch,
    required this.result,
    required this.saved,
    required this.saveFailed,
    required this.retrySave,
    required this.stageName,
    required this.reason,
    required this.onTryAgain,
    required this.onExit,
    required this.onReview,
  });

  final PlayRecommendation launch;
  final SortingResult result;
  final SavedSortingRun? saved;
  final bool saveFailed;
  final VoidCallback retrySave;
  final String stageName;
  final _FailureSummary reason;
  final VoidCallback onTryAgain;
  final VoidCallback onExit;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    final settings = launch.level.definition?.settings;
    final targetScore = settings?.targetScore ?? 0;
    final reqAccuracy = settings?.requiredAccuracyPercent;
    final minProcessed = settings?.minimumProcessed ?? 0;
    final prevBest = saved?.previousBestScore ?? launch.level.personalBestScore;
    final prevStars = saved?.previousStars ?? launch.level.stars;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DepotStandbyHeader(
          modeName: launch.mode.game.name,
          stageName: stageName,
          levelNumber: launch.level.number,
          levelTitle: launch.level.title,
          reason: reason,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(15, 12, 15, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ObjectiveProgressCard(
                result: result,
                targetScore: targetScore,
                requiredAccuracy: reqAccuracy,
                minimumProcessed: minProcessed,
              ),
              const SizedBox(height: 10),
              _PerformanceSummaryCard(
                result: result,
                previousBest: prevBest,
                previousStars: prevStars,
              ),
              const SizedBox(height: 10),
              _FailureAnalysisCard(
                result: result,
                targetScore: targetScore,
                reason: reason,
              ),
              const SizedBox(height: 12),
              if (saveFailed) ...[
                TextButton(
                  onPressed: retrySave,
                  child: const Text('Could not record attempt. Tap to retry'),
                ),
                const SizedBox(height: 4),
              ],
              GameAction(
                'Try Again',
                key: const ValueKey('gameover-try-again'),
                tint: GameColors.orange,
                onPressed: onTryAgain,
                branded: true,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _GameOverSecondaryButton(
                      key: const ValueKey('gameover-review-mistakes'),
                      label: 'Review (${result.events.length})',
                      icon: Icons.fact_check_outlined,
                      tint: GameColors.gold,
                      onTap: onReview,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _GameOverSecondaryButton(
                      key: const ValueKey('gameover-return-campaign'),
                      label: 'Level Selection',
                      icon: Icons.map_outlined,
                      tint: GameColors.mint,
                      onTap: onExit,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DepotStandbyHeader extends StatelessWidget {
  const _DepotStandbyHeader({
    required this.modeName,
    required this.stageName,
    required this.levelNumber,
    required this.levelTitle,
    required this.reason,
  });

  final String modeName;
  final String stageName;
  final int levelNumber;
  final String levelTitle;
  final _FailureSummary reason;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 158,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            shiftEndedBannerArt,
            fit: BoxFit.cover,
            alignment: Alignment.center,
            excludeFromSemantics: true,
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.0, 0.45, 1.0],
                colors: [
                  Color(0x6606181E),
                  Color(0xA6081D24),
                  Color(0xFA142E35),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xCC3B251E),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: const Color(0xFFF6A192).withValues(alpha: .65),
                        ),
                      ),
                      child: Text(
                        'SHIFT INCOMPLETE',
                        style: outpostLabel(
                          9.5,
                          color: const Color(0xFFF6A192),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${modeName.toUpperCase()} · ${stageName.toUpperCase()}',
                        textAlign: TextAlign.right,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: outpostLabel(10, color: GameColors.gold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Shift Ended',
                  style: GameType.text(26, weight: 900, height: 1.05),
                ),
                Text(
                  'Level $levelNumber · $levelTitle',
                  style: GameType.text(
                    13,
                    color: GameColors.muted,
                    weight: 680,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(reason.icon, size: 15, color: GameColors.orange),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        reason.headline,
                        style: GameType.text(
                          12.5,
                          weight: 780,
                          color: GameColors.orange,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ObjectiveProgressCard extends StatelessWidget {
  const _ObjectiveProgressCard({
    required this.result,
    required this.targetScore,
    required this.requiredAccuracy,
    required this.minimumProcessed,
  });

  final SortingResult result;
  final int targetScore;
  final double? requiredAccuracy;
  final int minimumProcessed;

  @override
  Widget build(BuildContext context) {
    final scoreRatio = targetScore <= 0
        ? 1.0
        : (result.score / targetScore).clamp(0.0, 1.0);
    final scorePct = (scoreRatio * 100).round();
    final remainingScore = math.max(0, targetScore - result.score);
    final accMet =
        requiredAccuracy == null || result.accuracy >= requiredAccuracy!;
    final countMet =
        minimumProcessed <= 0 || result.processed >= minimumProcessed;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: const Color(0xC2071D23),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: GameColors.orange.withValues(alpha: .38)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'MISSION OBJECTIVES',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: outpostLabel(10, color: GameColors.gold),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  remainingScore == 0
                      ? 'Score target met'
                      : '${compactNumber(remainingScore)} pts short',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GameType.text(
                    11.5,
                    weight: 740,
                    color: remainingScore == 0
                        ? GameColors.mint
                        : GameColors.orange,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Score ${compactNumber(result.score)} / ${compactNumber(targetScore)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GameType.text(13, weight: 780),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$scorePct%',
                style: GameType.text(12, weight: 780, color: GameColors.gold),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: scoreRatio,
              minHeight: 7,
              backgroundColor: const Color(0xFF16333A),
              valueColor: AlwaysStoppedAnimation(
                remainingScore == 0 ? GameColors.mint : GameColors.orange,
              ),
            ),
          ),
          if (requiredAccuracy != null || minimumProcessed > 0) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (requiredAccuracy != null)
                  _ObjectiveChip(
                    label:
                        'Accuracy ${result.accuracy.round()}% / ${requiredAccuracy!.round()}%',
                    met: accMet,
                  ),
                if (minimumProcessed > 0)
                  _ObjectiveChip(
                    label: 'Items ${result.processed} / $minimumProcessed',
                    met: countMet,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ObjectiveChip extends StatelessWidget {
  const _ObjectiveChip({required this.label, required this.met});
  final String label;
  final bool met;

  @override
  Widget build(BuildContext context) {
    final tint = met ? GameColors.mint : const Color(0xFFF6A192);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: tint.withValues(alpha: .42)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            met
                ? Icons.check_circle_outline_rounded
                : Icons.radio_button_unchecked_rounded,
            size: 13,
            color: tint,
          ),
          const SizedBox(width: 5),
          Text(label, style: GameType.text(11.5, weight: 700, color: tint)),
        ],
      ),
    );
  }
}

class _PerformanceSummaryCard extends StatelessWidget {
  const _PerformanceSummaryCard({
    required this.result,
    required this.previousBest,
    required this.previousStars,
  });

  final SortingResult result;
  final int? previousBest;
  final int previousStars;

  @override
  Widget build(BuildContext context) {
    final secs = result.duration.inSeconds.clamp(0, 3599);
    final timeStr = '${secs ~/ 60}:${(secs % 60).toString().padLeft(2, '0')}';
    final accText = result.processed == 0 ? '—' : '${result.accuracy.round()}%';

    return Container(
      padding: const EdgeInsets.fromLTRB(11, 9, 11, 9),
      decoration: BoxDecoration(
        color: const Color(0xB3071D23),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0x337EC2CD)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _StatCell('ACCURACY', accText, GameColors.mint),
              _StatCell(
                'BEST COMBO',
                '${result.bestCombo}x',
                GameColors.orange,
              ),
              _StatCell(
                'LIVES LEFT',
                '${result.lives}',
                const Color(0xFFF6A192),
              ),
              _StatCell('TIME USED', timeStr, GameColors.ink),
            ],
          ),
          const Divider(color: Color(0x287EC2CD), height: 12),
          Wrap(
            alignment: WrapAlignment.spaceEvenly,
            spacing: 12,
            runSpacing: 4,
            children: [
              _MiniStat('Sorted', '${result.correct}', GameColors.mint),
              _MiniStat(
                'Wrong',
                '${result.incorrect}',
                const Color(0xFFF6A192),
              ),
              _MiniStat('Missed', '${result.missed}', GameColors.gold),
            ],
          ),
          if (previousBest != null || previousStars > 0) ...[
            const Divider(color: Color(0x287EC2CD), height: 12),
            Text(
              'Saved Best: ${previousBest != null ? compactNumber(previousBest!) : "—"} pts'
              '${previousStars > 0 ? " · $previousStars/3 stars preserved" : " (preserved)"}',
              textAlign: TextAlign.center,
              style: GameType.text(11.5, color: GameColors.muted),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell(this.label, this.value, this.color);
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(label, style: outpostLabel(9.5, color: GameColors.muted)),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: GameType.text(13.5, weight: 820, color: color),
          ),
        ),
      ],
    ),
  );
}

class _MiniStat extends StatelessWidget {
  const _MiniStat(this.label, this.value, this.color);
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => RichText(
    text: TextSpan(
      style: GameType.text(12, color: GameColors.muted),
      children: [
        TextSpan(text: '$label '),
        TextSpan(
          text: value,
          style: GameType.text(12.5, weight: 800, color: color),
        ),
      ],
    ),
  );
}

class _FailureAnalysisCard extends StatelessWidget {
  const _FailureAnalysisCard({
    required this.result,
    required this.targetScore,
    required this.reason,
  });

  final SortingResult result;
  final int targetScore;
  final _FailureSummary reason;

  @override
  Widget build(BuildContext context) {
    final recommendations = _buildRecommendations(result, targetScore);
    final weakCategories = _weakCategories(result.events);

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: const Color(0xAD071B21),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: GameColors.mint.withValues(alpha: .32)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const GameGlyph(Glyph.guide, size: 15, color: GameColors.mint),
              const SizedBox(width: 6),
              Text(
                'FAILURE ANALYSIS & TIPS',
                style: outpostLabel(10, color: GameColors.mint),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            reason.explanation,
            style: GameType.text(12, color: GameColors.ink, height: 1.3),
          ),
          const SizedBox(height: 6),
          for (final tip in recommendations)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '• ',
                    style: GameType.text(
                      12,
                      weight: 800,
                      color: GameColors.gold,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      tip,
                      style: GameType.text(
                        11.5,
                        color: GameColors.muted,
                        height: 1.28,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (weakCategories.isNotEmpty) ...[
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final entry in weakCategories)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0x99091E25),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: wasteBinColor(entry.category)
                            .withValues(alpha: .42),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        WasteBinMark(entry.category, size: 18),
                        const SizedBox(width: 5),
                        Text(
                          '${entry.category.label}: ${entry.issues} ${entry.issues == 1 ? "issue" : "issues"}',
                          style: GameType.text(
                            11,
                            weight: 720,
                            color: wasteBinColor(entry.category),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _MistakeReviewBody extends StatelessWidget {
  const _MistakeReviewBody({required this.result, required this.onBack});
  final SortingResult result;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final ordered = [
      ...result.events.where((e) => e.outcome != SortOutcome.correct),
      ...result.events.where((e) => e.outcome == SortOutcome.correct),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'SHIFT MISTAKE REVIEW',
          textAlign: TextAlign.center,
          style: outpostLabel(11, color: GameColors.gold),
        ),
        const SizedBox(height: 2),
        Text(
          '${result.incorrect} wrong · ${result.missed} missed · ${result.correct} sorted',
          textAlign: TextAlign.center,
          style: GameType.text(12.5, color: GameColors.muted),
        ),
        const SizedBox(height: 10),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 330),
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: ordered.length,
            separatorBuilder: (_, _) => const SizedBox(height: 6),
            itemBuilder: (context, index) {
              final e = ordered[index];
              final tint = switch (e.outcome) {
                SortOutcome.correct => GameColors.mint,
                SortOutcome.incorrect => const Color(0xFFF6A192),
                SortOutcome.missed => GameColors.gold,
              };
              final detail = switch (e.outcome) {
                SortOutcome.correct => 'Sorted → ${e.correctBin.label}',
                SortOutcome.incorrect =>
                  'Placed in ${e.selectedBin?.label ?? "—"} · Correct: ${e.correctBin.label}',
                SortOutcome.missed => 'Missed · Correct: ${e.correctBin.label}',
              };
              return Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: const Color(0xB8081F26),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: tint.withValues(alpha: .40)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        WasteBinMark(e.correctBin, size: 20),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            e.itemName,
                            style: GameType.text(13, weight: 780),
                          ),
                        ),
                        Text(
                          e.scoreChange >= 0
                              ? '+${e.scoreChange}'
                              : '${e.scoreChange}',
                          style: GameType.text(12, weight: 800, color: tint),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      detail,
                      style: GameType.text(11.5, weight: 680, color: tint),
                    ),
                    if (e.explanation.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        e.explanation,
                        style: GameType.text(
                          11,
                          color: GameColors.muted,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        GameAction(
          'Back to Report',
          tint: GameColors.orange,
          onPressed: onBack,
          branded: true,
        ),
      ],
    );
  }
}

class _GameOverSecondaryButton extends StatelessWidget {
  const _GameOverSecondaryButton({
    required this.label,
    required this.icon,
    required this.tint,
    required this.onTap,
    super.key,
  });

  final String label;
  final IconData icon;
  final Color tint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xBB0C2830),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: tint.withValues(alpha: .44)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 17, color: tint),
              const SizedBox(width: 6),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label, style: GameType.text(13, weight: 740)),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

final class _FailureSummary {
  const _FailureSummary(this.headline, this.explanation, this.icon);
  final String headline;
  final String explanation;
  final IconData icon;
}

_FailureSummary _resolveFailureReason(
  SortingResult result,
  LevelSettings? settings,
) {
  final reason =
      result.failureReason ??
      (result.lives == 0
          ? FailureReason.noLivesRemaining
          : result.score < (settings?.targetScore ?? 0)
          ? FailureReason.targetScoreNotReached
          : result.accuracy < (settings?.requiredAccuracyPercent ?? 0)
          ? FailureReason.accuracyNotMet
          : FailureReason.timeExpired);

  return switch (reason) {
    FailureReason.noLivesRemaining => const _FailureSummary(
      'No Lives Remaining',
      'All shift lives were depleted before the mission objectives were completed.',
      Icons.favorite_border_rounded,
    ),
    FailureReason.targetScoreNotReached => const _FailureSummary(
      'Target Score Not Reached',
      'Time expired before your score reached the level target.',
      Icons.flag_outlined,
    ),
    FailureReason.accuracyNotMet => const _FailureSummary(
      'Accuracy Requirement Not Met',
      'Time expired with sorting accuracy below the level requirement.',
      Icons.track_changes_rounded,
    ),
    FailureReason.insufficientProcessed => const _FailureSummary(
      'More Items Needed',
      'Time expired before enough waste items were processed.',
      Icons.inventory_2_outlined,
    ),
    FailureReason.timeExpired => const _FailureSummary(
      'Time Expired',
      'The shift timer ended before all mission objectives were met.',
      Icons.timer_off_outlined,
    ),
  };
}

List<String> _buildRecommendations(SortingResult result, int targetScore) {
  final tips = <String>[];
  if (result.incorrect > 0) {
    tips.add(
      '${result.incorrect} ${result.incorrect == 1 ? "item was" : "items were"} placed in the wrong bin. Focus on correct classification first before speeding up.',
    );
  }
  if (result.missed > 0) {
    tips.add(
      '${result.missed} ${result.missed == 1 ? "item" : "items"} reached the bottom unsorted. Touch and hold falling items earlier to pause their drop.',
    );
  }
  if (result.score < targetScore && result.bestCombo < 3) {
    tips.add(
      'Build 3+ consecutive correct sorts on Levels 2+ to unlock combo score multipliers.',
    );
  }
  if (tips.isEmpty) {
    tips.add(
      'You were close to the objective. Keep steady pace and aim for consistent sorting.',
    );
  }
  return tips.take(3).toList(growable: false);
}

List<({WasteClassification category, int issues})> _weakCategories(
  List<SortingEvent> events,
) {
  final counts = <WasteClassification, int>{};
  for (final e in events) {
    if (e.outcome != SortOutcome.correct) {
      counts[e.correctBin] = (counts[e.correctBin] ?? 0) + 1;
    }
  }
  final list = [
    for (final entry in counts.entries)
      (category: entry.key, issues: entry.value),
  ]..sort((a, b) => b.issues.compareTo(a.issues));
  return list.take(2).toList(growable: false);
}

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

class LevelCompletedOverlay extends StatefulWidget {
  const LevelCompletedOverlay({
    required this.launch,
    required this.result,
    required this.saved,
    required this.saveFailed,
    required this.retrySave,
    required this.audio,
    required this.onRestart,
    required this.onExit,
    required this.onNext,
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
  final ValueChanged<PlayRecommendation> onNext;
  final VoidCallback? onReview;

  @override
  State<LevelCompletedOverlay> createState() => _LevelCompletedOverlayState();
}

class _LevelCompletedOverlayState extends State<LevelCompletedOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1450),
  );
  int _revealedStars = 0;
  bool _reviewing = false;
  bool _acting = false;

  bool get _reducedMotion =>
      widget.audio.reducedMotion || MediaQuery.disableAnimationsOf(context);

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTick);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_reducedMotion) {
        _revealedStars = widget.result.stars;
        _controller.value = 1.0;
      } else {
        _controller.forward();
      }
    });
  }

  void _onTick() {
    final t = _controller.value;
    final targetStars = widget.result.stars;
    var nextStars = 0;
    if (t >= .22 && targetStars >= 1) nextStars = 1;
    if (t >= .44 && targetStars >= 2) nextStars = 2;
    if (t >= .66 && targetStars >= 3) nextStars = 3;
    if (nextStars > _revealedStars) {
      _revealedStars = nextStars;
      widget.audio.cue(nextStars == 3 ? 'combo' : 'correct', tactile: true);
    }
  }

  void _skipAnimation() {
    if (_controller.isCompleted) return;
    _revealedStars = widget.result.stars;
    _controller.value = 1.0;
    setState(() {});
  }

  void _triggerAction(VoidCallback action) {
    if (_acting) return;
    _acting = true;
    widget.audio.cue('button');
    action();
  }

  @override
  void dispose() {
    _controller.removeListener(_onTick);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final saved = widget.saved;
    final result = widget.result;
    final level = widget.launch.level;
    final stageName = level.definition?.stage?.name ?? 'Sorting Depot';
    final campaignDone = saved?.campaignCompleted ?? false;
    final stageDone = saved?.stageCompleted;
    final headline = campaignDone
        ? 'Tideglass Guardian'
        : stageDone != null
        ? 'Stage Complete'
        : 'Mission Complete';
    final tint = campaignDone || stageDone != null
        ? GameColors.gold
        : GameColors.mint;

    return Stack(
      fit: StackFit.expand,
      children: [
        const ModalBarrier(dismissible: false, color: Color(0xDC03141A)),
        if (!_reducedMotion)
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) => CustomPaint(
                  painter: _VictoryParticlesPainter(_controller.value, tint),
                ),
              ),
            ),
          ),
        SafeArea(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: _skipAnimation,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) {
                      final t = _controller.value;
                      final entrance = _reducedMotion
                          ? 1.0
                          : Curves.easeOutCubic.transform(
                              (t / .25).clamp(0.0, 1.0),
                            );
                      return Opacity(
                        opacity: entrance,
                        child: Transform.scale(
                          scale: .95 + .05 * entrance,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0xFF1D4449), Color(0xFF0A2229)],
                              ),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: tint.withValues(alpha: .72),
                                width: 1.4,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: tint.withValues(alpha: .22),
                                  blurRadius: 30,
                                ),
                                const BoxShadow(
                                  color: Color(0xB8000D14),
                                  blurRadius: 24,
                                  offset: Offset(0, 10),
                                ),
                              ],
                            ),
                            child: _reviewing
                                ? _AnswerReviewBody(
                                    result: result,
                                    onBack: () {
                                      widget.audio.cue('button');
                                      setState(() => _reviewing = false);
                                    },
                                  )
                                : _VictoryBody(
                                    launch: widget.launch,
                                    result: result,
                                    saved: saved,
                                    saveFailed: widget.saveFailed,
                                    retrySave: widget.retrySave,
                                    stageName: stageName,
                                    headline: headline,
                                    tint: tint,
                                    progress: t,
                                    reducedMotion: _reducedMotion,
                                    onReview: () {
                                      widget.audio.cue('button');
                                      if (widget.onReview case final open?) {
                                        open();
                                      } else {
                                        setState(() => _reviewing = true);
                                      }
                                    },
                                    onReplay: () =>
                                        _triggerAction(widget.onRestart),
                                    onExit: () => _triggerAction(widget.onExit),
                                    onNext: saved?.nextLevel == null
                                        ? null
                                        : () => _triggerAction(
                                            () => widget.onNext(
                                              saved!.nextLevel!,
                                            ),
                                          ),
                                  ),
                          ),
                        ),
                      );
                    },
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

class _VictoryBody extends StatelessWidget {
  const _VictoryBody({
    required this.launch,
    required this.result,
    required this.saved,
    required this.saveFailed,
    required this.retrySave,
    required this.stageName,
    required this.headline,
    required this.tint,
    required this.progress,
    required this.reducedMotion,
    required this.onReview,
    required this.onReplay,
    required this.onExit,
    required this.onNext,
  });

  final PlayRecommendation launch;
  final SortingResult result;
  final SavedSortingRun? saved;
  final bool saveFailed;
  final VoidCallback retrySave;
  final String stageName;
  final String headline;
  final Color tint;
  final double progress;
  final bool reducedMotion;
  final VoidCallback onReview;
  final VoidCallback onReplay;
  final VoidCallback onExit;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final targetScore = launch.level.definition?.settings?.targetScore ?? 0;
    final countT = reducedMotion
        ? 1.0
        : Curves.easeOutCubic.transform(
            ((progress - .15) / .55).clamp(0.0, 1.0),
          );
    final shownScore = (result.score * countT).round();
    final prevBest = saved?.previousBestScore;
    final isNewBest =
        saved != null && (prevBest == null || result.score > prevBest);
    final nextLvl = saved?.nextLevel;
    final unlocked = saved?.unlockedLevels ?? const <LevelProgress>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _StarArch(
          earned: result.stars,
          maxStars: launch.level.maxStars,
          progress: progress,
          reducedMotion: reducedMotion,
        ),
        const SizedBox(height: 8),
        Text(
          '${launch.mode.game.name.toUpperCase()} · ${stageName.toUpperCase()}',
          textAlign: TextAlign.center,
          style: outpostLabel(11, color: tint),
        ),
        Text(
          headline,
          textAlign: TextAlign.center,
          style: GameType.text(27, weight: 900, height: 1.08),
        ),
        Text(
          'Level ${launch.level.number} · ${launch.level.title}',
          textAlign: TextAlign.center,
          style: GameType.text(13, color: GameColors.muted, weight: 650),
        ),
        const SizedBox(height: 12),
        _ScoreCard(
          score: shownScore,
          targetScore: targetScore,
          previousBest: prevBest,
          isNewBest: isNewBest,
          previousStars: saved?.previousStars ?? 0,
          earnedStars: result.stars,
        ),
        const SizedBox(height: 10),
        _PerformanceGrid(result: result),
        const SizedBox(height: 10),
        if (saved != null) ...[
          _XpProgressCard(saved: saved!),
          const SizedBox(height: 10),
        ],
        if (saved?.campaignCompleted == true)
          _MilestoneBanner(
            title: 'ALL CAMPAIGN LEVELS CLEARED',
            subtitle:
                '${saved!.mode.cleared}/${saved!.mode.totalPublishedLevels} levels · ${saved!.mode.stars}/${saved!.mode.maxStars} stars earned',
            tint: GameColors.gold,
          )
        else if (saved?.stageCompleted case final stage?)
          _MilestoneBanner(
            title: '${stage.name.toUpperCase()} COMPLETE',
            subtitle: unlocked.isNotEmpty
                ? 'Unlocked ${unlocked.first.definition?.stage?.name ?? "Next Stage"} · Level ${unlocked.first.number}'
                : 'All levels in ${stage.name} cleared!',
            tint: GameColors.gold,
          )
        else if (unlocked.isNotEmpty)
          _MilestoneBanner(
            title: 'NEW LEVEL UNLOCKED · LEVEL ${unlocked.first.number}',
            subtitle:
                '${unlocked.first.title} · ${unlocked.first.definition?.difficulty ?? "Standard"}',
            tint: GameColors.mint,
          ),
        if (saved?.campaignCompleted == true ||
            saved?.stageCompleted != null ||
            unlocked.isNotEmpty)
          const SizedBox(height: 10),
        _EducationalNote(result: result),
        if (result.events.isNotEmpty) ...[
          const SizedBox(height: 8),
          _CategoryMiniSummary(events: result.events),
        ],
        const SizedBox(height: 12),
        if (saveFailed) ...[
          Text(
            'Could not save progress to local storage.',
            textAlign: TextAlign.center,
            style: GameType.text(12, color: const Color(0xFFF6A192)),
          ),
          const SizedBox(height: 6),
          GameAction(
            'Retry Save',
            tint: GameColors.orange,
            onPressed: retrySave,
            branded: true,
          ),
        ] else if (saved == null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text(
              'Saving mission record…',
              textAlign: TextAlign.center,
              style: GameType.text(12.5, color: GameColors.muted),
            ),
          )
        else ...[
          if (onNext != null && nextLvl != null) ...[
            GameAction(
              'Next Level · ${nextLvl.level.number}',
              key: const ValueKey('victory-next-level'),
              tint: GameColors.mint,
              onPressed: onNext,
              branded: true,
            ),
            const SizedBox(height: 8),
          ],
          Row(
            children: [
              Expanded(
                child: _VictorySecondaryButton(
                  key: const ValueKey('victory-replay-level'),
                  label: 'Replay Level',
                  icon: Icons.refresh_rounded,
                  tint: GameColors.gold,
                  onTap: onReplay,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _VictorySecondaryButton(
                  key: const ValueKey('victory-review-answers'),
                  label: 'Review (${result.events.length})',
                  icon: Icons.fact_check_outlined,
                  tint: GameColors.mint,
                  onTap: onReview,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TextButton(
            key: const ValueKey('victory-return-campaign'),
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 44),
              foregroundColor: GameColors.orange,
            ),
            onPressed: onExit,
            child: const Text('Return to Campaign'),
          ),
        ],
      ],
    );
  }
}

class _StarArch extends StatelessWidget {
  const _StarArch({
    required this.earned,
    required this.maxStars,
    required this.progress,
    required this.reducedMotion,
  });

  final int earned;
  final int maxStars;
  final double progress;
  final bool reducedMotion;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < maxStars; i++)
          _AnimatedStar(
            active: i < earned,
            center: i == 1,
            threshold: .22 + i * .22,
            progress: progress,
            reducedMotion: reducedMotion,
          ),
      ],
    );
  }
}

class _AnimatedStar extends StatelessWidget {
  const _AnimatedStar({
    required this.active,
    required this.center,
    required this.threshold,
    required this.progress,
    required this.reducedMotion,
  });

  final bool active;
  final bool center;
  final double threshold;
  final double progress;
  final bool reducedMotion;

  @override
  Widget build(BuildContext context) {
    final local = reducedMotion
        ? 1.0
        : ((progress - threshold) / .20).clamp(0.0, 1.0);
    final revealed = active && local > 0;
    final pop = !revealed || reducedMotion
        ? 1.0
        : Curves.elasticOut.transform(local);
    final baseSize = center ? 46.0 : 36.0;

    return Padding(
      padding: EdgeInsets.fromLTRB(6, center ? 0 : 8, 6, 0),
      child: Transform.scale(
        scale: revealed ? pop : 1.0,
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: revealed
                ? GameColors.gold.withValues(alpha: .16)
                : const Color(0x66061A20),
            border: Border.all(
              color: revealed ? GameColors.gold : const Color(0xFF3A5250),
              width: revealed ? 1.5 : 1,
            ),
            boxShadow: [
              if (revealed)
                BoxShadow(
                  color: GameColors.gold.withValues(alpha: .42),
                  blurRadius: 16,
                ),
            ],
          ),
          child: GameGlyph(
            Glyph.star,
            size: baseSize,
            color: revealed ? GameColors.gold : const Color(0xFF425856),
          ),
        ),
      ),
    );
  }
}

class _ScoreCard extends StatelessWidget {
  const _ScoreCard({
    required this.score,
    required this.targetScore,
    required this.previousBest,
    required this.isNewBest,
    required this.previousStars,
    required this.earnedStars,
  });

  final int score;
  final int targetScore;
  final int? previousBest;
  final bool isNewBest;
  final int previousStars;
  final int earnedStars;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
    decoration: BoxDecoration(
      color: const Color(0xCC071E24),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(
        color: (isNewBest ? GameColors.gold : GameColors.mint).withValues(
          alpha: .45,
        ),
      ),
    ),
    child: Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'FINAL SCORE',
              style: outpostLabel(10.5, color: GameColors.muted),
            ),
            if (isNewBest) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: GameColors.gold.withValues(alpha: .20),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: GameColors.gold.withValues(alpha: .72),
                  ),
                ),
                child: Text(
                  'NEW BEST!',
                  style: outpostLabel(9.5, color: GameColors.gold),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 2),
        Text(
          compactNumber(score),
          style: GameType.text(
            32,
            weight: 900,
            color: GameColors.ink,
            height: 1.05,
          ),
        ),
        const SizedBox(height: 2),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          children: [
            Text(
              'Target ${compactNumber(targetScore)}',
              style: GameType.text(11.5, color: GameColors.muted),
            ),
            if (previousBest != null)
              Text(
                isNewBest
                    ? 'Prev. Best ${compactNumber(previousBest!)}'
                    : 'Best ${compactNumber(previousBest!)}',
                style: GameType.text(11.5, color: GameColors.muted),
              ),
            if (previousStars > 0 && earnedStars > previousStars)
              Text(
                'Stars $previousStars → $earnedStars',
                style: GameType.text(11.5, weight: 750, color: GameColors.gold),
              ),
          ],
        ),
      ],
    ),
  );
}

class _PerformanceGrid extends StatelessWidget {
  const _PerformanceGrid({required this.result});
  final SortingResult result;

  @override
  Widget build(BuildContext context) {
    final secs = result.duration.inSeconds.clamp(0, 3599);
    final timeStr = '${secs ~/ 60}:${(secs % 60).toString().padLeft(2, '0')}';
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
      decoration: BoxDecoration(
        color: const Color(0xB3071D23),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0x337EC2CD)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _PerfCell(
                'ACCURACY',
                '${result.accuracy.round()}%',
                GameColors.mint,
              ),
              _PerfCell(
                'BEST COMBO',
                '${result.bestCombo}x',
                GameColors.orange,
              ),
              _PerfCell('LIVES', '${result.lives}', GameColors.gold),
              _PerfCell('TIME', timeStr, GameColors.ink),
            ],
          ),
          const Divider(color: Color(0x287EC2CD), height: 12),
          Wrap(
            alignment: WrapAlignment.spaceEvenly,
            spacing: 14,
            runSpacing: 4,
            children: [
              _CountPill('Sorted', '${result.correct}', GameColors.mint),
              _CountPill(
                'Wrong',
                '${result.incorrect}',
                const Color(0xFFF6A192),
              ),
              _CountPill('Missed', '${result.missed}', GameColors.gold),
            ],
          ),
        ],
      ),
    );
  }
}

class _PerfCell extends StatelessWidget {
  const _PerfCell(this.label, this.value, this.color);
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
            style: GameType.text(14, weight: 820, color: color),
          ),
        ),
      ],
    ),
  );
}

class _CountPill extends StatelessWidget {
  const _CountPill(this.label, this.value, this.color);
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

class _XpProgressCard extends StatelessWidget {
  const _XpProgressCard({required this.saved});
  final SavedSortingRun saved;

  @override
  Widget build(BuildContext context) {
    final player = saved.updatedPlayer;
    final prev = saved.previousPlayer;
    if (player == null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xB3071D23),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: GameColors.mint.withValues(alpha: .35)),
        ),
        child: Text(
          saved.xp > 0
              ? '+${saved.xp} XP earned'
              : 'Replay recorded (+0 XP · first-clear XP already claimed)',
          textAlign: TextAlign.center,
          style: GameType.text(
            12.5,
            weight: 720,
            color: saved.xp > 0 ? GameColors.mint : GameColors.muted,
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
      decoration: BoxDecoration(
        color: const Color(0xB3071D23),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: (saved.leveledUp ? GameColors.gold : GameColors.mint)
              .withValues(alpha: .42),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  saved.leveledUp
                      ? 'LEVEL UP! LV ${prev!.level} → LV ${player.level}'
                      : 'PLAYER LEVEL ${player.level}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: outpostLabel(
                    10.5,
                    color: saved.leveledUp ? GameColors.gold : GameColors.ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                saved.xp > 0 ? '+${saved.xp} XP' : 'Replay (+0 XP)',
                style: GameType.text(
                  12.5,
                  weight: 800,
                  color: saved.xp > 0 ? GameColors.mint : GameColors.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: player.xpProgress,
              minHeight: 7,
              backgroundColor: const Color(0xFF16353D),
              valueColor: AlwaysStoppedAnimation(
                saved.leveledUp ? GameColors.gold : GameColors.mint,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${compactNumber(player.xpInLevel)} / ${compactNumber(player.xpTarget)} XP to LV ${player.level + 1} · ${compactNumber(player.totalXp)} total',
            style: GameType.text(11, color: GameColors.muted),
          ),
        ],
      ),
    );
  }
}

class _MilestoneBanner extends StatelessWidget {
  const _MilestoneBanner({
    required this.title,
    required this.subtitle,
    required this.tint,
  });

  final String title;
  final String subtitle;
  final Color tint;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
    decoration: BoxDecoration(
      color: tint.withValues(alpha: .13),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: tint.withValues(alpha: .58)),
    ),
    child: Column(
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: outpostLabel(10.5, color: tint),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: GameType.text(12.5, weight: 700),
        ),
      ],
    ),
  );
}

class _EducationalNote extends StatelessWidget {
  const _EducationalNote({required this.result});
  final SortingResult result;

  @override
  Widget build(BuildContext context) {
    final acc = result.accuracy;
    final message = acc >= 92 && result.incorrect == 0 && result.missed == 0
        ? 'Outstanding sorting precision! Every processed item reached its proper bin.'
        : acc >= 80
        ? 'Strong waste segregation! ${result.missed > 0 ? "Catching a few more falling items will boost your score even further." : "Review any misclassified items to sharpen your streak."}'
        : 'Mission cleared! ${result.incorrect >= result.missed ? "Review the items placed in the wrong bins before your next run." : "Watch the falling lanes closely to reduce missed items."}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0x88071A20),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: const Color(0x2B7EC2CD)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: GameGlyph(Glyph.guide, size: 16, color: GameColors.mint),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: GameType.text(11.5, color: GameColors.muted, height: 1.28),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryMiniSummary extends StatelessWidget {
  const _CategoryMiniSummary({required this.events});
  final List<SortingEvent> events;

  @override
  Widget build(BuildContext context) {
    final counts = <WasteClassification, (int ok, int total)>{};
    for (final e in events) {
      final prev = counts[e.correctBin] ?? (0, 0);
      counts[e.correctBin] = (
        prev.$1 + (e.outcome == SortOutcome.correct ? 1 : 0),
        prev.$2 + 1,
      );
    }
    if (counts.isEmpty) return const SizedBox.shrink();
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 6,
      children: [
        for (final cat in WasteClassification.values)
          if (counts[cat] case final pair?)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0x99081D24),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: wasteBinColor(cat).withValues(alpha: .35),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  WasteBinMark(cat, size: 18),
                  const SizedBox(width: 5),
                  Text(
                    '${pair.$1}/${pair.$2}',
                    style: GameType.text(
                      11.5,
                      weight: 760,
                      color: wasteBinColor(cat),
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}

class _AnswerReviewBody extends StatelessWidget {
  const _AnswerReviewBody({required this.result, required this.onBack});
  final SortingResult result;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'SESSION ANSWER REVIEW',
        textAlign: TextAlign.center,
        style: outpostLabel(11, color: GameColors.gold),
      ),
      const SizedBox(height: 2),
      Text(
        '${result.correct} correct · ${result.incorrect} wrong · ${result.missed} missed',
        textAlign: TextAlign.center,
        style: GameType.text(13, color: GameColors.muted),
      ),
      const SizedBox(height: 10),
      ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 330),
        child: ListView.separated(
          shrinkWrap: true,
          itemCount: result.events.length,
          separatorBuilder: (_, _) => const SizedBox(height: 6),
          itemBuilder: (context, index) {
            final e = result.events[index];
            final tint = switch (e.outcome) {
              SortOutcome.correct => GameColors.mint,
              SortOutcome.incorrect => const Color(0xFFF6A192),
              SortOutcome.missed => GameColors.gold,
            };
            final status = switch (e.outcome) {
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
                    status,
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
        'Back to Results',
        tint: GameColors.orange,
        onPressed: onBack,
        branded: true,
      ),
    ],
  );
}

class _VictorySecondaryButton extends StatelessWidget {
  const _VictorySecondaryButton({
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

class _VictoryParticlesPainter extends CustomPainter {
  const _VictoryParticlesPainter(this.progress, this.tint);
  final double progress;
  final Color tint;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    final fade = (1 - progress).clamp(0.0, 1.0);
    final center = Offset(size.width * .5, size.height * .20);
    for (var i = 0; i < 16; i++) {
      final angle = i * (math.pi * 2 / 16);
      final dist = 24 + progress * (90 + (i % 4) * 32);
      final pos =
          center + Offset(math.cos(angle) * dist, math.sin(angle) * dist * .65);
      final color = (i.isEven ? GameColors.gold : tint).withValues(
        alpha: fade * .55,
      );
      canvas.drawCircle(pos, 2.2 + (i % 3) * .8, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _VictoryParticlesPainter old) =>
      old.progress != progress || old.tint != tint;
}

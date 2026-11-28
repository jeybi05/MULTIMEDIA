import 'package:flutter/material.dart';

import '../../models/level_definition.dart';
import '../../models/lobby_data.dart';
import '../../models/sorting_result.dart';
import '../../settings/services/settings_controller.dart';
import '../../theme/game_theme.dart';
import '../../ui/outpost_style.dart';
import '../../ui/game_glyph.dart';
import 'game_over_screen.dart';
import 'level_completed_screen.dart';
import 'pause_views.dart';
import 'sorting_audio.dart';
import 'sorting_session.dart';

final class SavedSortingRun {
  const SavedSortingRun(
    this.xp,
    this.mode, {
    this.previousPlayer,
    this.updatedPlayer,
    this.previousBestScore,
    this.previousStars = 0,
    this.unlockedLevels = const [],
    this.stageCompleted,
    this.campaignCompleted = false,
    this.nextLevel,
  });

  final int xp;
  final ModeProgress mode;
  final PlayerSummary? previousPlayer;
  final PlayerSummary? updatedPlayer;
  final int? previousBestScore;
  final int previousStars;
  final List<LevelProgress> unlockedLevels;
  final CampaignStage? stageCompleted;
  final bool campaignCompleted;
  final PlayRecommendation? nextLevel;

  bool get leveledUp =>
      previousPlayer != null &&
      updatedPlayer != null &&
      updatedPlayer!.level > previousPlayer!.level;
}

class ShiftCountdown extends StatelessWidget {
  const ShiftCountdown(this.session, {super.key});
  final SortingSession session;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: session,
    builder: (context, _) {
      final ms = session.countdown.inMilliseconds;
      final label = session.state == SessionState.countdown
          ? (ms <= 300 ? 'GO' : (ms / 1000).ceil().toString())
          : '…';
      final subtitle = session.isResuming
          ? 'RESUMING SHIFT'
          : session.state == SessionState.initializing
          ? 'FEEDER WARMUP'
          : 'SHIFT BEGINS';
      return IgnorePointer(
        child: Center(
          child: Container(
            width: 162,
            height: 162,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const RadialGradient(
                colors: [Color(0xEE053740), Color(0xE0092028)],
              ),
              border: Border.all(color: GameColors.orange, width: 2),
              boxShadow: const [
                BoxShadow(color: Color(0x80EA9445), blurRadius: 28),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  subtitle,
                  style: outpostLabel(12.5, color: GameColors.gold),
                ),
                Text(
                  label,
                  style: GameType.text(
                    54,
                    color: GameColors.ink,
                    weight: 900,
                    height: 1.04,
                  ),
                ),
                const GameGlyph(
                  Glyph.catcher,
                  size: 22,
                  color: GameColors.orange,
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class ShiftPause extends StatelessWidget {
  const ShiftPause({
    required this.launch,
    required this.session,
    required this.audio,
    required this.view,
    required this.onViewChanged,
    required this.onResume,
    required this.onRestart,
    required this.onExit,
    required this.onSettingsChanged,
    super.key,
  });

  final PlayRecommendation launch;
  final SortingSession session;
  final SortingAudio audio;
  final PauseView view;
  final ValueChanged<PauseView> onViewChanged;
  final VoidCallback onResume;
  final VoidCallback onRestart;
  final VoidCallback onExit;
  final VoidCallback onSettingsChanged;

  @override
  Widget build(BuildContext context) {
    final reducedMotion =
        audio.reducedMotion || MediaQuery.disableAnimationsOf(context);
    final (headline, label, glyph, tint) = switch (view) {
      PauseView.menu => (
        'Shift paused',
        'SORTING DEPOT',
        Glyph.catcher,
        GameColors.orange,
      ),
      PauseView.restartConfirm => (
        'Restart level?',
        'CONFIRM RESTART',
        Glyph.catcher,
        GameColors.gold,
      ),
      PauseView.exitConfirm => (
        'Exit level?',
        'CONFIRM EXIT',
        Glyph.catcher,
        const Color(0xFFF6A192),
      ),
      PauseView.howToPlay => (
        'How to play',
        'QUICK REFERENCE',
        Glyph.guide,
        GameColors.gold,
      ),
      PauseView.settings => (
        'Game settings',
        'AUDIO & ACCESSIBILITY',
        Glyph.catcher,
        GameColors.mint,
      ),
    };

    final body = switch (view) {
      PauseView.menu => PauseMainMenu(
        launch: launch,
        session: session,
        onResume: onResume,
        onOpenView: (next) {
          audio.cue('button');
          final settings = SettingsScope.maybeOf(context)?.state;
          if (next == PauseView.restartConfirm &&
              settings != null &&
              !settings.confirmRestartMission) {
            onRestart();
            return;
          }
          if (next == PauseView.exitConfirm &&
              settings != null &&
              !settings.confirmExitMission) {
            onExit();
            return;
          }
          onViewChanged(next);
        },
      ),
      PauseView.restartConfirm => PauseConfirmationView(
        title: 'Discard current attempt?',
        message:
            'Restarting will reset the score, timer, lives, and falling items for Level ${launch.level.number}. Previously earned stars and XP remain safe.',
        cancelLabel: 'Cancel',
        confirmLabel: 'Restart Level',
        cancelKey: const ValueKey('cancel-restart-sorting'),
        confirmKey: const ValueKey('confirm-restart-sorting'),
        confirmTint: GameColors.gold,
        onCancel: () {
          audio.cue('button');
          onViewChanged(PauseView.menu);
        },
        onConfirm: onRestart,
      ),
      PauseView.exitConfirm => PauseConfirmationView(
        title: 'Abandon current attempt?',
        message: 'Exiting now will end this unfinished shift with no completion rewards. Your saved progress and stars will not be lost.',
        cancelLabel: 'Continue Playing',
        confirmLabel: 'Exit Level',
        cancelKey: const ValueKey('cancel-exit-sorting'),
        confirmKey: const ValueKey('confirm-exit-sorting'),
        confirmTint: const Color(0xFFF6A192),
        onCancel: () {
          audio.cue('button');
          onViewChanged(PauseView.menu);
        },
        onConfirm: onExit,
      ),
      PauseView.howToPlay => PauseHowToPlayView(
        onBack: () {
          audio.cue('button');
          onViewChanged(PauseView.menu);
        },
      ),
      PauseView.settings => PauseSettingsView(
        audio: audio,
        onSettingsChanged: onSettingsChanged,
        onBack: () {
          audio.cue('button');
          onViewChanged(PauseView.menu);
        },
      ),
    };

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reducedMotion ? 1.0 : 0.0, end: 1.0),
      duration: reducedMotion
          ? Duration.zero
          : const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.scale(scale: .96 + .04 * t, child: child),
      ),
      child: _ShiftOverlay(
        headline: headline,
        label: label,
        glyph: glyph,
        tint: tint,
        children: [body],
      ),
    );
  }
}

class ShiftResultPanel extends StatelessWidget {
  const ShiftResultPanel({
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
  Widget build(BuildContext context) {
    if (result.completed) {
      return LevelCompletedOverlay(
        launch: launch,
        result: result,
        saved: saved,
        saveFailed: saveFailed,
        retrySave: retrySave,
        audio: audio,
        onRestart: onRestart,
        onExit: onExit,
        onNext: onNext,
        onReview: onReview,
      );
    }
    return GameOverOverlay(
      launch: launch,
      result: result,
      saved: saved,
      saveFailed: saveFailed,
      retrySave: retrySave,
      audio: audio,
      onRestart: onRestart,
      onExit: onExit,
      onReview: onReview,
    );
  }
}

class _ShiftOverlay extends StatelessWidget {
  const _ShiftOverlay({
    required this.headline,
    required this.label,
    required this.glyph,
    this.tint = GameColors.orange,
    required this.children,
  });
  final String headline;
  final String label;
  final Glyph glyph;
  final Color tint;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const ModalBarrier(dismissible: false, color: Color(0xC104161C)),
      SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 390),
              child: OutpostFrame(
                padding: const EdgeInsets.fromLTRB(16, 19, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: tint),
                          gradient: const RadialGradient(
                            colors: [Color(0xFF4E5960), Color(0xFF18343A)],
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: GameGlyph(glyph, color: tint, size: 31),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      label,
                      style: outpostLabel(12, color: tint),
                      textAlign: TextAlign.center,
                    ),
                    OutpostTitle(
                      headline,
                      size: 29,
                      textAlign: TextAlign.center,
                    ),
                    for (final child in children) ...[
                      const SizedBox(height: 8),
                      child,
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

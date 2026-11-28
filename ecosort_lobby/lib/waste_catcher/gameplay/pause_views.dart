import 'package:flutter/material.dart';

import '../../models/level_definition.dart';
import '../../models/lobby_data.dart';
import '../../settings/services/settings_controller.dart';
import '../../theme/game_theme.dart';
import '../../ui/outpost_style.dart';
import '../../ui/game_controls.dart';
import '../../ui/game_glyph.dart';
import '../../ui/waste_bin_badge.dart';
import 'sorting_audio.dart';
import 'sorting_session.dart';

enum PauseView { menu, restartConfirm, exitConfirm, howToPlay, settings }

class PauseMainMenu extends StatelessWidget {
  const PauseMainMenu({
    required this.launch,
    required this.session,
    required this.onResume,
    required this.onOpenView,
    super.key,
  });

  final PlayRecommendation launch;
  final SortingSession session;
  final VoidCallback onResume;
  final ValueChanged<PauseView> onOpenView;

  @override
  Widget build(BuildContext context) {
    final target = session.settings.targetScore ?? 0;
    final accuracy = session.processed == 0
        ? '—'
        : '${session.accuracy.round()}%';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _MissionBanner(launch: launch, session: session),
        const SizedBox(height: 10),
        _SessionSnapshot(
          scoreText:
              '${compactNumber(session.score)} / ${compactNumber(target)}',
          timeText: _formatClock(session.timeLeft),
          livesText: '${session.remainingLives}',
          accuracyText: accuracy,
          correct: session.correct,
          incorrect: session.incorrect,
          missed: session.missed,
          combo: session.combo,
        ),
        const SizedBox(height: 12),
        GameAction(
          'Resume Game',
          key: const ValueKey('resume-sorting'),
          tint: GameColors.orange,
          onPressed: onResume,
          branded: true,
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _PauseSecondaryButton(
                key: const ValueKey('how-to-play-sorting'),
                label: 'How to Play',
                icon: Icons.menu_book_rounded,
                onTap: () => onOpenView(PauseView.howToPlay),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _PauseSecondaryButton(
                key: const ValueKey('settings-sorting'),
                label: 'Settings',
                icon: Icons.tune_rounded,
                onTap: () => onOpenView(PauseView.settings),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _PauseSecondaryButton(
                key: const ValueKey('restart-sorting'),
                label: 'Restart Level',
                icon: Icons.refresh_rounded,
                tint: GameColors.gold,
                onTap: () => onOpenView(PauseView.restartConfirm),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _PauseSecondaryButton(
                key: const ValueKey('exit-sorting'),
                label: 'Exit Level',
                icon: Icons.exit_to_app_rounded,
                tint: const Color(0xFFF6A192),
                onTap: () => onOpenView(PauseView.exitConfirm),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class PauseConfirmationView extends StatelessWidget {
  const PauseConfirmationView({
    required this.title,
    required this.message,
    required this.cancelLabel,
    required this.confirmLabel,
    required this.cancelKey,
    required this.confirmKey,
    required this.confirmTint,
    required this.onCancel,
    required this.onConfirm,
    super.key,
  });

  final String title;
  final String message;
  final String cancelLabel;
  final String confirmLabel;
  final Key cancelKey;
  final Key confirmKey;
  final Color confirmTint;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xCC092027),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: confirmTint.withValues(alpha: .42)),
        ),
        child: Column(
          children: [
            Text(
              title,
              style: GameType.text(19, weight: 820, color: GameColors.ink),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              message,
              style: GameType.text(13, color: GameColors.muted, height: 1.32),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      GameAction(
        cancelLabel,
        key: cancelKey,
        tint: GameColors.mint,
        onPressed: onCancel,
        branded: true,
      ),
      const SizedBox(height: 8),
      _PauseSecondaryButton(
        key: confirmKey,
        label: confirmLabel,
        icon: Icons.check_circle_outline_rounded,
        tint: confirmTint,
        onTap: onConfirm,
      ),
    ],
  );
}

class PauseHowToPlayView extends StatelessWidget {
  const PauseHowToPlayView({required this.onBack, super.key});
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xCC092027),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: GameColors.gold.withValues(alpha: .35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'HOW TO PLAY',
              style: outpostLabel(11, color: GameColors.gold),
            ),
            const SizedBox(height: 6),
            for (final (num, text) in [
              ('1', 'Identify the falling waste item.'),
              ('2', 'Touch and hold the item to pause its fall.'),
              ('3', 'Drag it toward the matching stationary bin.'),
              ('4', 'Release inside the bin opening to sort.'),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$num. ',
                      style: GameType.text(
                        12,
                        weight: 800,
                        color: GameColors.orange,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        text,
                        style: GameType.text(
                          12,
                          color: GameColors.ink,
                          height: 1.25,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const Divider(color: Color(0x337EC2CD), height: 14),
            Text(
              'Correct: +100 pts (combo boosts on L2+). Wrong: -25 pts & -1 life. Missed: -15 pts. Keep lives above 0 and meet score & accuracy goals before time runs out.',
              style: GameType.text(11.5, color: GameColors.muted, height: 1.28),
            ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      LayoutBuilder(
        builder: (context, constraints) {
          final cols = constraints.maxWidth < 300 ? 2 : 4;
          const gap = 6.0;
          final w = (constraints.maxWidth - gap * (cols - 1)) / cols;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final cat in WasteClassification.values)
                SizedBox(width: w, child: WasteBinBadge(cat)),
            ],
          );
        },
      ),
      const SizedBox(height: 10),
      GameAction(
        'Back to Pause',
        key: const ValueKey('back-from-how-to-play'),
        tint: GameColors.orange,
        onPressed: onBack,
        branded: true,
      ),
    ],
  );
}

class PauseSettingsView extends StatefulWidget {
  const PauseSettingsView({
    required this.audio,
    required this.onSettingsChanged,
    required this.onBack,
    super.key,
  });

  final SortingAudio audio;
  final VoidCallback onSettingsChanged;
  final VoidCallback onBack;

  @override
  State<PauseSettingsView> createState() => _PauseSettingsViewState();
}

class _PauseSettingsViewState extends State<PauseSettingsView> {
  void _syncToGlobal({bool debounce = false}) {
    final controller = SettingsScope.maybeOf(context);
    if (controller != null) {
      controller.update(
        (current) => widget.audio.applyToSettings(current),
        debounce: debounce,
      );
    }
  }

  void _toggle(VoidCallback update) {
    setState(update);
    widget.audio.preferences();
    _syncToGlobal();
    widget.onSettingsChanged();
    widget.audio.cue('button');
  }

  void _slide(VoidCallback update) {
    setState(update);
    widget.audio.preferences();
    widget.audio.updateMusicVolume();
    _syncToGlobal(debounce: true);
    widget.onSettingsChanged();
  }

  @override
  Widget build(BuildContext context) {
    final audio = widget.audio;
    final controller = SettingsScope.maybeOf(context);
    if (controller != null) {
      audio.syncFromSettings(controller.state);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xCC092027),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: GameColors.mint.withValues(alpha: .35)),
          ),
          child: Column(
            children: [
              _SettingToggleRow(
                key: const ValueKey('setting-master-sound'),
                label: 'Master Sound',
                subtitle: 'Mute or enable all game audio',
                value: audio.masterSound,
                onChanged: (v) => _toggle(() => audio.masterSound = v),
              ),
              if (audio.masterSound)
                _QuickVolumeRow(
                  key: const ValueKey('setting-master-volume'),
                  label: 'Master Volume',
                  value: audio.masterVolume,
                  accent: GameColors.orange,
                  onChanged: (v) => _slide(() => audio.masterVolume = v),
                ),
              _SettingToggleRow(
                key: const ValueKey('setting-sfx'),
                label: 'Sound Effects',
                subtitle: 'Sorting cues, countdown, and UI feedback',
                value: audio.sound,
                enabled: audio.masterSound,
                onChanged: (v) => _toggle(() => audio.sound = v),
              ),
              _SettingToggleRow(
                key: const ValueKey('setting-music'),
                label: 'Background Music',
                subtitle: 'Ambient station track during active play',
                value: audio.music,
                enabled: audio.masterSound,
                onChanged: (v) => _toggle(() => audio.music = v),
              ),
              _SettingToggleRow(
                key: const ValueKey('setting-haptics'),
                label: 'Haptic Feedback',
                subtitle: 'Subtle vibration on grab and sort',
                value: audio.haptics,
                onChanged: (v) => _toggle(() => audio.haptics = v),
              ),
              _SettingToggleRow(
                key: const ValueKey('setting-particles'),
                label: 'Decorative Particles',
                subtitle: 'Celebration bursts and visual flourishes',
                value: audio.particlesEnabled,
                onChanged: (v) => _toggle(() => audio.particlesEnabled = v),
              ),
              _SettingToggleRow(
                key: const ValueKey('setting-reduced-motion'),
                label: 'Reduced Motion',
                subtitle: 'Minimize particles, shakes, and panel transitions',
                value: audio.reducedMotion,
                showDivider: false,
                onChanged: (v) => _toggle(() => audio.reducedMotion = v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        GameAction(
          'Back to Pause',
          key: const ValueKey('back-from-settings'),
          tint: GameColors.orange,
          onPressed: widget.onBack,
          branded: true,
        ),
      ],
    );
  }
}

class _QuickVolumeRow extends StatelessWidget {
  const _QuickVolumeRow({
    required this.label,
    required this.value,
    required this.accent,
    required this.onChanged,
    super.key,
  });

  final String label;
  final double value;
  final Color accent;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final pct = (value.clamp(0.0, 1.0) * 100).round();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: GameType.text(
                    12.5,
                    weight: 700,
                    color: GameColors.muted,
                  ),
                ),
              ),
              Text('$pct%', style: outpostLabel(11.5, color: accent)),
            ],
          ),
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: accent,
            inactiveTrackColor: GameColors.edge.withValues(alpha: 0.4),
            thumbColor: accent,
            trackHeight: 3.5,
          ),
          child: Slider(
            value: value.clamp(0.0, 1.0),
            min: 0.0,
            max: 1.0,
            divisions: 20,
            onChanged: onChanged,
          ),
        ),
        const Divider(color: Color(0x287EC2CD), height: 1),
      ],
    );
  }
}

class _SettingToggleRow extends StatelessWidget {
  const _SettingToggleRow({
    required this.label,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.enabled = true,
    this.showDivider = true,
    super.key,
  });

  final String label;
  final String subtitle;
  final bool value;
  final bool enabled;
  final bool showDivider;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Opacity(
        opacity: enabled ? 1.0 : .48,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: GameType.text(
                        13.5,
                        weight: 740,
                        color: GameColors.ink,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: GameType.text(11, color: GameColors.muted),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: value,
                activeTrackColor: GameColors.mint,
                onChanged: enabled ? onChanged : null,
              ),
            ],
          ),
        ),
      ),
      if (showDivider) const Divider(color: Color(0x267EC2CD), height: 4),
    ],
  );
}

class _MissionBanner extends StatelessWidget {
  const _MissionBanner({required this.launch, required this.session});
  final PlayRecommendation launch;
  final SortingSession session;

  @override
  Widget build(BuildContext context) {
    final stageName =
        session.level.stage?.name.toUpperCase() ?? 'SORTING DEPOT';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xAA081D23),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0x45EAAF60)),
      ),
      child: Row(
        children: [
          const GameGlyph(Glyph.catcher, size: 18, color: GameColors.orange),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${launch.mode.game.name.toUpperCase()} · $stageName',
                  style: outpostLabel(10, color: GameColors.gold),
                ),
                Text(
                  'Level ${launch.level.number} · ${launch.level.title}',
                  style: GameType.text(14, weight: 780, color: GameColors.ink),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: GameColors.orange.withValues(alpha: .16),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: GameColors.orange.withValues(alpha: .55),
              ),
            ),
            child: Text(
              'PAUSED',
              style: outpostLabel(9.5, color: GameColors.orange),
            ),
          ),
        ],
      ),
    );
  }
}

class _SessionSnapshot extends StatelessWidget {
  const _SessionSnapshot({
    required this.scoreText,
    required this.timeText,
    required this.livesText,
    required this.accuracyText,
    required this.correct,
    required this.incorrect,
    required this.missed,
    required this.combo,
  });

  final String scoreText;
  final String timeText;
  final String livesText;
  final String accuracyText;
  final int correct;
  final int incorrect;
  final int missed;
  final int combo;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
    decoration: BoxDecoration(
      color: const Color(0xB8081F26),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0x337EC2CD)),
    ),
    child: Column(
      children: [
        Row(
          children: [
            _StatCell('SCORE', scoreText, GameColors.gold),
            _StatCell('TIME', timeText, GameColors.ink),
            _StatCell('LIVES', livesText, GameColors.mint),
            _StatCell('ACCURACY', accuracyText, GameColors.ink),
          ],
        ),
        const Divider(color: Color(0x287EC2CD), height: 12),
        Wrap(
          alignment: WrapAlignment.spaceEvenly,
          spacing: 12,
          runSpacing: 4,
          children: [
            _MiniCount('Sorted', '$correct', GameColors.mint),
            _MiniCount('Wrong', '$incorrect', const Color(0xFFF6A192)),
            _MiniCount('Missed', '$missed', GameColors.gold),
            _MiniCount('Combo', '${combo}x', GameColors.orange),
          ],
        ),
      ],
    ),
  );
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
        Text(label, style: outpostLabel(9.5, color: GameColors.muted)),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: GameType.text(13.5, weight: 800, color: color),
          ),
        ),
      ],
    ),
  );
}

class _MiniCount extends StatelessWidget {
  const _MiniCount(this.label, this.value, this.color);
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => RichText(
    text: TextSpan(
      style: GameType.text(11.5, color: GameColors.muted),
      children: [
        TextSpan(text: '$label '),
        TextSpan(
          text: value,
          style: GameType.text(12, weight: 800, color: color),
        ),
      ],
    ),
  );
}

class _PauseSecondaryButton extends StatelessWidget {
  const _PauseSecondaryButton({
    required this.label,
    required this.icon,
    required this.onTap,
    this.tint = GameColors.mint,
    super.key,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final Color tint;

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
            border: Border.all(color: tint.withValues(alpha: .42)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 17, color: tint),
              const SizedBox(width: 6),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    style: GameType.text(
                      13,
                      weight: 740,
                      color: GameColors.ink,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

String _formatClock(Duration d) {
  final total = d.inSeconds.clamp(0, 3599);
  final m = (total ~/ 60).toString();
  final s = (total % 60).toString().padLeft(2, '0');
  return '$m:$s';
}

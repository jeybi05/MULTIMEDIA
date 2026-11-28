import 'package:flutter/material.dart';

import '../../theme/game_theme.dart';
import '../../ui/outpost_style.dart';
import '../services/settings_controller.dart';

BoxDecoration settingsPanelDecoration(
  BuildContext context, {
  Color? accent,
  double radius = 18,
}) =>
    outpostGlass(context, radius: radius, edge: accent?.withValues(alpha: .6));

class SettingsHeroBanner extends StatelessWidget {
  const SettingsHeroBanner({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.asset,
    this.accent = GameColors.mint,
    this.trailing,
    this.onBack,
    super.key,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final String asset;
  final Color accent;
  final Widget? trailing;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final highContrast =
        SettingsScope.maybeOf(context)?.state.highContrastEnabled ?? false;
    return OutpostFrame(
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              asset,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  const ColoredBox(color: GameColors.surface),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    GameColors.deep.withValues(
                      alpha: highContrast ? 0.72 : 0.45,
                    ),
                    GameColors.deep.withValues(
                      alpha: highContrast ? 0.96 : 0.90,
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(17, 32, 17, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (onBack != null) ...[
                      Material(
                        color: GameColors.deep.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          key: const ValueKey('settings-back-btn'),
                          borderRadius: BorderRadius.circular(12),
                          onTap: onBack,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: accent.withValues(alpha: 0.45),
                              ),
                            ),
                            child: const Icon(
                              Icons.arrow_back_rounded,
                              color: GameColors.ink,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: Text(
                        eyebrow,
                        style: outpostLabel(11.5, color: accent),
                      ),
                    ),
                    ?trailing,
                  ],
                ),
                const SizedBox(height: 12),
                OutpostTitle(title, size: 27),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: GameType.text(
                    13.5,
                    color: highContrast ? GameColors.ink : GameColors.muted,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SettingsSectionHeader extends StatelessWidget {
  const SettingsSectionHeader(
    this.title, {
    this.accent = GameColors.mint,
    this.trailing,
    super.key,
  });

  final String title;
  final Color accent;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 2, bottom: 8, top: 4),
    child: Row(
      children: [
        Container(
          width: 4,
          height: 14,
          decoration: BoxDecoration(
            color: accent,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title.toUpperCase(),
            style: outpostLabel(12, color: accent),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

class SettingsCategoryCard extends StatelessWidget {
  const SettingsCategoryCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.summary,
    required this.accent,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String summary;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final highContrast =
        SettingsScope.maybeOf(context)?.state.highContrastEnabled ?? false;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          decoration: settingsPanelDecoration(context, accent: accent),
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: accent.withValues(alpha: highContrast ? 0.85 : 0.45),
                  ),
                ),
                child: Icon(icon, color: accent, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: GameType.text(16, weight: 780)),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: GameType.text(
                        12.5,
                        color: highContrast ? GameColors.ink : GameColors.muted,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Text(
                        summary,
                        style: GameType.text(11.5, weight: 700, color: accent),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                color: highContrast ? GameColors.ink : GameColors.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SettingsToggleTile extends StatelessWidget {
  const SettingsToggleTile({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.icon,
    this.accent = GameColors.mint,
    this.enabled = true,
    super.key,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final IconData? icon;
  final Color accent;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final highContrast =
        SettingsScope.maybeOf(context)?.state.highContrastEnabled ?? false;
    return Opacity(
      opacity: enabled ? 1.0 : 0.48,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: enabled ? () => onChanged(!value) : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20, color: value ? accent : GameColors.muted),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: GameType.text(14.5, weight: 740)),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: GameType.text(
                        12,
                        color: highContrast ? GameColors.ink : GameColors.muted,
                        height: 1.28,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Switch.adaptive(
                value: value,
                activeThumbColor: GameColors.deep,
                activeTrackColor: accent,
                inactiveThumbColor: GameColors.muted,
                inactiveTrackColor: GameColors.deep,
                onChanged: enabled ? onChanged : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SettingsSliderTile extends StatelessWidget {
  const SettingsSliderTile({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.accent = GameColors.mint,
    this.enabled = true,
    this.divisions = 20,
    super.key,
  });

  final String title;
  final String subtitle;
  final double value;
  final ValueChanged<double> onChanged;
  final Color accent;
  final bool enabled;
  final int divisions;

  @override
  Widget build(BuildContext context) {
    final percent = (value.clamp(0.0, 1.0) * 100).round();
    final highContrast =
        SettingsScope.maybeOf(context)?.state.highContrastEnabled ?? false;
    return Opacity(
      opacity: enabled ? 1.0 : 0.48,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(title, style: GameType.text(14.5, weight: 740)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: accent.withValues(alpha: 0.4)),
                  ),
                  child: Text(
                    '$percent%',
                    style: outpostLabel(12, color: accent),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: GameType.text(
                12,
                color: highContrast ? GameColors.ink : GameColors.muted,
              ),
            ),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: accent,
                inactiveTrackColor: GameColors.edge.withValues(alpha: 0.4),
                thumbColor: accent,
                overlayColor: accent.withValues(alpha: 0.18),
                trackHeight: 4.5,
              ),
              child: Semantics(
                slider: true,
                label: '$title $percent percent',
                child: Slider(
                  value: value.clamp(0.0, 1.0),
                  min: 0.0,
                  max: 1.0,
                  divisions: divisions,
                  onChanged: enabled ? onChanged : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SettingsOptionCard extends StatelessWidget {
  const SettingsOptionCard({
    required this.title,
    required this.description,
    required this.selected,
    required this.accent,
    required this.onTap,
    this.badge,
    this.leading,
    super.key,
  });

  final String title;
  final String description;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;
  final String? badge;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final highContrast =
        SettingsScope.maybeOf(context)?.state.highContrastEnabled ?? false;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: selected
                ? accent.withValues(alpha: 0.14)
                : GameColors.surface.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected
                  ? accent
                  : GameColors.edge.withValues(
                      alpha: highContrast ? 0.85 : 0.45,
                    ),
              width: selected ? 1.8 : 1.0,
            ),
          ),
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 12)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            style: GameType.text(
                              15,
                              weight: 800,
                              color: selected ? accent : GameColors.ink,
                            ),
                          ),
                        ),
                        if (badge != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              badge!,
                              style: outpostLabel(10, color: accent),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: GameType.text(
                        12.5,
                        color: highContrast ? GameColors.ink : GameColors.muted,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: selected ? accent : GameColors.muted,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

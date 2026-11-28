import 'package:flutter/material.dart';

import '../../theme/game_theme.dart';
import '../../ui/outpost_style.dart';
import '../models/settings_enums.dart';
import '../services/settings_controller.dart';
import '../widgets/settings_widgets.dart';

class GraphicsSettingsScreen extends StatelessWidget {
  const GraphicsSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = SettingsScope.of(context);
    final s = controller.state;

    return Scaffold(
      backgroundColor: OutpostColors.ink,
      body: OutpostBackdrop(
        child: SafeArea(
          child: ListView(
            key: const ValueKey('graphics-settings-list'),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              SettingsHeroBanner(
                eyebrow: 'VISUAL LABORATORY',
                title: 'Graphics & Display',
                subtitle: 'Choose a visual preset or tailor decorative particles, ambient motion, and interface transitions.',
                asset: 'assets/art/maze/living-maze.jpg',
                accent: GameColors.mint,
                onBack: () => Navigator.of(context).maybePop(),
              ),
              const SizedBox(height: 16),
              SettingsSectionHeader(
                'Quality Presets',
                accent: GameColors.mint,
                trailing: s.graphicsPreset == GraphicsQualityPreset.custom
                    ? Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: GameColors.gold.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: GameColors.gold.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Text(
                          'CUSTOM ACTIVE',
                          style: outpostLabel(10, color: GameColors.gold),
                        ),
                      )
                    : null,
              ),
              for (final preset in [
                GraphicsQualityPreset.batterySaver,
                GraphicsQualityPreset.balanced,
                GraphicsQualityPreset.highQuality,
              ]) ...[
                SettingsOptionCard(
                  key: ValueKey('preset-${preset.name}'),
                  title: preset.label,
                  description: preset.description,
                  selected: s.graphicsPreset == preset,
                  accent: switch (preset) {
                    GraphicsQualityPreset.batterySaver => GameColors.orange,
                    GraphicsQualityPreset.balanced => GameColors.mint,
                    GraphicsQualityPreset.highQuality => GameColors.gold,
                    GraphicsQualityPreset.custom => GameColors.lavender,
                  },
                  badge: preset == GraphicsQualityPreset.balanced
                      ? 'RECOMMENDED'
                      : null,
                  onTap: () => controller.setGraphicsPreset(preset),
                ),
                const SizedBox(height: 10),
              ],
              const SizedBox(height: 8),
              const SettingsSectionHeader(
                'Live Effect Preview',
                accent: GameColors.gold,
              ),
              Container(
                decoration: settingsPanelDecoration(
                  context,
                  accent: GameColors.gold,
                ),
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _EffectBadge(
                          label: 'Particles',
                          active: s.effectiveParticles,
                          accent: GameColors.mint,
                        ),
                        const SizedBox(width: 8),
                        _EffectBadge(
                          label: 'Env Motion',
                          active: s.effectiveEnvironmentalAnimations,
                          accent: GameColors.gold,
                        ),
                        const SizedBox(width: 8),
                        _EffectBadge(
                          label: 'UI Transitions',
                          active: s.effectiveInterfaceAnimations,
                          accent: GameColors.lavender,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      s.reducedMotionEnabled
                          ? 'Reduced Motion is currently enabled in Accessibility and overrides decorative animations.'
                          : 'Gameplay timing, falling speeds, maze physics, and quiz timers are never altered by graphics presets.',
                      style: GameType.text(
                        12,
                        color: GameColors.muted,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const SettingsSectionHeader(
                'Individual Effects',
                accent: GameColors.lavender,
              ),
              Container(
                decoration: settingsPanelDecoration(
                  context,
                  accent: GameColors.lavender,
                ),
                child: Column(
                  children: [
                    SettingsToggleTile(
                      key: const ValueKey('gfx-particles-toggle'),
                      icon: Icons.blur_on_rounded,
                      title: 'Decorative Particles',
                      subtitle: 'Celebration bursts and ambient outpost motes',
                      value: s.particlesEnabled,
                      accent: GameColors.mint,
                      onChanged: (v) => controller.update(
                        (c) => c.copyWith(particlesEnabled: v),
                      ),
                    ),
                    const Divider(height: 1, color: Color(0x287EC2CD)),
                    SettingsToggleTile(
                      key: const ValueKey('gfx-env-anim-toggle'),
                      icon: Icons.waves_rounded,
                      title: 'Environmental Animations',
                      subtitle: 'Subtle tideglass sky shimmer and outpost sway',
                      value: s.environmentalAnimationsEnabled,
                      accent: GameColors.gold,
                      onChanged: (v) => controller.update(
                        (c) => c.copyWith(environmentalAnimationsEnabled: v),
                      ),
                    ),
                    const Divider(height: 1, color: Color(0x287EC2CD)),
                    SettingsToggleTile(
                      key: const ValueKey('gfx-ui-anim-toggle'),
                      icon: Icons.animation_rounded,
                      title: 'Interface Animations',
                      subtitle: 'Smooth panel transitions, bin pops, and card reveals',
                      value: s.interfaceAnimationsEnabled,
                      accent: GameColors.lavender,
                      onChanged: (v) => controller.update(
                        (c) => c.copyWith(interfaceAnimationsEnabled: v),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EffectBadge extends StatelessWidget {
  const _EffectBadge({
    required this.label,
    required this.active,
    required this.accent,
  });

  final String label;
  final bool active;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        decoration: BoxDecoration(
          color: active
              ? accent.withValues(alpha: 0.14)
              : GameColors.deep.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active
                ? accent.withValues(alpha: 0.6)
                : GameColors.edge.withValues(alpha: 0.4),
          ),
        ),
        child: Column(
          children: [
            Icon(
              active
                  ? Icons.check_circle_rounded
                  : Icons.pause_circle_outline_rounded,
              size: 16,
              color: active ? accent : GameColors.muted,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: GameType.text(
                11,
                weight: 720,
                color: active ? accent : GameColors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

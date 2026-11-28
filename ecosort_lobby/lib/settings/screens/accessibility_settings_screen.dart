import 'package:flutter/material.dart';

import '../../models/level_definition.dart';
import '../../theme/game_theme.dart';
import '../../ui/outpost_style.dart';
import '../../ui/waste_bin_badge.dart';
import '../models/settings_enums.dart';
import '../models/waste_classification_ext.dart';
import '../services/settings_controller.dart';
import '../widgets/settings_widgets.dart';

class AccessibilitySettingsScreen extends StatelessWidget {
  const AccessibilitySettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = SettingsScope.of(context);
    final s = controller.state;

    return Scaffold(
      backgroundColor: OutpostColors.ink,
      body: OutpostBackdrop(
        child: SafeArea(
          child: ListView(
            key: const ValueKey('accessibility-settings-list'),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              SettingsHeroBanner(
                eyebrow: 'COMFORT & INCLUSIVE DESIGN',
                title: 'Accessibility',
                subtitle: 'Adjust text sizing, visual contrast, motion intensity, and waste category identification cues.',
                asset: 'assets/art/guide/archive_hero.jpg',
                accent: GameColors.lavender,
                onBack: () => Navigator.of(context).maybePop(),
              ),
              const SizedBox(height: 16),
              const SettingsSectionHeader(
                'Text & Readability',
                accent: GameColors.lavender,
              ),
              for (final option in TextScaleOption.values) ...[
                SettingsOptionCard(
                  key: ValueKey('text-scale-${option.name}'),
                  title: option.label,
                  description: option.description,
                  selected: s.textScale == option,
                  accent: GameColors.lavender,
                  onTap: () =>
                      controller.update((c) => c.copyWith(textScale: option)),
                ),
                const SizedBox(height: 8),
              ],
              Container(
                decoration: settingsPanelDecoration(
                  context,
                  accent: GameColors.lavender,
                ),
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'LIVE READABILITY PREVIEW',
                      style: outpostLabel(11, color: GameColors.lavender),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Clean PET bottles belong in Recyclable bins after rinsing.',
                      style: GameType.text(14.5, weight: 740, height: 1.3),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'System accessibility text scaling is also respected automatically.',
                      style: GameType.text(12, color: GameColors.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const SettingsSectionHeader(
                'Contrast & Motion',
                accent: GameColors.mint,
              ),
              Container(
                decoration: settingsPanelDecoration(
                  context,
                  accent: GameColors.mint,
                ),
                child: Column(
                  children: [
                    SettingsToggleTile(
                      key: const ValueKey('a11y-high-contrast-toggle'),
                      icon: Icons.contrast_rounded,
                      title: 'High Contrast Presentation',
                      subtitle: 'Stronger card borders, brighter secondary labels, and clearer focus boundaries',
                      value: s.highContrastEnabled,
                      accent: GameColors.mint,
                      onChanged: (v) => controller.update(
                        (c) => c.copyWith(highContrastEnabled: v),
                      ),
                    ),
                    const Divider(height: 1, color: Color(0x287EC2CD)),
                    SettingsToggleTile(
                      key: const ValueKey('a11y-reduced-motion-toggle'),
                      icon: Icons.motion_photos_off_rounded,
                      title: 'Reduced Motion',
                      subtitle: 'Minimizes decorative particles, ambient sway, and panel transitions while keeping gameplay intact',
                      value: s.reducedMotionEnabled,
                      accent: GameColors.mint,
                      onChanged: (v) => controller.update(
                        (c) => c.copyWith(reducedMotionEnabled: v),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const SettingsSectionHeader(
                'Waste Identification',
                accent: GameColors.gold,
              ),
              Container(
                decoration: settingsPanelDecoration(
                  context,
                  accent: GameColors.gold,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SettingsToggleTile(
                      key: const ValueKey('a11y-waste-id-toggle'),
                      icon: Icons.category_rounded,
                      title: 'Enhanced Waste Identification',
                      subtitle: 'Pairs distinct category symbols and explicit text codes alongside bin colors',
                      value: s.enhancedWasteIdentification,
                      accent: GameColors.gold,
                      onChanged: (v) => controller.update(
                        (c) => c.copyWith(enhancedWasteIdentification: v),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 2, 14, 14),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final cat in WasteClassification.values)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: GameColors.deep.withValues(alpha: 0.72),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: s.enhancedWasteIdentification
                                      ? GameColors.gold.withValues(alpha: 0.75)
                                      : GameColors.edge.withValues(alpha: 0.45),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  WasteBinMark(cat, size: 22),
                                  const SizedBox(width: 6),
                                  Text(
                                    s.enhancedWasteIdentification
                                        ? '${cat.code} · ${cat.label}'
                                        : cat.label,
                                    style: GameType.text(12, weight: 740),
                                  ),
                                ],
                              ),
                            ),
                        ],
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

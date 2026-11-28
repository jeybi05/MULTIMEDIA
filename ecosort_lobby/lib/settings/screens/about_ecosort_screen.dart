import 'package:flutter/material.dart';

import '../../theme/game_theme.dart';
import '../../ui/outpost_style.dart';
import '../widgets/settings_widgets.dart';

class AboutEcoSortScreen extends StatelessWidget {
  const AboutEcoSortScreen({super.key});

  static const String _version = '0.1.0+1';
  static const String _buildLabel = 'Debug';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: OutpostColors.ink,
      body: OutpostBackdrop(
        child: SafeArea(
          child: ListView(
            key: const ValueKey('about-ecosort-list'),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              SettingsHeroBanner(
                eyebrow: 'ABOUT THIS APPLICATION',
                title: 'EcoSort',
                subtitle: 'Explore. Learn. Protect.',
                asset: 'assets/art/tideglass.webp',
                accent: GameColors.mint,
                onBack: () => Navigator.of(context).maybePop(),
              ),
              const SizedBox(height: 16),
              const SettingsSectionHeader(
                'Application Identity',
                accent: GameColors.mint,
              ),
              Container(
                decoration: settingsPanelDecoration(
                  context,
                  accent: GameColors.mint,
                ),
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _AboutRow(label: 'Application', value: 'EcoSort'),
                    _AboutRow(
                      label: 'Version',
                      value: '$_version · $_buildLabel',
                    ),
                    _AboutRow(label: 'Platform', value: 'Flutter · Android'),
                    _AboutRow(label: 'Package', value: 'org.ecosort.ecosort'),
                    _AboutRow(
                      label: 'Campaign',
                      value: '60 Levels · 180 Stars · 3 Stations',
                      showDivider: false,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const SettingsSectionHeader(
                'Educational Purpose',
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
                    Text(
                      'TIDEGLASS OUTPOST OVERVIEW',
                      style: outpostLabel(11, color: GameColors.gold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'EcoSort teaches responsible waste classification and segregation through three educational game stations:',
                      style: GameType.text(
                        13,
                        color: GameColors.muted,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _StationBlurb(
                      icon: Icons.inventory_2_rounded,
                      name: 'Waste Catcher — Sorting Depot',
                      description: 'Players sort falling waste items into the four official classification bins: Biodegradable, Recyclable, Residual, and Special Waste.',
                      accent: GameColors.orange,
                    ),
                    const SizedBox(height: 8),
                    _StationBlurb(
                      icon: Icons.park_rounded,
                      name: 'Living Maze — Research Gardens',
                      description: 'Players navigate a coastal garden maze and deliver items to five material-specific bays: Paper, Organic, Plastic, Glass, and Metal.',
                      accent: GameColors.mint,
                    ),
                    const SizedBox(height: 8),
                    _StationBlurb(
                      icon: Icons.science_rounded,
                      name: 'Eco Quiz — Field Laboratory',
                      description: 'Six question types test waste knowledge including visual identification, material classification, scenario reasoning, and ordering sequences.',
                      accent: GameColors.lavender,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Waste classification guidance references Philippine RA 9003 source segregation and DENR-EMB published categories with local LGU/MRF acceptance notes.',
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
                'Local Data Handling',
                accent: GameColors.lavender,
              ),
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
                      'WHAT IS STORED ON YOUR DEVICE',
                      style: outpostLabel(11, color: GameColors.lavender),
                    ),
                    const SizedBox(height: 8),
                    for (final item in [
                      'Local guest session and onboarding progress',
                      'Player display name and selected avatar',
                      'Campaign level progress, stars earned, and XP',
                      'Gameplay session history and mission receipts',
                      'Eco Archive specimen discoveries and bookmarks',
                      'Hall of Honors achievement unlocks and reward claims',
                      'Application preferences (audio, graphics, accessibility)',
                    ])
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '· ',
                              style: TextStyle(color: GameColors.lavender),
                            ),
                            Expanded(
                              child: Text(
                                item,
                                style: GameType.text(
                                  12.5,
                                  color: GameColors.muted,
                                  height: 1.3,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 8),
                    Text(
                      'Guest play works offline. Ending the guest session returns to Welcome and keeps your progress available through Resume Expedition.',
                      style: GameType.text(
                        12,
                        color: GameColors.muted,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Online email accounts, password reset email, account linking, and cloud sync are unavailable in this build. Account form entries stay in the form and are not saved to your device. Clearing app storage or uninstalling can remove local records.',
                      style: GameType.text(
                        12,
                        color: GameColors.muted,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const SettingsSectionHeader(
                'Assets & Dependencies',
                accent: GameColors.muted,
              ),
              Container(
                decoration: settingsPanelDecoration(
                  context,
                  accent: GameColors.muted,
                ),
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'OPEN SOURCE & ASSET CREDITS',
                      style: outpostLabel(11, color: GameColors.muted),
                    ),
                    const SizedBox(height: 8),
                    _CreditRow(
                      label: 'Flutter SDK',
                      value: 'BSD 3-Clause License — Google LLC',
                    ),
                    _CreditRow(
                      label: 'Outfit Font',
                      value: 'OFL 1.1 — Rodrigo Fuenzalida',
                    ),
                    _CreditRow(
                      label: 'Barlow Condensed',
                      value: 'OFL 1.1 — Jeremy Tribby',
                    ),
                    _CreditRow(
                      label: 'Artwork',
                      value: 'Original HD illustrations generated for Tideglass Outpost',
                    ),
                    _CreditRow(
                      label: 'Audio',
                      value: 'Original WAV recordings composed for EcoSort',
                      showDivider: false,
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

class _AboutRow extends StatelessWidget {
  const _AboutRow({
    required this.label,
    required this.value,
    this.showDivider = true,
  });
  final String label;
  final String value;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              SizedBox(
                width: 110,
                child: Text(
                  label,
                  style: GameType.text(13, color: GameColors.muted),
                ),
              ),
              Expanded(
                child: Text(value, style: GameType.text(13, weight: 720)),
              ),
            ],
          ),
        ),
        if (showDivider) const Divider(height: 1, color: Color(0x287EC2CD)),
      ],
    );
  }
}

class _CreditRow extends StatelessWidget {
  const _CreditRow({
    required this.label,
    required this.value,
    this.showDivider = true,
  });
  final String label;
  final String value;
  final bool showDivider;

  @override
  Widget build(BuildContext context) =>
      _AboutRow(label: label, value: value, showDivider: showDivider);
}

class _StationBlurb extends StatelessWidget {
  const _StationBlurb({
    required this.icon,
    required this.name,
    required this.description,
    required this.accent,
  });

  final IconData icon;
  final String name;
  final String description;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: accent),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: GameType.text(13.5, weight: 760, color: accent),
              ),
              const SizedBox(height: 3),
              Text(
                description,
                style: GameType.text(
                  12.5,
                  color: GameColors.muted,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

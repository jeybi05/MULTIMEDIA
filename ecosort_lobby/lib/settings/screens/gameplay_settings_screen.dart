import 'package:flutter/material.dart';

import '../../theme/game_theme.dart';
import '../../ui/outpost_style.dart';
import '../services/settings_controller.dart';
import '../widgets/settings_widgets.dart';

class GameplaySettingsScreen extends StatelessWidget {
  const GameplaySettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = SettingsScope.of(context);
    final s = controller.state;

    return Scaffold(
      backgroundColor: OutpostColors.ink,
      body: OutpostBackdrop(
        child: SafeArea(
          child: ListView(
            key: const ValueKey('gameplay-settings-list'),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              SettingsHeroBanner(
                eyebrow: 'EXPEDITION CONFIGURATION',
                title: 'Gameplay Preferences',
                subtitle: 'Customize guidance, sorting feedback, and mission safety confirmations across all three stations.',
                asset: 'assets/art/stations/campaign-depot.webp',
                accent: GameColors.gold,
                onBack: () => Navigator.of(context).maybePop(),
              ),
              const SizedBox(height: 16),
              const SettingsSectionHeader(
                'Guidance & Feedback',
                accent: GameColors.gold,
              ),
              Container(
                decoration: settingsPanelDecoration(
                  context,
                  accent: GameColors.gold,
                ),
                child: Column(
                  children: [
                    SettingsToggleTile(
                      key: const ValueKey('gameplay-tutorial-toggle'),
                      icon: Icons.school_rounded,
                      title: 'Automatic Tutorial Guidance',
                      subtitle: 'Show station training prompts when starting new expeditions. You can always reopen tutorials manually.',
                      value: s.tutorialGuidanceEnabled,
                      accent: GameColors.gold,
                      onChanged: (v) => controller.update(
                        (c) => c.copyWith(tutorialGuidanceEnabled: v),
                      ),
                    ),
                    const Divider(height: 1, color: Color(0x287EC2CD)),
                    SettingsToggleTile(
                      key: const ValueKey('gameplay-hints-toggle'),
                      icon: Icons.lightbulb_outline_rounded,
                      title: 'Contextual Instructional Hints',
                      subtitle: 'Display non-competitive drag and control reminders in early missions',
                      value: s.contextualHintsEnabled,
                      accent: GameColors.gold,
                      onChanged: (v) => controller.update(
                        (c) => c.copyWith(contextualHintsEnabled: v),
                      ),
                    ),
                    const Divider(height: 1, color: Color(0x287EC2CD)),
                    SettingsToggleTile(
                      key: const ValueKey('gameplay-feedback-toggle'),
                      icon: Icons.feedback_outlined,
                      title: 'Sorting Feedback Callouts',
                      subtitle: 'Show brief combo and category callouts during active sorting',
                      value: s.sortingFeedbackEnabled,
                      accent: GameColors.gold,
                      onChanged: (v) => controller.update(
                        (c) => c.copyWith(sortingFeedbackEnabled: v),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const SettingsSectionHeader(
                'Mission Safety',
                accent: GameColors.orange,
              ),
              Container(
                decoration: settingsPanelDecoration(
                  context,
                  accent: GameColors.orange,
                ),
                child: Column(
                  children: [
                    SettingsToggleTile(
                      key: const ValueKey('gameplay-confirm-exit-toggle'),
                      icon: Icons.exit_to_app_rounded,
                      title: 'Confirm Before Exiting Mission',
                      subtitle: 'Ask for confirmation before leaving an active Waste Catcher, Living Maze, or Eco Quiz run',
                      value: s.confirmExitMission,
                      accent: GameColors.orange,
                      onChanged: (v) => controller.update(
                        (c) => c.copyWith(confirmExitMission: v),
                      ),
                    ),
                    const Divider(height: 1, color: Color(0x287EC2CD)),
                    SettingsToggleTile(
                      key: const ValueKey('gameplay-confirm-restart-toggle'),
                      icon: Icons.refresh_rounded,
                      title: 'Confirm Before Restarting Mission',
                      subtitle: 'Ask for confirmation before resetting current mission progress from pause',
                      value: s.confirmRestartMission,
                      accent: GameColors.orange,
                      onChanged: (v) => controller.update(
                        (c) => c.copyWith(confirmRestartMission: v),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                decoration: settingsPanelDecoration(
                  context,
                  accent: GameColors.mint,
                ),
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.balance_rounded,
                      color: GameColors.mint,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'COMPETITIVE FAIRNESS GUARANTEE',
                            style: outpostLabel(11, color: GameColors.mint),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Gameplay preferences never alter mission timers, item speeds, lives, scoring multipliers, or ranking eligibility.',
                            style: GameType.text(
                              12.5,
                              color: GameColors.muted,
                              height: 1.32,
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

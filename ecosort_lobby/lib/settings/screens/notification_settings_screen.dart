import 'package:flutter/material.dart';

import '../../theme/game_theme.dart';
import '../../ui/outpost_style.dart';
import '../services/settings_controller.dart';
import '../widgets/settings_widgets.dart';

class NotificationSettingsScreen extends StatelessWidget {
  const NotificationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = SettingsScope.of(context);
    final s = controller.state;

    return Scaffold(
      backgroundColor: OutpostColors.ink,
      body: OutpostBackdrop(
        child: SafeArea(
          child: ListView(
            key: const ValueKey('notification-settings-list'),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              SettingsHeroBanner(
                eyebrow: 'OUTPOST COMMUNICATIONS',
                title: 'Notifications',
                subtitle: 'Control in-app alert banners for unlocked honors, claimable rewards, and Eco Archive study prompts.',
                asset: 'assets/art/leaderboard/records_hall_hero.jpg',
                accent: GameColors.gold,
                onBack: () => Navigator.of(context).maybePop(),
              ),
              const SizedBox(height: 16),
              const SettingsSectionHeader(
                'In-App Alert Categories',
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
                      key: const ValueKey('notif-achievements-toggle'),
                      icon: Icons.emoji_events_rounded,
                      title: 'Achievement Unlock Alerts',
                      subtitle: 'Show banner alerts when new Hall of Honors achievements unlock. Achievements still unlock and save when off.',
                      value: s.achievementNotificationsEnabled,
                      accent: GameColors.gold,
                      onChanged: (v) => controller.update(
                        (c) => c.copyWith(achievementNotificationsEnabled: v),
                      ),
                    ),
                    const Divider(height: 1, color: Color(0x287EC2CD)),
                    SettingsToggleTile(
                      key: const ValueKey('notif-rewards-toggle'),
                      icon: Icons.card_giftcard_rounded,
                      title: 'Reward Availability Alerts',
                      subtitle: 'Highlight newly claimable titles, seals, and trophies on the Home HUD badge',
                      value: s.rewardNotificationsEnabled,
                      accent: GameColors.gold,
                      onChanged: (v) => controller.update(
                        (c) => c.copyWith(rewardNotificationsEnabled: v),
                      ),
                    ),
                    const Divider(height: 1, color: Color(0x287EC2CD)),
                    SettingsToggleTile(
                      key: const ValueKey('notif-learning-toggle'),
                      icon: Icons.menu_book_rounded,
                      title: 'Learning Recommendations',
                      subtitle: 'Surface Eco Archive specimen study suggestions based on recent sorting mistakes',
                      value: s.learningRecommendationsEnabled,
                      accent: GameColors.mint,
                      onChanged: (v) => controller.update(
                        (c) => c.copyWith(learningRecommendationsEnabled: v),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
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
                      'SCHEDULED & REMOTE NOTIFICATIONS',
                      style: outpostLabel(11, color: GameColors.muted),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'EcoSort currently operates offline with local storage. Scheduled OS reminders and remote push notifications are not enabled in this version and will be introduced in a future backend phase.',
                      style: GameType.text(
                        12.5,
                        color: GameColors.muted,
                        height: 1.35,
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

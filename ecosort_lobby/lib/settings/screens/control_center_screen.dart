import 'package:flutter/material.dart';

import '../../theme/game_theme.dart';
import '../../ui/outpost_style.dart';
import '../../ui/game_controls.dart';
import '../models/app_settings.dart';
import '../services/settings_controller.dart';
import '../widgets/settings_widgets.dart';

enum ControlCenterCategory {
  audio,
  graphics,
  gameplay,
  accessibility,
  notifications,
  dataStorage,
  helpSupport,
  about,
}

class ControlCenterScreen extends StatelessWidget {
  const ControlCenterScreen({
    required this.onOpenCategory,
    required this.onBack,
    super.key,
  });

  final ValueChanged<ControlCenterCategory> onOpenCategory;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final controller = SettingsScope.of(context);
    final s = controller.state;

    return Scaffold(
      backgroundColor: OutpostColors.ink,
      body: OutpostBackdrop(
        child: SafeArea(
          child: ListView(
            key: const ValueKey('control-center-list'),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              SettingsHeroBanner(
                eyebrow: 'TIDEGLASS OUTPOST · COMMAND CONSOLE',
                title: 'Outpost Control Center',
                subtitle: 'Configure station audio, display quality, expedition guidance, accessibility, and local data preferences.',
                asset: 'assets/art/profile/hq_hero.jpg',
                accent: GameColors.mint,
                onBack: onBack,
              ),
              const SizedBox(height: 18),
              const SettingsSectionHeader(
                'Station Systems',
                accent: GameColors.mint,
              ),
              SettingsCategoryCard(
                key: const ValueKey('cat-audio'),
                icon: Icons.graphic_eq_rounded,
                title: 'Audio & Haptics',
                subtitle: 'Master volume, background music, sorting cues, and haptics',
                summary: _audioSummary(s),
                accent: GameColors.orange,
                onTap: () => onOpenCategory(ControlCenterCategory.audio),
              ),
              const SizedBox(height: 10),
              SettingsCategoryCard(
                key: const ValueKey('cat-graphics'),
                icon: Icons.auto_awesome_rounded,
                title: 'Graphics & Display',
                subtitle:
                    'Quality presets, sorting particles, and ambient motion',
                summary:
                    '${s.graphicsPreset.label} · ${s.particlesEnabled ? 'Particles On' : 'Particles Off'}',
                accent: GameColors.mint,
                onTap: () => onOpenCategory(ControlCenterCategory.graphics),
              ),
              const SizedBox(height: 10),
              SettingsCategoryCard(
                key: const ValueKey('cat-gameplay'),
                icon: Icons.explore_rounded,
                title: 'Gameplay Preferences',
                subtitle:
                    'Tutorials, hints, feedback, and mission confirmations',
                summary:
                    '${s.tutorialGuidanceEnabled ? 'Guidance On' : 'Guidance Off'} · '
                    '${s.confirmExitMission ? 'Confirmations On' : 'Confirmations Off'}',
                accent: GameColors.gold,
                onTap: () => onOpenCategory(ControlCenterCategory.gameplay),
              ),
              const SizedBox(height: 10),
              SettingsCategoryCard(
                key: const ValueKey('cat-accessibility'),
                icon: Icons.accessibility_new_rounded,
                title: 'Accessibility',
                subtitle:
                    'Text scale, high contrast, reduced motion, and bin labels',
                summary: _accessibilitySummary(s),
                accent: GameColors.lavender,
                onTap: () =>
                    onOpenCategory(ControlCenterCategory.accessibility),
              ),
              const SizedBox(height: 18),
              const SettingsSectionHeader(
                'Communications & Records',
                accent: GameColors.gold,
              ),
              SettingsCategoryCard(
                key: const ValueKey('cat-notifications'),
                icon: Icons.notifications_active_rounded,
                title: 'Notifications',
                subtitle:
                    'Achievement honors, claimable rewards, and study alerts',
                summary: _notificationsSummary(s),
                accent: GameColors.gold,
                onTap: () =>
                    onOpenCategory(ControlCenterCategory.notifications),
              ),
              const SizedBox(height: 10),
              SettingsCategoryCard(
                key: const ValueKey('cat-data-storage'),
                icon: Icons.storage_rounded,
                title: 'Data & Storage',
                subtitle:
                    'Local save status, progression summary, and sync status',
                summary: 'Local Device Storage · Progress Preserved',
                accent: GameColors.mint,
                onTap: () => onOpenCategory(ControlCenterCategory.dataStorage),
              ),
              const SizedBox(height: 18),
              const SettingsSectionHeader(
                'Support & Information',
                accent: GameColors.muted,
              ),
              SettingsCategoryCard(
                key: const ValueKey('cat-help'),
                icon: Icons.help_center_rounded,
                title: 'Help & Support',
                subtitle:
                    'How to play, classifications, troubleshooting, and FAQ',
                summary: 'Guides · Troubleshooting · FAQ',
                accent: GameColors.orange,
                onTap: () => onOpenCategory(ControlCenterCategory.helpSupport),
              ),
              const SizedBox(height: 10),
              SettingsCategoryCard(
                key: const ValueKey('cat-about'),
                icon: Icons.info_outline_rounded,
                title: 'About EcoSort',
                subtitle: 'Tideglass Outpost overview, version, licenses, and privacy',
                summary: 'Version 0.1.0+1 · Tideglass Outpost',
                accent: GameColors.lavender,
                onTap: () => onOpenCategory(ControlCenterCategory.about),
              ),
              const SizedBox(height: 22),
              Container(
                decoration: settingsPanelDecoration(
                  context,
                  accent: const Color(0xFFF6A192),
                ),
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'SAFE PREFERENCES RESET',
                      style: outpostLabel(11.5, color: const Color(0xFFF6A192)),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Restore all audio, graphics, gameplay, accessibility, and notification settings to their factory defaults. Your player profile, XP, stars, archive discoveries, and achievements are never deleted.',
                      style: GameType.text(
                        12.5,
                        color: GameColors.muted,
                        height: 1.32,
                      ),
                    ),
                    const SizedBox(height: 12),
                    GameAction(
                      controller.resetting
                          ? 'Restoring Defaults...'
                          : 'Restore Default Preferences',
                      key: const ValueKey('restore-defaults-btn'),
                      tint: const Color(0xFFF6A192),
                      onPressed: () =>
                          _confirmRestoreDefaults(context, controller),
                      branded: true,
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

  String _audioSummary(AppSettings s) {
    if (!s.masterAudioEnabled) return 'Master Muted';
    final music = s.musicEnabled ? 'Music On' : 'Music Off';
    final sfxPct = (s.sfxVolume * 100).round();
    return s.sfxEnabled ? '$music · SFX $sfxPct%' : '$music · SFX Off';
  }

  String _accessibilitySummary(AppSettings s) {
    final parts = <String>['${s.textScale.label} Text'];
    if (s.highContrastEnabled) parts.add('High Contrast');
    if (s.reducedMotionEnabled) parts.add('Reduced Motion');
    return parts.join(' · ');
  }

  String _notificationsSummary(AppSettings s) {
    final active = <String>[];
    if (s.achievementNotificationsEnabled) active.add('Honors');
    if (s.rewardNotificationsEnabled) active.add('Rewards');
    if (s.learningRecommendationsEnabled) active.add('Study');
    if (active.isEmpty) return 'All Alerts Off';
    return '${active.join(', ')} On';
  }

  Future<void> _confirmRestoreDefaults(
    BuildContext context,
    SettingsController controller,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: GameColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: GameColors.edge.withValues(alpha: 0.7)),
        ),
        title: Text(
          'Restore Default Preferences?',
          style: GameType.text(19, weight: 820),
        ),
        content: Text(
          'This will reset your Audio & Haptics, Graphics & Display, Gameplay, Accessibility, and Notification preferences to default values.\n\nYour player profile, stars, XP, game history, Eco Archive discoveries, and Hall of Honors achievements will remain untouched.',
          style: GameType.text(13, color: GameColors.muted, height: 1.35),
        ),
        actions: [
          TextButton(
            key: const ValueKey('restore-defaults-cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const ValueKey('restore-defaults-confirm'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFF6A192),
              foregroundColor: GameColors.deep,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Restore Defaults'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      final ok = await controller.restoreDefaults();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: GameColors.surface,
          content: Text(
            ok
                ? 'Preferences restored to Tideglass Outpost defaults.'
                : 'Could not restore default preferences.',
            style: GameType.text(13.5, weight: 700),
          ),
        ),
      );
    }
  }
}

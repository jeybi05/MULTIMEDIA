import 'package:flutter/material.dart';

import '../../theme/game_theme.dart';
import '../../ui/outpost_style.dart';
import '../../data/local_sorting_progress.dart';
import '../widgets/settings_widgets.dart';

class DataStorageScreen extends StatefulWidget {
  const DataStorageScreen({this.progress, super.key});

  final LocalSortingProgress? progress;

  @override
  State<DataStorageScreen> createState() => _DataStorageScreenState();
}

class _DataStorageScreenState extends State<DataStorageScreen> {
  int _receiptCount = 0;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    if (widget.progress == null) {
      setState(() => _loaded = true);
      return;
    }
    final receipts = await widget.progress!.read();
    if (!mounted) return;
    setState(() {
      _receiptCount = receipts.length;
      _loaded = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: OutpostColors.ink,
      body: OutpostBackdrop(
        child: SafeArea(
          child: ListView(
            key: const ValueKey('data-storage-list'),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              SettingsHeroBanner(
                eyebrow: 'LOCAL DATA ARCHIVE',
                title: 'Data & Storage',
                subtitle: 'Your Tideglass Outpost progress is stored securely on this device. No account or internet connection required.',
                asset: 'assets/art/leaderboard/records_hall_hero.jpg',
                accent: GameColors.mint,
                onBack: () => Navigator.of(context).maybePop(),
              ),
              const SizedBox(height: 16),
              const SettingsSectionHeader(
                'Saved Data Summary',
                accent: GameColors.mint,
              ),
              Container(
                decoration: settingsPanelDecoration(
                  context,
                  accent: GameColors.mint,
                ),
                padding: const EdgeInsets.all(14),
                child: _loaded
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _DataRow(
                            icon: Icons.person_rounded,
                            label: 'Player Profile',
                            value: 'Saved on device',
                            accent: GameColors.mint,
                          ),
                          _DataRow(
                            icon: Icons.star_rounded,
                            label: 'Campaign Progress',
                            value: 'All levels and stars preserved',
                            accent: GameColors.gold,
                          ),
                          _DataRow(
                            icon: Icons.history_rounded,
                            label: 'Game History',
                            value: '$_receiptCount recorded sessions',
                            accent: GameColors.orange,
                          ),
                          _DataRow(
                            icon: Icons.science_rounded,
                            label: 'Eco Archive Discoveries',
                            value: 'Bookmarks and mastery records saved',
                            accent: GameColors.mint,
                          ),
                          _DataRow(
                            icon: Icons.emoji_events_rounded,
                            label: 'Achievements',
                            value: 'All unlocks and reward claims preserved',
                            accent: GameColors.gold,
                          ),
                          _DataRow(
                            icon: Icons.tune_rounded,
                            label: 'Application Preferences',
                            value: 'Audio, graphics, and accessibility saved',
                            accent: GameColors.lavender,
                            showDivider: false,
                          ),
                        ],
                      )
                    : const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Center(
                          child: CircularProgressIndicator(
                            semanticsLabel: 'Loading data summary',
                          ),
                        ),
                      ),
              ),
              const SizedBox(height: 16),
              const SettingsSectionHeader(
                'Synchronization Status',
                accent: GameColors.gold,
              ),
              Container(
                decoration: settingsPanelDecoration(
                  context,
                  accent: GameColors.gold,
                ),
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.cloud_off_rounded,
                      color: GameColors.muted,
                      size: 24,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'LOCAL STORAGE ONLY',
                            style: outpostLabel(11, color: GameColors.muted),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'EcoSort currently uses local device storage only. Cloud synchronization, cross-device backup, and account login are planned for a future version.',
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
              const SizedBox(height: 16),
              const SettingsSectionHeader(
                'Application Preferences',
                accent: GameColors.orange,
              ),
              Container(
                decoration: settingsPanelDecoration(
                  context,
                  accent: GameColors.orange,
                ),
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ABOUT PREFERENCES STORAGE',
                      style: outpostLabel(11, color: GameColors.orange),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Audio, graphics, accessibility, and notification preferences are stored separately from campaign progress. Restoring default preferences from the Control Center resets preferences only and never deletes game history or achievements.',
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

class _DataRow extends StatelessWidget {
  const _DataRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
    this.showDivider = true,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color accent;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Icon(icon, size: 18, color: accent),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: GameType.text(14, weight: 740)),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      style: GameType.text(12, color: GameColors.muted),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.check_circle_rounded,
                size: 16,
                color: GameColors.mint,
              ),
            ],
          ),
        ),
        if (showDivider) const Divider(height: 1, color: Color(0x287EC2CD)),
      ],
    );
  }
}

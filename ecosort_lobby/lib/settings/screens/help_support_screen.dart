import 'package:flutter/material.dart';

import '../../expedition/expedition_scope.dart';
import '../../theme/game_theme.dart';
import '../../ui/outpost_style.dart';
import '../data/support_report_gateway.dart';
import '../widgets/settings_widgets.dart';
import 'support_report_screen.dart';
import 'support_conversations_screen.dart';

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({this.playerId, this.supportGateway, super.key});

  final String? playerId;
  final SupportReportGateway? supportGateway;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: OutpostColors.ink,
      body: OutpostBackdrop(
        child: SafeArea(
          child: ListView(
            key: const ValueKey('help-support-list'),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              SettingsHeroBanner(
                eyebrow: 'OUTPOST INFORMATION CENTER',
                title: 'Help & Support',
                subtitle: 'How to play, waste classifications, troubleshooting, and frequently asked questions.',
                asset: 'assets/art/stations/quiz.webp',
                accent: GameColors.orange,
                onBack: () => Navigator.of(context).maybePop(),
              ),
              const SizedBox(height: 16),
              const SettingsSectionHeader('Contact EcoSort', accent: GameColors.mint),
              for (final kind in SupportReportKind.values) ...[
                SettingsCategoryCard(
                  icon: kind.icon,
                  title: kind.title,
                  subtitle: switch (kind) {
                    SupportReportKind.feedback => 'Share a suggestion with the EcoSort team.',
                    SupportReportKind.bug => 'Tell the team about a gameplay or app issue.',
                  },
                  summary: 'Online support',
                  accent: kind.accent,
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => SupportReportScreen(
                        kind: kind,
                        gateway: supportGateway,
                        playerId: playerId,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              SettingsCategoryCard(
                icon: Icons.chat_bubble_outline,
                title: 'Support Conversations',
                subtitle: 'Read replies and follow up on your reports.',
                summary: 'Your reports',
                accent: GameColors.mint,
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => SupportConversationsScreen(
                      gateway: supportGateway,
                      playerId: playerId,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              if (ExpeditionScope.maybeOf(context) != null) ...[
                OutlinedButton.icon(
                  onPressed: () => replayExpeditionOnboarding(context),
                  icon: const Icon(Icons.replay_rounded),
                  label: const Text('Replay Onboarding'),
                ),
                const SizedBox(height: 12),
              ],
              const SettingsSectionHeader(
                'Station Guides',
                accent: GameColors.orange,
              ),
              _HelpCard(
                icon: Icons.inventory_2_rounded,
                title: 'Waste Catcher — Sorting Depot',
                accent: GameColors.orange,
                items: const [
                  'Waste items fall from above. Touch and hold any item to pause its drop.',
                  'Drag the held item toward the correct stationary classification bin at the bottom.',
                  'Release inside the bin opening — above the bin lip — to record a sort.',
                  'Correct sorts earn +100 pts (more with combo streaks on Level 2+).',
                  'Wrong sorts cost −25 pts and one life. Missed items cost −15 pts.',
                  'You need 5, 4, or 3 starting lives depending on your level group.',
                  'Win by meeting the target score and accuracy before time runs out.',
                ],
              ),
              const SizedBox(height: 10),
              _HelpCard(
                icon: Icons.park_rounded,
                title: 'Living Maze — Research Gardens',
                accent: GameColors.mint,
                items: const [
                  'Your item appears in the top deck. Hold it and trace the limestone paths.',
                  'Hedges act as walls — the item cannot pass through them.',
                  'Navigate to the labeled delivery bay matching the item\'s material type.',
                  'Five material bays: Paper, Organic, Plastic, Glass, Metal.',
                  'Wrong deliveries cost one life and deduct 25 pts.',
                  'Finish all required correct deliveries with time and lives remaining.',
                ],
              ),
              const SizedBox(height: 10),
              _HelpCard(
                icon: Icons.science_rounded,
                title: 'Eco Quiz — Field Laboratory',
                accent: GameColors.lavender,
                items: const [
                  'Six question types: visual identification, material classification, true/false, scenario, matching, and sequence.',
                  'Read each question carefully and select or arrange the correct answer.',
                  'The timer pauses while you read answer feedback after each question.',
                  'Incorrect answers reduce your mission energy and total score.',
                  'The quiz ends when all questions are completed or energy reaches zero.',
                ],
              ),
              const SizedBox(height: 16),
              const SettingsSectionHeader(
                'Progression & Rewards',
                accent: GameColors.gold,
              ),
              _HelpCard(
                icon: Icons.star_rounded,
                title: 'Stars, XP, and Career Levels',
                accent: GameColors.gold,
                items: const [
                  'Each mission awards 1–3 stars based on score, accuracy, and remaining lives.',
                  'XP is awarded once per first completion — replaying does not grant extra XP.',
                  'Your Career Level increases as you accumulate XP across all three stations.',
                  'Highest star counts are preserved when you replay a level.',
                ],
              ),
              const SizedBox(height: 10),
              _HelpCard(
                icon: Icons.emoji_events_rounded,
                title: 'Achievements & Rewards',
                accent: GameColors.gold,
                items: const [
                  'Open Hall of Honors from the trophy icon on the Home screen.',
                  'Achievements unlock automatically as you meet their conditions.',
                  'Navigate to each achievement and tap Claim Reward when available.',
                  'Claimed titles, seals, and trophies are permanently preserved.',
                  'Set a Featured Honor from your achievement detail page to display it on your profile.',
                ],
              ),
              const SizedBox(height: 10),
              _HelpCard(
                icon: Icons.book_rounded,
                title: 'Eco Archive & Specimen Mastery',
                accent: GameColors.mint,
                items: const [
                  'Open the Guide tab to access the Eco Archive.',
                  'Specimens are discovered the first time you encounter them in any game mode.',
                  'Mastery requires 5+ encounters, 80%+ accuracy, and 3+ correct sorts.',
                  'Bookmark specimens you are studying — they appear in your Learning Journal.',
                  'Archive discoveries and mastery are unaffected by settings resets.',
                ],
              ),
              const SizedBox(height: 16),
              const SettingsSectionHeader(
                'Troubleshooting',
                accent: GameColors.muted,
              ),
              _HelpCard(
                icon: Icons.volume_off_rounded,
                title: 'Audio Not Playing',
                accent: GameColors.orange,
                items: const [
                  'Check that Master Audio is enabled in Outpost Control Center → Audio & Haptics.',
                  'Verify your device volume and silent/mute switch.',
                  'Background music is off by default — enable it in Audio & Haptics.',
                  'The emulator environment may not output audio to external speakers — this is expected.',
                ],
              ),
              const SizedBox(height: 10),
              _HelpCard(
                icon: Icons.speed_rounded,
                title: 'Visual Performance',
                accent: GameColors.mint,
                items: const [
                  'Open Outpost Control Center → Graphics & Display.',
                  'Select Battery Saver to minimize decorative particles and animations.',
                  'Enable Reduced Motion in Accessibility to further reduce motion effects.',
                  'Gameplay item movement, maze physics, and quiz timers are unaffected.',
                ],
              ),
              const SizedBox(height: 16),
              const SettingsSectionHeader(
                'Frequently Asked Questions',
                accent: GameColors.lavender,
              ),
              _FaqSection(
                faqs: const [
                  _Faq(
                    q: 'Will my progress remain after closing the app?',
                    a: 'Yes. All campaign progress, stars, XP, archive discoveries, and achievements are saved automatically on your device using secure local storage.',
                  ),
                  _Faq(
                    q: 'Will restoring default preferences delete my progress?',
                    a: 'No. Restore Default Preferences only resets audio, graphics, accessibility, and notification preferences. Your player profile, game history, achievements, and all progression data are never deleted.',
                  ),
                  _Faq(
                    q: 'Why are some levels locked?',
                    a: 'Levels unlock in sequence — you must complete a level before the next one becomes available. Stage groups also unlock progressively as you complete all levels in the previous stage.',
                  ),
                  _Faq(
                    q: 'Why are global rankings unavailable?',
                    a: 'EcoSort currently runs entirely offline with local storage. Global leaderboard rankings require a shared backend server which will be introduced in a future version.',
                  ),
                  _Faq(
                    q: 'How do I reduce visual effects for better performance?',
                    a: 'Go to Outpost Control Center → Graphics & Display and select Battery Saver. You can also enable Reduced Motion in Accessibility for minimal animation.',
                  ),
                  _Faq(
                    q: 'How can I disable music or vibration?',
                    a: 'Go to Outpost Control Center → Audio & Haptics. Toggle Background Music or Haptic Feedback independently. You can also access these from the pause menu inside any active mission.',
                  ),
                  _Faq(
                    q: 'How does specimen mastery work?',
                    a: 'A specimen reaches Mastered status after 5+ sorting encounters with 80%+ accuracy and at least 3 correct sorts across any combination of Waste Catcher, Living Maze, and Eco Quiz.',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HelpCard extends StatelessWidget {
  const _HelpCard({
    required this.icon,
    required this.title,
    required this.accent,
    required this.items,
  });

  final IconData icon;
  final String title;
  final Color accent;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: settingsPanelDecoration(context, accent: accent),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(title, style: GameType.text(15, weight: 780)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (int i = 0; i < items.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${i + 1}. ',
                    style: GameType.text(12.5, weight: 800, color: accent),
                  ),
                  Expanded(
                    child: Text(
                      items[i],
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
        ],
      ),
    );
  }
}

class _Faq {
  const _Faq({required this.q, required this.a});
  final String q;
  final String a;
}

class _FaqSection extends StatefulWidget {
  const _FaqSection({required this.faqs});
  final List<_Faq> faqs;

  @override
  State<_FaqSection> createState() => _FaqSectionState();
}

class _FaqSectionState extends State<_FaqSection> {
  final Set<int> _open = {};

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: settingsPanelDecoration(context, accent: GameColors.lavender),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (int i = 0; i < widget.faqs.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: Color(0x287EC2CD)),
            _FaqTile(
              faq: widget.faqs[i],
              open: _open.contains(i),
              onToggle: () => setState(() {
                if (_open.contains(i)) {
                  _open.remove(i);
                } else {
                  _open.add(i);
                }
              }),
            ),
          ],
        ],
      ),
    );
  }
}

class _FaqTile extends StatelessWidget {
  const _FaqTile({
    required this.faq,
    required this.open,
    required this.onToggle,
  });
  final _Faq faq;
  final bool open;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: ValueKey('faq-${faq.q.hashCode}'),
      onTap: onToggle,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(faq.q, style: GameType.text(14, weight: 740)),
                ),
                const SizedBox(width: 8),
                Icon(
                  open ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                  color: GameColors.muted,
                  size: 20,
                ),
              ],
            ),
            if (open) ...[
              const SizedBox(height: 8),
              Text(
                faq.a,
                style: GameType.text(13, color: GameColors.muted, height: 1.4),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

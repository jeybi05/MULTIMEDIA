import 'package:flutter/material.dart';

import '../../theme/game_theme.dart';
import '../widgets/leaderboard_widgets.dart';

class RankingRulesScreen extends StatelessWidget {
  const RankingRulesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: GameColors.deep,
      appBar: AppBar(
        backgroundColor: GameColors.deep,
        title: Text(
          'Ranking Rules & Eligibility',
          style: GameType.text(20, weight: 810),
        ),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: const [
            _RuleCard(
              title: 'ELIGIBLE SESSIONS',
              body: 'Only valid completed missions in Waste Catcher, Maze Waste Sorting, and Eco Quiz count toward Outpost Records. Tutorials, practice drills, failed runs, abandoned attempts, and duplicate submissions are excluded.',
            ),
            SizedBox(height: 10),
            _RuleCard(
              title: 'OFFICIAL SCORES & STARS',
              body: 'Each game board uses your highest eligible score. Overall uses the best stars per distinct level, up to 180 stars. Score-affecting custom configurations are excluded from official standings.',
            ),
            SizedBox(height: 10),
            _RuleCard(
              title: 'ACCURACY CALCULATION',
              body: 'Aggregate accuracy uses underlying recorded outcomes (Waste Catcher: correct / processed items; Living Maze: correct / delivered items; Eco Quiz: correct / answered questions). Runs with zero applicable attempts show "—".',
            ),
            SizedBox(height: 10),
            _RuleCard(
              title: 'TIE-BREAKING ORDER',
              body: 'Higher score or star total, then higher accuracy, then earlier server receipt time. A stable server key breaks exact ties.',
            ),
            SizedBox(height: 10),
            _RuleCard(
              title: 'TIME PERIOD WINDOWS (ASIA/MANILA)',
              body: 'Daily, weekly (Monday start), and monthly windows use Manila time and the time the server received the session. All Time covers all eligible sessions.',
            ),
            SizedBox(height: 10),
            _RuleCard(
              title: 'LOCAL VS. OFFICIAL ONLINE RANKINGS',
              body: 'Official ranks load when the server is available. Local performance belongs to this device.',
            ),
          ],
        ),
      ),
    );
  }
}

class _RuleCard extends StatelessWidget {
  const _RuleCard({required this.title, required this.body});
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Container(
    decoration: recordsCardDecoration(),
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: GameType.label(11, color: GameColors.gold)),
        const SizedBox(height: 6),
        Text(body, style: GameType.text(14, height: 1.35)),
      ],
    ),
  );
}

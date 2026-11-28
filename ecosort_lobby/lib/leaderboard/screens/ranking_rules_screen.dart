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
              body:
                  'Only valid completed missions in Waste Catcher, Maze Waste Sorting, and Eco Quiz count toward Outpost Records. Tutorials, practice drills, failed runs, abandoned attempts, and duplicate submissions are excluded.',
            ),
            SizedBox(height: 10),
            _RuleCard(
              title: 'TOTAL SCORE & REPLAYS',
              body:
                  'Total Score sums the scores of your distinct completed sessions in the selected game mode and time window. Each legitimately completed replay counts once per unique session, while campaign XP remains one-time per level.',
            ),
            SizedBox(height: 10),
            _RuleCard(
              title: 'ACCURACY CALCULATION',
              body:
                  'Aggregate accuracy uses underlying recorded outcomes (Waste Catcher: correct / processed items; Living Maze: correct / delivered items; Eco Quiz: correct / answered questions). Runs with zero applicable attempts show "—".',
            ),
            SizedBox(height: 10),
            _RuleCard(
              title: 'TIE-BREAKING ORDER',
              body:
                  '1. Higher Total Score\n2. Higher Aggregate Accuracy\n3. Earlier Achievement Time',
            ),
            SizedBox(height: 10),
            _RuleCard(
              title: 'TIME PERIOD WINDOWS (ASIA/MANILA)',
              body:
                  'Daily covers the current calendar day. Weekly runs Monday 00:00 through Sunday 23:59. Monthly covers the calendar month. All Time includes all eligible recorded sessions.',
            ),
            SizedBox(height: 10),
            _RuleCard(
              title: 'LOCAL VS. OFFICIAL ONLINE RANKINGS',
              body:
                  'When offline or before connecting to the shared EcoSort server, Outpost Records displays your verified local device performance honestly without assigning a simulated global rank.',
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

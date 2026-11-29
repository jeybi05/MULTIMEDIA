import 'package:flutter/material.dart';

import '../../theme/game_theme.dart';
import '../models/archive_models.dart';
import '../widgets/archive_widgets.dart';

class LearningArticlesScreen extends StatelessWidget {
  const LearningArticlesScreen({required this.articles, super.key});

  final ArchiveEntries articles;

  @override
  Widget build(BuildContext context) {
    final entries = articles.entries.toList()
      ..sort(
        (first, second) =>
            (first.value['title'] ?? '').compareTo(second.value['title'] ?? ''),
      );
    return Scaffold(
      backgroundColor: GameColors.deep,
      appBar: AppBar(
        backgroundColor: GameColors.deep,
        title: Text('Learning Articles', style: GameType.text(20, weight: 810)),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            if (entries.isEmpty)
              Text(
                'No learning articles are available. Check again when you’re online.',
                style: GameType.text(14, color: GameColors.muted),
              ),
            for (final entry in entries)
              if (entry.value case {'title': final title, 'body': final body})
                Container(
                  key: ValueKey(entry.key),
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: archiveCardDecoration(),
                  child: ExpansionTile(
                    iconColor: GameColors.mint,
                    collapsedIconColor: GameColors.mint,
                    title: Text(title, style: GameType.text(16, weight: 770)),
                    expandedCrossAxisAlignment: CrossAxisAlignment.start,
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    children: [
                      SelectableText(
                        body,
                        style: GameType.text(14, height: 1.4),
                      ),
                      if (entry.value['sources'] case final sources?) ...[
                        const SizedBox(height: 12),
                        Text(
                          'EDUCATIONAL SOURCES',
                          style: GameType.label(11, color: GameColors.mint),
                        ),
                        const SizedBox(height: 4),
                        SelectableText(
                          sources,
                          style: GameType.text(13, height: 1.35),
                        ),
                      ],
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../models/level_definition.dart';
import '../models/lobby_data.dart';
import '../theme/game_theme.dart';
import '../ui/outpost_style.dart';
import '../ui/game_controls.dart';
import 'maze_levels.dart';
import 'maze_style.dart';

class MazeCampaignScreen extends StatefulWidget {
  const MazeCampaignScreen({
    required this.mode,
    required this.onRefresh,
    required this.onPlay,
    required this.onTutorial,
    this.initialLevelId,
    super.key,
  });

  final ModeProgress mode;
  final Future<ModeProgress> Function() onRefresh;
  final Future<String?> Function(PlayRecommendation) onPlay;
  final Future<bool> Function(bool canPlay) onTutorial;
  final String? initialLevelId;

  @override
  State<MazeCampaignScreen> createState() => _MazeCampaignScreenState();
}

class _MazeCampaignScreenState extends State<MazeCampaignScreen> {
  late ModeProgress _mode = widget.mode;
  late String? _selected =
      widget.initialLevelId ??
      _mode.launch?.level.selectionId ??
      _mode.publishedLevels.firstOrNull?.selectionId;
  bool _navigating = false;

  List<CampaignStage> get _stages {
    final stages = {
      for (final stage
          in _mode.publishedLevels
              .map((level) => level.definition?.stage)
              .nonNulls)
        stage.id: stage,
    }.values.toList();
    return stages..sort((a, b) => a.order.compareTo(b.order));
  }

  LevelProgress? get _selectedLevel => _mode.publishedLevels
      .where((level) => level.selectionId == _selected)
      .firstOrNull;

  Future<void> _navigate({required bool tutorial}) async {
    if (_navigating) return;
    _navigating = true;
    try {
      final selected = _selectedLevel;
      final launch = selected == null ? null : _mode.launchLevel(selected);
      if (tutorial && !await widget.onTutorial(launch != null)) return;
      if (!mounted || launch == null) return;
      final returned = await widget.onPlay(launch);
      if (!mounted) return;
      final refreshed = await widget.onRefresh();
      if (mounted) {
        setState(() {
          _mode = refreshed;
          _selected = returned ?? _selected;
        });
      }
    } finally {
      _navigating = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selectedLevel;
    final maze = selected == null ? null : mazeLevelFor(selected.selectionId);
    final stage = selected?.definition?.stage;
    final access = selected == null
        ? LevelAccess.disabled
        : _mode.accessFor(selected);
    final playable =
        selected != null && _mode.launchLevel(selected) != null && maze != null;
    return Scaffold(
      backgroundColor: mazeDark,
      appBar: outpostAppBar(
        context,
        title: 'Living Maze',
        actions: [
          TextButton.icon(
            key: const ValueKey('maze-how-to-play'),
            onPressed: () => _navigate(tutorial: true),
            icon: const Icon(Icons.menu_book_outlined, size: 19),
            label: const Text('How to Play'),
            style: TextButton.styleFrom(foregroundColor: OutpostColors.lime),
          ),
          const SizedBox(width: 5),
        ],
      ),
      body: OutpostBackdrop(
        child: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 20),
                children: [
                  OutpostFrame(
                    padding: EdgeInsets.zero,
                    child: Stack(
                      children: [
                        const Positioned.fill(child: MazeScenery(mazePanorama)),
                        ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 168),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 56, 16, 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'TIDEGLASS BOTANICAL PARK',
                                  style: outpostLabel(12, color: mazeCream),
                                ),
                                const SizedBox(height: 6),
                                const OutpostTitle(
                                  'Maze Waste Sorting',
                                  size: 32,
                                ),
                                const SizedBox(height: 9),
                                Text(
                                  _mode.isComplete
                                      ? 'Campaign cleared'
                                      : '${_mode.cleared} / ${_mode.totalPublishedLevels} cleared',
                                  style: GameType.text(
                                    14,
                                    weight: 720,
                                    color: OutpostColors.lime,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 15,
                    runSpacing: 7,
                    children: [
                      Text(
                        '★ ${_mode.stars} / ${_mode.maxStars} stars',
                        style: GameType.text(14, color: GameColors.gold),
                      ),
                      Text(
                        'Personal best ${_mode.personalBestScore == null ? '—' : compactNumber(_mode.personalBestScore!)}',
                        style: GameType.text(14, color: GameColors.muted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  AnimatedMeter(
                    value: _mode.completion,
                    label: 'Maze campaign progress',
                    tint: OutpostColors.lime,
                    height: 6,
                  ),
                  const SizedBox(height: 15),
                  Wrap(
                    spacing: 7,
                    runSpacing: 6,
                    children: [
                      for (final entry in _stages)
                        ChoiceChip(
                          key: ValueKey('maze-stage-${entry.order}'),
                          label: Text(entry.name),
                          selectedColor: mazeChipSelection,
                          backgroundColor: mazeDark,
                          checkmarkColor: OutpostColors.lime,
                          labelStyle: GameType.text(
                            13,
                            color: OutpostColors.cream,
                            weight: 650,
                          ),
                          side: const BorderSide(color: mazeEdge),
                          selected: entry.id == stage?.id,
                          onSelected: (_) {
                            final levels = _mode.publishedLevels.where(
                              (level) =>
                                  level.definition?.stage?.id == entry.id,
                            );
                            final first =
                                levels
                                    .where(
                                      (level) =>
                                          level.state == LevelState.available,
                                    )
                                    .firstOrNull ??
                                levels.first;
                            setState(() => _selected = first.selectionId);
                          },
                        ),
                    ],
                  ),
                  if (stage != null) ...[
                    const SizedBox(height: 12),
                    _StageTrail(
                      stage: stage,
                      levels: _mode.publishedLevels
                          .where(
                            (level) => level.definition?.stage?.id == stage.id,
                          )
                          .toList(),
                      selected: _selected,
                      onSelect: (level) =>
                          setState(() => _selected = level.selectionId),
                    ),
                  ],
                  if (selected != null && maze != null) ...[
                    const SizedBox(height: 12),
                    OutpostFrame(
                      accent: false,
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'LEVEL ${selected.number}  ·  ${selected.definition!.difficulty.toUpperCase()}',
                            style: outpostLabel(12, color: OutpostColors.lime),
                          ),
                          const SizedBox(height: 5),
                          OutpostTitle(selected.title, size: 26),
                          const SizedBox(height: 4),
                          Text(
                            maze.definition.description,
                            style: GameType.text(14, color: GameColors.muted),
                          ),
                          const SizedBox(height: 10),
                          for (final goal in maze.definition.objectives)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text('• $goal', style: GameType.text(14)),
                            ),
                          if (selected.personalBestScore case final score?)
                            Text(
                              'Best ${compactNumber(score)}  ·  ${selected.stars} stars',
                              style: GameType.text(13, color: GameColors.gold),
                            ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 5,
                            children: [
                              for (final material in maze.materials)
                                MaterialLabel(material),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(14, 6, 14, 8),
        child: GameAction(
          key: const ValueKey('maze-play-level'),
          switch (access) {
            LevelAccess.available => 'Play Level',
            LevelAccess.cleared => 'Replay Level',
            LevelAccess.locked => 'Clear the previous level to unlock',
            LevelAccess.disabled => 'Level unavailable',
          },
          tint: playable ? OutpostColors.lime : mazeDisabledTint,
          onPressed: playable ? () => _navigate(tutorial: false) : null,
          branded: true,
        ),
      ),
    );
  }
}

class _StageTrail extends StatelessWidget {
  const _StageTrail({
    required this.stage,
    required this.levels,
    required this.selected,
    required this.onSelect,
  });
  final CampaignStage stage;
  final List<LevelProgress> levels;
  final String? selected;
  final ValueChanged<LevelProgress> onSelect;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(18),
    child: Stack(
      children: [
        Positioned.fill(child: MazeScenery(stage.art)),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 18, 10, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                stage.name,
                textAlign: TextAlign.center,
                style: GameType.text(21, weight: 820, color: mazeCream),
              ),
              const SizedBox(height: 16),
              Stack(
                alignment: Alignment.center,
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 21),
                    child: Divider(height: 2, color: mazeCream, thickness: 2),
                  ),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 7,
                    runSpacing: 8,
                    children: [
                      for (final level in levels)
                        _TrailNode(
                          level: level,
                          selected: selected == level.selectionId,
                          onTap: () => onSelect(level),
                        ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _TrailNode extends StatelessWidget {
  const _TrailNode({
    required this.level,
    required this.selected,
    required this.onTap,
  });
  final LevelProgress level;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tint = switch (level.state) {
      LevelState.cleared => OutpostColors.lime,
      LevelState.available => GameColors.gold,
      LevelState.locked => GameColors.muted,
    };
    return GamePressable(
      key: ValueKey('maze-level-${level.number}'),
      label: 'Level ${level.number}, ${level.state.name}, ${level.stars} stars',
      selected: selected,
      onPressed: onTap,
      child: Container(
        width: 46,
        height: 55,
        decoration: BoxDecoration(
          color: selected ? OutpostColors.selected : mazeDark,
          border: Border.all(color: tint, width: selected ? 2.5 : 1),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${level.number}',
              style: GameType.text(19, weight: 820, color: tint),
            ),
            Icon(
              switch (level.state) {
                LevelState.cleared => Icons.star_rounded,
                LevelState.available => Icons.play_arrow_rounded,
                LevelState.locked => Icons.lock_outline_rounded,
              },
              size: 13,
              color: tint,
            ),
          ],
        ),
      ),
    );
  }
}

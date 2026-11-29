import 'package:flutter/material.dart';

import '../expedition/supabase_auth_repository.dart';
import '../models/level_definition.dart';
import '../models/lobby_data.dart';
import '../theme/game_theme.dart';
import '../ui/outpost_style.dart';
import 'quiz_levels.dart';
import 'quiz_online_pilot.dart';
import 'quiz_style.dart';

class QuizCampaignScreen extends StatefulWidget {
  const QuizCampaignScreen({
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
  final Future<bool> Function(bool) onTutorial;
  final String? initialLevelId;

  @override
  State<QuizCampaignScreen> createState() => _QuizCampaignScreenState();
}

class _QuizCampaignScreenState extends State<QuizCampaignScreen> {
  late ModeProgress _mode = widget.mode;
  late String? _selected =
      widget.initialLevelId ??
      _mode.launch?.level.selectionId ??
      _mode.publishedLevels.firstOrNull?.selectionId;
  bool _navigating = false;
  String? _error;

  LevelProgress? get _selectedLevel => _mode.publishedLevels
      .where((level) => level.selectionId == _selected)
      .firstOrNull;

  Future<void> _launch({bool tutorial = false}) async {
    if (_navigating) return;
    _navigating = true;
    try {
      final selected = _selectedLevel;
      final launch = selected == null ? null : _mode.launchLevel(selected);
      if (tutorial && !await widget.onTutorial(launch != null)) return;
      if (!mounted || launch == null) return;
      final id = await widget.onPlay(launch);
      if (!mounted) return;
      final updated = await widget.onRefresh();
      if (mounted) {
        setState(() {
          _mode = updated;
          _selected = id ?? _selected;
          _error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Campaign records could not refresh. Reopen the campaign to try again.',
        );
      }
    } finally {
      _navigating = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selectedLevel;
    final stage = selected?.definition?.stage;
    final config = selected == null ? null : quizLevelFor(selected.selectionId);
    final canPlay =
        selected != null &&
        _mode.launchLevel(selected) != null &&
        config != null;
    final visibleStages = {
      for (final entry
          in _mode.publishedLevels
              .map((level) => level.definition?.stage)
              .nonNulls)
        entry.id: entry,
    }.values.toList()..sort((a, b) => a.order.compareTo(b.order));
    final nodes = _mode.publishedLevels
        .where((entry) => entry.definition?.stage?.id == stage?.id)
        .toList();
    return Scaffold(
      backgroundColor: labDark,
      appBar: outpostAppBar(
        context,
        title: 'Field Laboratory',
        actions: [
          TextButton.icon(
            key: const ValueKey('quiz-tutorial'),
            onPressed: () => _launch(tutorial: true),
            icon: const Icon(Icons.menu_book_outlined, size: 17),
            label: const Text('How to Play'),
            style: TextButton.styleFrom(
              foregroundColor: labAccent,
              padding: const EdgeInsets.symmetric(horizontal: 9),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: OutpostBackdrop(
        child: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 16),
                children: [
                  OutpostFrame(
                    padding: EdgeInsets.zero,
                    child: Stack(
                      children: [
                        const Positioned.fill(
                          child: LabArt(
                            quizHall,
                            alignment: Alignment.centerRight,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(17, 73, 16, 17),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'TIDEGLASS OUTPOST',
                                style: outpostLabel(12, color: labGold),
                              ),
                              const SizedBox(height: 5),
                              const OutpostTitle('Eco Quiz', size: 40),
                              const SizedBox(height: 8),
                              Text(
                                _mode.isComplete
                                    ? 'Research campaign cleared'
                                    : '${_mode.cleared} of ${_mode.totalPublishedLevels} missions cleared',
                                style: GameType.text(
                                  15,
                                  color: labAccent,
                                  weight: 700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (mobileSupabaseConfigured) ...[
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      key: const ValueKey('quiz-online-pilot'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: labAccent,
                      ),
                      onPressed: () => openOnlineQuizPilot(context),
                      icon: const Icon(Icons.cloud_outlined),
                      label: const Text('Online quiz pilot'),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 12,
                    runSpacing: 5,
                    children: [
                      Text(
                        '★ ${_mode.stars} / ${_mode.maxStars} stars',
                        style: GameType.text(14, color: labGold, weight: 690),
                      ),
                      Text(
                        'Best ${_mode.personalBestScore == null ? '—' : compactNumber(_mode.personalBestScore!)}',
                        style: GameType.text(14, color: GameColors.muted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: _mode.completion,
                      minHeight: 5,
                      color: labAccent,
                      backgroundColor: labPanel,
                      semanticsLabel: 'Eco Quiz campaign progress',
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final entry in visibleStages)
                        ChoiceChip(
                          key: ValueKey('quiz-stage-${entry.order}'),
                          selected: stage?.id == entry.id,
                          label: Text(entry.name),
                          selectedColor: OutpostColors.selected,
                          backgroundColor: labPanel,
                          side: const BorderSide(color: labLine),
                          checkmarkColor: labAccent,
                          labelStyle: GameType.text(
                            13,
                            color: OutpostColors.cream,
                            weight: 650,
                          ),
                          onSelected: (_) {
                            final inStage = _mode.publishedLevels.where(
                              (level) =>
                                  level.definition?.stage?.id == entry.id,
                            );
                            final target =
                                inStage
                                    .where(
                                      (level) =>
                                          level.state == LevelState.available,
                                    )
                                    .firstOrNull ??
                                inStage.first;
                            setState(() => _selected = target.selectionId);
                          },
                        ),
                    ],
                  ),
                  if (stage != null) ...[
                    const SizedBox(height: 12),
                    _MissionDeck(
                      stage: stage,
                      nodes: nodes,
                      selected: _selected,
                      onChoose: (id) => setState(() => _selected = id),
                    ),
                  ],
                  if (config != null && selected != null) ...[
                    const SizedBox(height: 12),
                    OutpostFrame(
                      accent: false,
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'MISSION ${selected.number}  /  ${config.definition.difficulty.toUpperCase()}',
                            style: outpostLabel(12, color: labGold),
                          ),
                          const SizedBox(height: 6),
                          OutpostTitle(selected.title, size: 26),
                          const SizedBox(height: 5),
                          Text(
                            config.definition.description,
                            style: GameType.text(
                              14,
                              height: 1.26,
                              color: GameColors.muted,
                            ),
                          ),
                          const SizedBox(height: 10),
                          for (final objective in config.definition.objectives)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text(
                                '• $objective',
                                style: GameType.text(14),
                              ),
                            ),
                          if (selected.personalBestScore case final score?)
                            Text(
                              'Personal best ${compactNumber(score)} · ${selected.stars} stars',
                              style: GameType.text(14, color: labGold),
                            ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 9,
                            runSpacing: 7,
                            children: [
                              for (final kind
                                  in config.slots
                                      .map((slot) => slot.kind)
                                      .toSet())
                                Text(
                                  kind.label,
                                  style: GameType.text(
                                    12,
                                    color: labAccent,
                                    weight: 710,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (_error case final error?)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(error),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(14, 6, 14, 10),
        child: LabAction(
          canPlay
              ? (selected.state == LevelState.cleared
                    ? 'Replay Mission'
                    : 'Begin Mission')
              : 'Clear prerequisite to unlock',
          key: const ValueKey('quiz-launch'),
          icon: canPlay ? Icons.arrow_forward_rounded : Icons.lock_outline,
          onPress: canPlay ? _launch : null,
        ),
      ),
    );
  }
}

class _MissionDeck extends StatelessWidget {
  const _MissionDeck({
    required this.stage,
    required this.nodes,
    required this.selected,
    required this.onChoose,
  });
  final CampaignStage stage;
  final List<LevelProgress> nodes;
  final String? selected;
  final ValueChanged<String> onChoose;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(17),
    child: Stack(
      children: [
        Positioned.fill(child: LabArt(stage.art, shade: .94)),
        Padding(
          padding: const EdgeInsets.fromLTRB(11, 16, 11, 15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                stage.name,
                textAlign: TextAlign.center,
                style: GameType.text(20, weight: 830, color: GameColors.ink),
              ),
              const SizedBox(height: 12),
              Stack(
                alignment: Alignment.center,
                children: [
                  const Divider(color: labGold, indent: 32, endIndent: 32),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 7,
                    runSpacing: 8,
                    children: [
                      for (final level in nodes)
                        Semantics(
                          button: true,
                          selected: selected == level.selectionId,
                          label:
                              'Mission ${level.number}, ${level.state.name}, ${level.stars} stars',
                          child: Material(
                            color: selected == level.selectionId
                                ? OutpostColors.selected
                                : labDark,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(
                                color: selected == level.selectionId
                                    ? labAccent
                                    : labLine,
                                width: 1.5,
                              ),
                            ),
                            child: InkWell(
                              key: ValueKey('quiz-level-${level.number}'),
                              onTap: () => onChoose(level.selectionId),
                              borderRadius: BorderRadius.circular(12),
                              child: SizedBox(
                                width: 46,
                                height: 53,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      '${level.number}',
                                      style: GameType.text(
                                        18,
                                        weight: 820,
                                        color: labAccent,
                                      ),
                                    ),
                                    Icon(
                                      switch (level.state) {
                                        LevelState.cleared =>
                                          Icons.star_rounded,
                                        LevelState.available =>
                                          Icons.play_arrow_rounded,
                                        LevelState.locked => Icons.lock_outline,
                                      },
                                      size: 13,
                                      color: level.state == LevelState.locked
                                          ? GameColors.muted
                                          : labGold,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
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

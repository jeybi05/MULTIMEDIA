import 'package:flutter/material.dart';

import '../models/level_definition.dart';
import '../models/lobby_data.dart';
import '../theme/game_theme.dart';
import '../ui/outpost_style.dart';
import '../ui/game_controls.dart';
import '../ui/game_glyph.dart';
import 'depot_route.dart';
import 'level_briefing.dart';
import 'stage_selector.dart';

class WasteCatcherLevelScreen extends StatefulWidget {
  const WasteCatcherLevelScreen({
    required this.campaign,
    required this.onRetry,
    required this.onPlay,
    required this.onHowToPlay,
    this.initialLevelId,
    super.key,
  });

  final Future<ModeProgress> campaign;
  final Future<ModeProgress> Function() onRetry;
  final Future<String?> Function(PlayRecommendation) onPlay;
  final Future<String?> Function(ModeProgress, LevelProgress?) onHowToPlay;
  final String? initialLevelId;

  @override
  State<WasteCatcherLevelScreen> createState() =>
      _WasteCatcherLevelScreenState();
}

class _WasteCatcherLevelScreenState extends State<WasteCatcherLevelScreen> {
  late Future<ModeProgress> _campaign = widget.campaign;
  String? _selectedId;
  bool _tutorialOpen = false;
  bool _playing = false;

  Future<void> _openTutorial(ModeProgress mode, LevelProgress? level) async {
    if (_tutorialOpen) return;
    _tutorialOpen = true;
    try {
      final selection = await widget.onHowToPlay(mode, level);
      if (selection != null && mounted) _refresh(selection);
    } finally {
      _tutorialOpen = false;
    }
  }

  Future<void> _play(PlayRecommendation launch) async {
    if (_playing) return;
    _playing = true;
    try {
      final selection = await widget.onPlay(launch);
      if (mounted) _refresh(selection ?? launch.level.selectionId);
    } finally {
      _playing = false;
    }
  }

  void _refresh(String id) {
    final latest = Future<ModeProgress>.sync(widget.onRetry);
    setState(() {
      _selectedId = id;
      _campaign = latest;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: OutpostBackdrop(
      child: SafeArea(
        child: FutureBuilder<ModeProgress>(
          future: _campaign,
          builder: (context, snapshot) {
            final mode = snapshot.data;
            final levels = mode == null
                ? const <LevelProgress>[]
                : (mode.publishedLevels.toList()
                    ..sort((a, b) => a.number.compareTo(b.number)));
            final requestedId = _selectedId ?? widget.initialLevelId;
            final selected =
                levels
                    .where((level) => level.selectionId == requestedId)
                    .firstOrNull ??
                mode?.nextLevel ??
                mode?.replayLevel ??
                levels.firstOrNull;
            return Column(
              children: [
                _CampaignHeader(
                  mode: mode,
                  onHowToPlay: mode == null
                      ? null
                      : () => _openTutorial(mode, selected),
                ),
                if (snapshot.connectionState != ConnectionState.done)
                  const Expanded(
                    child: _CampaignNotice(
                      title: 'Opening the Sorting Depot',
                      message: 'Loading the campaign route.',
                      loading: true,
                    ),
                  )
                else if (snapshot.hasError || mode == null)
                  Expanded(
                    child: _CampaignNotice(
                      title: 'The depot could not load',
                      message: 'Try again to retrieve your campaign progress.',
                      retry: () {
                        final attempt = Future<ModeProgress>.sync(
                          widget.onRetry,
                        );
                        setState(() {
                          _campaign = attempt;
                        });
                      },
                    ),
                  )
                else
                  Expanded(child: _campaignBody(mode, levels, selected)),
              ],
            );
          },
        ),
      ),
    ),
  );

  Widget _campaignBody(
    ModeProgress mode,
    List<LevelProgress> levels,
    LevelProgress? selected,
  ) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final groups = <String, List<LevelProgress>>{};
    for (final level in levels) {
      (groups[level.definition?.stage?.id ?? ''] ??= []).add(level);
    }
    final groupsInOrder = groups.values.toList()
      ..sort(
        (a, b) => (a.first.definition?.stage?.order ?? 0).compareTo(
          b.first.definition?.stage?.order ?? 0,
        ),
      );
    final CampaignStage? activeStage = selected?.definition?.stage;
    final activeLevels = groups[activeStage?.id ?? ''] ?? levels;

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            key: const PageStorageKey('depot-campaign-scroll'),
            padding: const EdgeInsets.fromLTRB(13, 10, 13, 17),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _CampaignProgress(mode: mode),
                    const SizedBox(height: 12),
                    if (selected == null)
                      const _CampaignNotice(
                        title: 'No levels are published',
                        message: 'The depot route will open when a level is published.',
                      )
                    else ...[
                      if (groupsInOrder.length > 1) ...[
                        StageSelector(
                          mode: mode,
                          groups: groupsInOrder,
                          active: activeStage?.id,
                          onSelect: (group) {
                            final next = group
                                .where(
                                  (level) =>
                                      mode.accessFor(level) ==
                                      LevelAccess.available,
                                )
                                .firstOrNull;
                            final replay = group
                                .where(
                                  (level) =>
                                      mode.accessFor(level) ==
                                      LevelAccess.cleared,
                                )
                                .lastOrNull;
                            setState(
                              () => _selectedId =
                                  (next ?? replay ?? group.first).selectionId,
                            );
                          },
                        ),
                        const SizedBox(height: 11),
                      ],
                      DepotRoute(
                        mode: mode,
                        levels: activeLevels,
                        stage: activeStage,
                        selected: selected,
                        onSelect: (level) {
                          if (selected != level) {
                            setState(() => _selectedId = level.selectionId);
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      AnimatedSwitcher(
                        duration: reduced
                            ? Duration.zero
                            : const Duration(milliseconds: 180),
                        layoutBuilder: (current, previous) => Stack(
                          alignment: Alignment.topCenter,
                          children: [
                            for (final old in previous)
                              IgnorePointer(
                                child: ExcludeSemantics(child: old),
                              ),
                            ?current,
                          ],
                        ),
                        child: LevelBriefing(
                          key: ValueKey('briefing-${selected.selectionId}'),
                          level: selected,
                          access: mode.accessFor(selected),
                          isNext: mode.nextLevel == selected,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
        if (selected != null)
          _CampaignCommand(
            level: selected,
            access: mode.accessFor(selected),
            launch: mode.launchLevel(selected),
            onPlay: _play,
          ),
      ],
    );
  }
}

class _CampaignHeader extends StatelessWidget {
  const _CampaignHeader({required this.mode, required this.onHowToPlay});

  final ModeProgress? mode;
  final VoidCallback? onHowToPlay;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: OutpostColors.ink,
      border: Border(bottom: BorderSide(color: OutpostColors.divider)),
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(9, 8, 12, 8),
      child: Row(
        children: [
          GamePressable(
            key: const ValueKey('depot-back'),
            label: 'Back',
            onPressed: () => Navigator.of(context).maybePop(),
            child: SizedBox.square(
              dimension: 48,
              child: Center(
                child: Transform.flip(
                  flipX: true,
                  child: const GameGlyph(
                    Glyph.arrow,
                    color: OutpostColors.lime,
                    size: 23,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const GameGlyph(
                      Glyph.catcher,
                      color: GameColors.gold,
                      size: 13,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        (mode?.game.station ?? 'Sorting Depot').toUpperCase(),
                        style: outpostLabel(11.5, color: GameColors.gold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                OutpostTitle(mode?.game.name ?? 'Waste Catcher', size: 26),
              ],
            ),
          ),
          const SizedBox(width: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 103),
            child: GamePressable(
              key: const ValueKey('depot-how-to-play'),
              label: 'How to Play',
              onPressed: onHowToPlay,
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 7),
                decoration: outpostGlass(context, radius: 13),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const GameGlyph(
                      Glyph.guide,
                      color: OutpostColors.lime,
                      size: 16,
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        'How to Play',
                        style: GameType.text(
                          12,
                          weight: 690,
                          color: GameColors.ink,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _CampaignProgress extends StatelessWidget {
  const _CampaignProgress({required this.mode});

  final ModeProgress mode;

  @override
  Widget build(BuildContext context) {
    final score = mode.personalBestScore;
    final next = mode.nextLevel;
    final progressNote = !mode.available
        ? 'Depot unavailable'
        : next != null
        ? 'Next available · Level ${next.number}'
        : mode.isComplete
        ? 'Campaign mastered'
        : 'No new level available';
    return DecoratedBox(
      decoration: gamePanel(
        radius: 15,
        edge: const Color(0xFF725438),
        top: const Color(0xFF263B36),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _CampaignMetric(
                    Glyph.compass,
                    '${mode.cleared} / ${mode.totalPublishedLevels}',
                    'Levels cleared',
                    OutpostColors.lime,
                  ),
                ),
                Expanded(
                  child: _CampaignMetric(
                    Glyph.star,
                    '${mode.stars} / ${mode.maxStars}',
                    'Stars earned',
                    GameColors.gold,
                  ),
                ),
                Expanded(
                  child: _CampaignMetric(
                    Glyph.podium,
                    score == null ? '—' : compactNumber(score),
                    'Personal best',
                    GameColors.ink,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            AnimatedMeter(
              value: mode.completion,
              label: 'Waste Catcher completion',
              tint: OutpostColors.lime,
              height: 5,
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    progressNote,
                    style: GameType.text(
                      12,
                      color: GameColors.gold,
                      weight: 700,
                      height: 1.15,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  '${(mode.completion * 100).round()}% complete',
                  style: GameType.text(11, color: GameColors.muted),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CampaignMetric extends StatelessWidget {
  const _CampaignMetric(this.icon, this.value, this.caption, this.color);

  final Glyph icon;
  final String value;
  final String caption;
  final Color color;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$caption $value',
    excludeSemantics: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              GameGlyph(icon, color: color, size: 15),
              const SizedBox(width: 4),
              Text(
                value,
                style: GameType.text(19, weight: 820, color: color, height: 1),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          caption,
          style: GameType.text(11.5, color: GameColors.muted, height: 1.12),
        ),
      ],
    ),
  );
}

class _CampaignCommand extends StatelessWidget {
  const _CampaignCommand({
    required this.level,
    required this.access,
    required this.launch,
    required this.onPlay,
  });

  final LevelProgress level;
  final LevelAccess access;
  final PlayRecommendation? launch;
  final ValueChanged<PlayRecommendation> onPlay;

  @override
  Widget build(BuildContext context) {
    final recommendation = launch;
    final action = switch (access) {
      LevelAccess.cleared => 'Replay Level',
      LevelAccess.available => 'Play Level',
      LevelAccess.locked => 'Locked',
      LevelAccess.disabled => 'Unavailable',
    };
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: OutpostColors.panel,
        border: Border(top: BorderSide(color: OutpostColors.divider)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(15, 9, 13, 9),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'LEVEL ${level.number} · ${access.label.toUpperCase()}',
                    style: outpostLabel(11, color: access.color),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    level.title,
                    style: GameType.text(16, weight: 780, height: 1.12),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 153),
              child: GameAction(
                action,
                key: const ValueKey('depot-launch'),
                tint: recommendation == null
                    ? const Color(0xFFA5B3AE)
                    : OutpostColors.lime,
                glyph: recommendation == null ? Glyph.lock : Glyph.arrow,
                onPressed: recommendation == null
                    ? null
                    : () => onPlay(recommendation),
                branded: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CampaignNotice extends StatelessWidget {
  const _CampaignNotice({
    required this.title,
    required this.message,
    this.loading = false,
    this.retry,
  });

  final String title;
  final String message;
  final bool loading;
  final VoidCallback? retry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: DecoratedBox(
        decoration: outpostGlass(context, radius: 16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const IconTile(Glyph.catcher, OutpostColors.lime),
              const SizedBox(height: 9),
              Text(
                title,
                textAlign: TextAlign.center,
                style: GameType.text(20, weight: 800),
              ),
              const SizedBox(height: 4),
              Text(
                message,
                textAlign: TextAlign.center,
                style: GameType.text(14, color: GameColors.muted),
              ),
              if (loading) ...[
                const SizedBox(height: 12),
                const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(
                    color: OutpostColors.lime,
                    strokeWidth: 2,
                  ),
                ),
              ],
              if (retry != null) ...[
                const SizedBox(height: 12),
                GameAction(
                  'Retry',
                  tint: OutpostColors.lime,
                  onPressed: retry,
                  branded: true,
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

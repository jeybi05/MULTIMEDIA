import 'dart:async';

import 'package:flutter/material.dart';

import '../models/lobby_data.dart';
import '../theme/game_theme.dart';
import '../ui/game_controls.dart';
import '../ui/outpost_style.dart';
import 'cosmetic_catalog.dart';
import 'daily_challenges.dart';
import 'eco_shop_widgets.dart';

class DailyScreen extends StatefulWidget {
  const DailyScreen({required this.service, required this.play, super.key});
  final DailyService service;
  final ValueChanged<GameMode> play;

  @override
  State<DailyScreen> createState() => _DailyScreenState();
}

class _DailyScreenState extends State<DailyScreen> with WidgetsBindingObserver {
  late Future<DailySnapshot> _board = widget.service.load();
  late final Timer _timer;
  bool _claiming = false;
  DateTime? _next;
  String? _message;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !TickerMode.valuesOf(context).enabled) return;
      if (_next case final reset? when !widget.service.now().isBefore(reset)) {
        _reload();
      } else {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _reload();
  }

  void _reload() {
    _next = null;
    setState(() {
      _board = widget.service.load();
    });
  }

  Future<void> _claim(DailyBoard board, {DailyTask? task}) async {
    if (_claiming) return;
    setState(() => _claiming = true);
    try {
      final granted = await widget.service.claim(
        board.day,
        mode: task?.mode,
        revision: task?.template.revision ?? 1,
      );
      _message = granted ? 'Reward collected.' : 'This reward is unavailable.';
    } catch (_) {
      _message = 'Unable to save this reward. Try again.';
    } finally {
      if (mounted) {
        _claiming = false;
        _reload();
      }
    }
  }

  String _countdown(DateTime reset) {
    final left = reset.difference(widget.service.now());
    if (left.isNegative) return 'Refreshing';
    return '${left.inHours}h ${left.inMinutes % 60}m ${left.inSeconds % 60}s until reset';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: outpostAppBar(
      context,
      title: 'Daily Challenge',
      actions: [
        if (widget.service.shared)
          IconButton(
            tooltip: 'Refresh challenges',
            onPressed: _reload,
            icon: const Icon(Icons.refresh),
          ),
      ],
    ),
    body: OutpostBackdrop(
      child: SafeArea(
        top: false,
        child: FutureBuilder<DailySnapshot>(
          future: _board,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: GameAction(
                  'Try Again',
                  branded: true,
                  onPressed: _reload,
                ),
              );
            }
            final data = snapshot.data;
            if (data == null) {
              return const Center(child: CircularProgressIndicator());
            }
            final board = data.active;
            _next = board.reset;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (data.pending > 0)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      '${data.pending} campaign results awaiting sync. The progress below is confirmed.',
                      style: GameType.text(13),
                    ),
                  ),
                OutpostFrame(
                  padding: const EdgeInsets.fromLTRB(18, 24, 18, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Image.asset(
                            '${homeArt}daily.png',
                            width: 52,
                            height: 52,
                            excludeFromSemantics: true,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                OutpostTitle(
                                  MaterialLocalizations.of(context)
                                      .formatFullDate(board.day),
                                  size: 21,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${_countdown(board.reset)} · Philippine time',
                                  style: GameType.text(
                                    12.5,
                                    color: OutpostColors.mist,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      AnimatedMeter(
                        value: board.tasks.isEmpty
                            ? 0
                            : board.completed / board.tasks.length,
                        label: 'Daily missions completed',
                        tint: OutpostColors.lime,
                        height: 6,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${board.completed} / ${board.tasks.length} complete · ${board.claimed} claimed',
                        style: GameType.text(
                          14.5,
                          color: OutpostColors.lime,
                          weight: 760,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (_message case final message?)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        message,
                        style: GameType.text(15.5, color: OutpostColors.lime),
                      ),
                    ),
                  ),
                for (final task in board.tasks) _taskCard(board, task),
                if (board.tasks.isEmpty)
                  const Text('No challenges are scheduled for today.')
                else if (board.tasks.length == 3)
                  _bonus(board),
                if (data.history.isNotEmpty) ...[
                  const SizedBox(height: 13),
                  const OutpostTitle('Challenge History', size: 22),
                  const SizedBox(height: 8),
                  for (final day in data.history)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: outpostGlass(context, radius: 15),
                      child: Theme(
                        data: Theme.of(context)
                            .copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          iconColor: GameColors.gold,
                          collapsedIconColor: OutpostColors.mist,
                          title: Text(
                            day.id,
                            style: GameType.text(15, weight: 800),
                          ),
                          subtitle: Text(
                            '${day.completed} completed · ${day.claimed} claimed · ${day.shared ? '' : '${day.xp} XP · '}${day.coins} EcoCoins',
                            style: GameType.text(
                              12.5,
                              color: OutpostColors.mist,
                            ),
                          ),
                          childrenPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                          ),
                          children: [
                            for (final task in day.tasks) _taskCard(day, task),
                            if (day.tasks.length == 3) _bonus(day),
                          ],
                        ),
                      ),
                    ),
                ],
              ],
            );
          },
        ),
      ),
    ),
  );

  Widget _taskCard(DailyBoard board, DailyTask task) {
    final title = switch (task.mode) {
      GameMode.catcher => 'Waste Catcher',
      GameMode.maze => 'Living Maze',
      GameMode.quiz => 'Eco Quiz',
    };
    return Container(
      decoration: outpostGlass(context, edge: GameColors.forMode(task.mode)),
      padding: const EdgeInsets.all(14),
      margin: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: outpostLabel(12, color: GameColors.forMode(task.mode)),
          ),
          const SizedBox(height: 5),
          Text(task.template.text, style: GameType.text(18, weight: 820)),
          if (task.template.description.isNotEmpty)
            Text(task.template.description, style: GameType.text(13)),
          const SizedBox(height: 6),
          AnimatedMeter(
            value: task.current / task.template.target,
            label: '${task.current} of ${task.template.target}',
            tint: OutpostColors.lime,
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 10,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                '${task.current} / ${task.template.target}',
                style: GameType.text(13, color: OutpostColors.mist),
              ),
              if (task.template.xp > 0)
                Text(
                  '+${task.template.xp} XP',
                  style: GameType.text(13, color: GameColors.mint, weight: 780),
                ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const EcoCoinEmblem(size: 14),
                  const SizedBox(width: 4),
                  Text(
                    '+${task.template.coins} EcoCoins',
                    style: GameType.text(
                      13,
                      color: GameColors.gold,
                      weight: 780,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          switch (task.state) {
            DailyState.claimable => GameAction(
              'Claim Reward',
              key: ValueKey('daily-claim-${task.mode.name}'),
              branded: true,
              onPressed: _claiming ? null : () => _claim(board, task: task),
            ),
            DailyState.claimed => Text(
              'Claimed',
              style: GameType.text(14, color: OutpostColors.lime),
            ),
            DailyState.expired => const Text('Expired'),
            _ => TextButton(
              onPressed: () => widget.play(task.mode),
              child: Text(
                task.state == DailyState.inProgress
                    ? 'Continue mission'
                    : 'Play $title',
              ),
            ),
          },
        ],
      ),
    );
  }

  Widget _bonus(DailyBoard board) => Container(
    decoration: outpostGlass(context, edge: GameColors.gold),
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const OutpostTitle('Daily Completion Bonus', size: 21),
        const SizedBox(height: 6),
        Wrap(
          spacing: 10,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              board.shared
                  ? 'Claim all three mission rewards'
                  : 'Claim all three mission rewards for +$dailyBonusXp XP',
              style: GameType.text(13.5, color: OutpostColors.mist),
            ),
            const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                EcoCoinEmblem(size: 14),
                SizedBox(width: 4),
                Text('+$dailyBonusCoins EcoCoins'),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        GameAction(
          board.bonusClaimed
              ? 'Bonus Claimed'
              : (board.expired ? 'Expired' : 'Claim Bonus'),
          branded: true,
          onPressed: _claiming || !board.bonusReady
              ? null
              : () => _claim(board),
        ),
      ],
    ),
  );
}

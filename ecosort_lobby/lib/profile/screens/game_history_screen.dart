import 'package:flutter/material.dart';

import '../../models/lobby_data.dart';
import '../../theme/game_theme.dart';
import '../../ui/outpost_style.dart';
import '../../ui/game_controls.dart';
import '../../ui/game_glyph.dart';
import '../models/profile_models.dart';
import '../widgets/profile_widgets.dart';

class GameHistoryScreen extends StatefulWidget {
  const GameHistoryScreen({
    required this.history,
    required this.onInspectEntry,
    required this.onExploreGames,
    this.initialMode,
    super.key,
  });

  final List<GameHistoryEntry> history;
  final ValueChanged<GameHistoryEntry> onInspectEntry;
  final VoidCallback onExploreGames;
  final GameMode? initialMode;

  @override
  State<GameHistoryScreen> createState() => _GameHistoryScreenState();
}

class _GameHistoryScreenState extends State<GameHistoryScreen> {
  late final TextEditingController _search = TextEditingController();
  late GameMode? _mode = widget.initialMode;
  HistoryStatusFilter _status = HistoryStatusFilter.all;
  HistorySort _sort = HistorySort.newest;
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<GameHistoryEntry> _filtered() {
    final q = _query.trim().toLowerCase();
    final list = widget.history.where((entry) {
      if (_mode != null && entry.mode != _mode) return false;
      switch (_status) {
        case HistoryStatusFilter.all:
          break;
        case HistoryStatusFilter.completed:
          if (!entry.completed) return false;
        case HistoryStatusFilter.failed:
          if (entry.completed) return false;
      }
      if (q.isEmpty) return true;
      return entry.levelTitle.toLowerCase().contains(q) ||
          entry.stageName.toLowerCase().contains(q) ||
          modeLabel(entry.mode).toLowerCase().contains(q) ||
          'level ${entry.levelNumber}'.contains(q);
    }).toList();

    switch (_sort) {
      case HistorySort.newest:
        list.sort((a, b) => b.playedAt.compareTo(a.playedAt));
      case HistorySort.oldest:
        list.sort((a, b) => a.playedAt.compareTo(b.playedAt));
      case HistorySort.highestScore:
        list.sort((a, b) => b.score.compareTo(a.score));
      case HistorySort.highestAccuracy:
        list.sort((a, b) => (b.accuracy ?? -1).compareTo(a.accuracy ?? -1));
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final results = _filtered();
    return Scaffold(
      backgroundColor: OutpostColors.ink,
      appBar: outpostAppBar(context, title: 'Game History'),
      body: OutpostBackdrop(
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: TextField(
                  key: const ValueKey('history-search-input'),
                  controller: _search,
                  onChanged: (v) => setState(() => _query = v),
                  style: GameType.text(14.5),
                  decoration: InputDecoration(
                    hintText: 'Search level, stage, or mode…',
                    hintStyle: GameType.text(14, color: GameColors.muted),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: GameColors.mint,
                    ),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            onPressed: () {
                              _search.clear();
                              setState(() => _query = '');
                            },
                            icon: const Icon(
                              Icons.close_rounded,
                              color: GameColors.muted,
                            ),
                          ),
                    filled: true,
                    fillColor: GameColors.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: const BorderSide(color: GameColors.edge),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: const BorderSide(color: GameColors.edge),
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    ChoiceChip(
                      key: const ValueKey('history-mode-all'),
                      label: const Text('All Modes'),
                      selected: _mode == null,
                      selectedColor: GameColors.edge,
                      backgroundColor: GameColors.surface,
                      onSelected: (_) => setState(() => _mode = null),
                    ),
                    const SizedBox(width: 6),
                    for (final mode in GameMode.values) ...[
                      ChoiceChip(
                        key: ValueKey('history-mode-${mode.name}'),
                        label: Text(modeLabel(mode)),
                        selected: _mode == mode,
                        selectedColor: GameColors.forMode(mode)
                            .withValues(alpha: 0.25),
                        backgroundColor: GameColors.surface,
                        onSelected: (_) => setState(() => _mode = mode),
                      ),
                      const SizedBox(width: 6),
                    ],
                    for (final status in HistoryStatusFilter.values) ...[
                      FilterChip(
                        key: ValueKey('history-status-${status.name}'),
                        label: Text(status.label),
                        selected: _status == status,
                        selectedColor: GameColors.edge,
                        backgroundColor: GameColors.surface,
                        onSelected: (_) => setState(() => _status = status),
                      ),
                      const SizedBox(width: 6),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${results.length} session${results.length == 1 ? '' : 's'}',
                        style: GameType.text(
                          13,
                          color: GameColors.muted,
                          weight: 650,
                        ),
                      ),
                    ),
                    DropdownButton<HistorySort>(
                      value: _sort,
                      dropdownColor: GameColors.surface,
                      underline: const SizedBox.shrink(),
                      style: GameType.text(
                        13,
                        color: GameColors.mint,
                        weight: 700,
                      ),
                      items: [
                        for (final sort in HistorySort.values)
                          DropdownMenuItem(
                            value: sort,
                            child: Text('Sort: ${sort.label}'),
                          ),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _sort = v);
                      },
                    ),
                  ],
                ),
              ),
              Expanded(
                child: results.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Container(
                            decoration: profileCardDecoration(),
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.history_toggle_off_rounded,
                                  size: 36,
                                  color: GameColors.mint,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  widget.history.isEmpty
                                      ? 'No recorded missions yet'
                                      : 'No matching missions',
                                  style: GameType.text(16, weight: 760),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  widget.history.isEmpty
                                      ? 'Mission records appear here after playing Waste Catcher, Living Maze, or Eco Quiz.'
                                      : 'Try clearing your search or switching mode/result filters.',
                                  textAlign: TextAlign.center,
                                  style: GameType.text(
                                    13.5,
                                    color: GameColors.muted,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                GameAction(
                                  widget.history.isEmpty
                                      ? 'Open Games'
                                      : 'Reset Filters',
                                  onPressed: widget.history.isEmpty
                                      ? widget.onExploreGames
                                      : () {
                                          _search.clear();
                                          setState(() {
                                            _query = '';
                                            _mode = null;
                                            _status = HistoryStatusFilter.all;
                                          });
                                        },
                                  branded: true,
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                        itemCount: results.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, index) {
                          final entry = results[index];
                          final tint = GameColors.forMode(entry.mode);
                          return Material(
                            color: Colors.transparent,
                            child: InkWell(
                              key: ValueKey('history-entry-${entry.sessionId}'),
                              borderRadius: BorderRadius.circular(14),
                              onTap: () => widget.onInspectEntry(entry),
                              child: Ink(
                                decoration: profileCardDecoration(
                                  edge: tint.withValues(alpha: 0.36),
                                ),
                                padding: const EdgeInsets.all(13),
                                child: Row(
                                  children: [
                                    IconTile(modeGlyph(entry.mode), tint),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${modeLabel(entry.mode)} · L${entry.levelNumber}',
                                            style: outpostLabel(
                                              10.5,
                                              color: tint,
                                            ),
                                          ),
                                          Text(
                                            entry.levelTitle,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GameType.text(
                                              15,
                                              weight: 760,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${entry.completed ? 'Cleared' : 'Incomplete'} · ${compactNumber(entry.score)} pts · ${entry.accuracy == null ? '—' : '${entry.accuracy!.round()}%'} · ★ ${entry.stars}',
                                            style: GameType.text(
                                              12.5,
                                              color: GameColors.muted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Icon(
                                      Icons.chevron_right_rounded,
                                      color: GameColors.muted,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

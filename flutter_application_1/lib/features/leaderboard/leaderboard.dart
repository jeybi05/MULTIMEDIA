part of '../../main.dart';

class _LeaderboardEntry {
  const _LeaderboardEntry({
    required this.player,
    required this.username,
    required this.gameMode,
    required this.games,
    required this.score,
    required this.accuracy,
    required this.streakDays,
    required this.latestSession,
    this.rank,
  });

  final String player;
  final String username;
  final String gameMode;
  final int games;
  final int score;
  final int accuracy;
  final int streakDays;
  final String latestSession;
  final int? rank;
}

class _LeaderboardData {
  final List<_LeaderboardEntry> entries = const [
    _LeaderboardEntry(
      player: 'Amara Santos',
      username: '@amaras',
      gameMode: 'Waste Match',
      games: 3,
      score: 2130,
      accuracy: 96,
      streakDays: 8,
      latestSession: 'Feb 18, 2026',
    ),
    _LeaderboardEntry(
      player: 'Liam Chen',
      username: '@liamc',
      gameMode: 'Waste Match',
      games: 3,
      score: 1985,
      accuracy: 88,
      streakDays: 5,
      latestSession: 'Feb 19, 2026',
    ),
    _LeaderboardEntry(
      player: 'Sofia Reyes',
      username: '@sofiar',
      gameMode: 'Waste Match',
      games: 3,
      score: 1670,
      accuracy: 90,
      streakDays: 11,
      latestSession: 'Feb 19, 2026',
    ),
    _LeaderboardEntry(
      player: 'Noah Williams',
      username: '@noahw',
      gameMode: 'Waste Match',
      games: 3,
      score: 1450,
      accuracy: 82,
      streakDays: 3,
      latestSession: 'Feb 19, 2026',
    ),
    _LeaderboardEntry(
      player: 'Olivia Kim',
      username: '@oliviak',
      gameMode: 'Eco Quiz',
      games: 2,
      score: 1350,
      accuracy: 91,
      streakDays: 7,
      latestSession: 'Feb 19, 2026',
    ),
    _LeaderboardEntry(
      player: 'Ethan Brooks',
      username: '@ethanb',
      gameMode: 'Eco Quiz',
      games: 2,
      score: 1100,
      accuracy: 86,
      streakDays: 4,
      latestSession: 'Feb 19, 2026',
    ),
  ];

  String modeSelection = 'All Modes Combined';
  String appliedMode = 'All Modes Combined';
  String periodSelection = 'All Time';
  String appliedPeriod = 'All Time';
  String criteriaSelection = 'Highest Single Score';
  String appliedCriteria = 'Highest Single Score';
}

extension _LeaderboardPage on _AdminDashboardState {
  Widget _leaderboardModule() {
    if (widget.supabase != null) {
      return _workspaceCard(
        icon: Icons.emoji_events_outlined,
        title: 'Live rankings are pending',
        description:
            'Official rankings need eligible campaign sessions from Android.',
      );
    }
    final filtered = _rankedLeaderboardEntries();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _leaderboardHeader(),
        const SizedBox(height: 18),
        _leaderboardPodium(filtered),
        const SizedBox(height: 16),
        _leaderboardFilters(),
        const SizedBox(height: 16),
        _leaderboardTable(filtered),
      ],
    );
  }

  List<_LeaderboardEntry> _rankedLeaderboardEntries() {
    final data = _leaderboardData;
    final now = DateTime.now();
    final dayLimit = data.appliedPeriod == 'Last 7 Days' ? 7 : 30;
    final tabMode = _location.section;
    final appliedMode = tabMode == 'Rankings' || tabMode == null
        ? data.appliedMode
        : tabMode;
    final entries = data.entries.where((entry) {
      final matchesMode =
          appliedMode == 'All Modes Combined' || entry.gameMode == appliedMode;
      if (!matchesMode) return false;
      if (data.appliedPeriod == 'All Time') return true;
      final date = _parseReportDate(entry.latestSession);
      return date != null &&
          !date.isBefore(now.subtract(Duration(days: dayLimit))) &&
          !date.isAfter(now);
    }).toList();
    int rankValue(_LeaderboardEntry entry) => switch (data.appliedCriteria) {
      'Total Points' => entry.score * entry.games,
      'Accuracy' => entry.accuracy,
      _ => entry.score,
    };
    entries.sort((a, b) => rankValue(b).compareTo(rankValue(a)));
    return entries;
  }

  Widget _leaderboardHeader() => LayoutBuilder(
    builder: (context, constraints) {
      const heading = _PlayerPanelTitle(
        'Celebrate steady learning progress.',
        Icons.emoji_events_rounded,
        subtitle: 'Sample rankings for the console preview.',
      );
      final export = OutlinedButton.icon(
        onPressed: _exportLeaderboard,
        icon: const Icon(Icons.file_download_outlined, size: 17),
        label: const Text('Export'),
      );
      return constraints.maxWidth < 600
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [heading, const SizedBox(height: 10), export],
            )
          : Row(
              children: [
                Expanded(child: heading),
                export,
              ],
            );
    },
  );

  Widget _leaderboardPodium(List<_LeaderboardEntry> entries, {bool official = false}) {
    return _PlayerPanelSurface(
      tint: _playerGold,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            const _PlayerPanelTitle(
              'Top Performing Learners',
              Icons.military_tech_rounded,
            ),
            if (entries.isEmpty)
              _AdminNotice(
                official ? 'No eligible scores for this game and period yet.' : 'There are no sample rankings for these filters.',
                icon: Icons.leaderboard_outlined,
                inline: true,
              )
            else
              _AdminBalancedGrid(
                desktopColumns: 3,
                desktopWidth: 560,
                children: [
                  for (final (index, entry) in entries.take(3).indexed)
                    _PodiumLearner(entry: entry, rank: entry.rank ?? index + 1),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _leaderboardFilters() {
    final data = _leaderboardData;
    final mode = _location.section;
    final modeTab = mode != null && mode != 'Rankings';
    final modes = _FeatureFilterDropdown(
      key: const ValueKey('leaderboard-mode-filter'),
      value: modeTab ? mode : data.modeSelection,
      items: const [
        'All Modes Combined',
        'Waste Catcher',
        'Maze Waste Sorting',
        'Eco Quiz',
        'Waste Match',
      ],
      onChanged: modeTab
          ? null
          : (value) => _update(() => data.modeSelection = value),
    );
    final periods = _FeatureFilterDropdown(
      key: const ValueKey('leaderboard-period-filter'),
      value: data.periodSelection,
      items: const ['All Time', 'Last 30 Days', 'Last 7 Days'],
      onChanged: (value) => _update(() => data.periodSelection = value),
    );
    final criteria = _FeatureFilterDropdown(
      key: const ValueKey('leaderboard-criteria-filter'),
      value: data.criteriaSelection,
      items: const ['Highest Single Score', 'Total Points', 'Accuracy'],
      onChanged: (value) => _update(() => data.criteriaSelection = value),
    );
    final button = FilledButton(
      onPressed: () => _update(() {
        data.appliedMode = data.modeSelection;
        data.appliedPeriod = data.periodSelection;
        data.appliedCriteria = data.criteriaSelection;
      }),
      style: FilledButton.styleFrom(
        backgroundColor: _accent,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 10),
      ),
      child: const Text(
        'Apply Filters',
        style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700),
      ),
    );
    return _featureFilterPanel(
      LayoutBuilder(
        builder: (context, constraints) => constraints.maxWidth < 850
            ? Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: modes),
                      const SizedBox(width: 8),
                      Expanded(child: periods),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: criteria),
                      const SizedBox(width: 8),
                      Expanded(child: button),
                    ],
                  ),
                ],
              )
            : Row(
                children: [
                  Expanded(child: modes),
                  const SizedBox(width: 8),
                  Expanded(child: periods),
                  const SizedBox(width: 8),
                  Expanded(child: criteria),
                  const SizedBox(width: 8),
                  Expanded(child: button),
                ],
              ),
      ),
    );
  }

  Widget _leaderboardTable(List<_LeaderboardEntry> entries) {
    return _featureTable(
      width: 1110,
      header: const _LeaderboardTableHeader(),
      rows: [
        for (var index = 0; index < entries.length; index++)
          _LeaderboardTableRow(
            entry: entries[index],
            rank: index + 1,
            onProfile: () => _showLeaderboardProfile(entries[index]),
          ),
      ],
      isEmpty: entries.isEmpty,
    );
  }

  Future<void> _exportLeaderboard() {
    final entries = _rankedLeaderboardEntries();
    final data = _leaderboardData;
    final section = _location.section;
    final mode = section == null || section == 'Rankings' ? data.appliedMode : section;
    final output = _AdminReportExport(
      name: 'leaderboard-preview',
      title: 'Leaderboard Preview',
      worksheet: 'Leaderboard Preview',
      period: '${data.appliedPeriod} (Local time)',
      filters: 'Preview records · Mode: $mode · Ranking: ${data.appliedCriteria}',
      headers: const [
        'Rank', 'Player', 'Username', 'Games', 'Score', 'Accuracy',
        'Streak (days)', 'Latest Session',
      ],
      rows: [
        for (final (index, entry) in entries.indexed)
          [
            index + 1, entry.player, entry.username, entry.games, entry.score,
            ReportPercentage(entry.accuracy), entry.streakDays,
            _parseReportDate(entry.latestSession),
          ],
      ],
      dateOnlyColumns: const {7},
    );
    return _showAdminExportDialog(
      context,
      title: 'Export Leaderboard Preview',
      summary: '${entries.length} matching rankings',
      description: 'Exports the current preview rankings.',
      export: ({required workbook}) =>
          unawaited(output.download(context, workbook: workbook)),
    );
  }

  Future<void> _showLeaderboardProfile(_LeaderboardEntry entry) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(entry.player),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _PlayerDetailLine(label: 'Username', value: entry.username),
            _PlayerDetailLine(label: 'Game mode', value: entry.gameMode),
            _PlayerDetailLine(
              label: 'Games completed',
              value: '${entry.games}',
            ),
            _PlayerDetailLine(label: 'Best score', value: '${entry.score} pts'),
            _PlayerDetailLine(label: 'Accuracy', value: '${entry.accuracy}%'),
            _PlayerDetailLine(
              label: 'Current streak',
              value: '${entry.streakDays} days',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class _PodiumLearner extends StatelessWidget {
  const _PodiumLearner({required this.entry, required this.rank});

  final _LeaderboardEntry entry;
  final int rank;

  @override
  Widget build(BuildContext context) {
    final tint = switch (rank) {
      1 => _playerGold,
      2 => _playerTeal,
      _ => _playerJade,
    };
    return _PlayerPanelSurface(
      tint: tint,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          spacing: 12,
          children: [
            _PlayerEmblem(
              Icons.military_tech_rounded,
              tint,
              art: rank == 1 ? 'assets/expedition/metrics/trophy.png' : null,
              size: 48,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(switch (rank) {
                    1 => '#1 Champion',
                    2 => '#2 Second',
                    _ => '#3 Third',
                  }, style: const TextStyle(color: _muted, fontSize: 12)),
                  Text(
                    entry.player,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  Text(
                    '${_formatReportNumber(entry.score)} ${entry.gameMode == 'Overall' ? 'stars' : 'pts'} · ${entry.accuracy}% accuracy',
                    style: const TextStyle(color: _muted, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LeaderboardTableHeader extends StatelessWidget {
  const _LeaderboardTableHeader();

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      color: _muted,
      fontSize: 12,
      fontWeight: FontWeight.w700,
      letterSpacing: .35,
    );
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      color: _adminTableHeader,
      child: const Row(
        children: [
          Expanded(flex: 6, child: Text('RANK', style: style)),
          Expanded(flex: 19, child: Text('PLAYER', style: style)),
          Expanded(flex: 15, child: Text('GAMES COMPLETED', style: style)),
          Expanded(flex: 11, child: Text('SCORE', style: style)),
          Expanded(flex: 10, child: Text('ACCURACY', style: style)),
          Expanded(flex: 9, child: Text('STREAK', style: style)),
          Expanded(flex: 17, child: Text('LATEST SESSION', style: style)),
          SizedBox(
            width: 100,
            child: Text('ACTION', style: style, textAlign: TextAlign.center),
          ),
        ],
      ),
    );
  }
}

class _LeaderboardTableRow extends StatelessWidget {
  const _LeaderboardTableRow({
    required this.entry,
    required this.rank,
    required this.onProfile,
  });

  final _LeaderboardEntry entry;
  final int rank;
  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) {
    final initials = entry.player
        .split(' ')
        .map((part) => part[0])
        .take(2)
        .join();
    final accuracyColor = entry.accuracy >= 90
        ? _accent
        : const Color(0xFF4382E8);
    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: _border)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 6,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                width: 28,
                padding: const EdgeInsets.symmetric(vertical: 3),
                decoration: BoxDecoration(
                  color: rank == 1
                      ? const Color(0xFFFFC928)
                      : const Color(0xFFE9EFF2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '#$rank',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            flex: 19,
            child: Row(
              children: [
                CircleAvatar(
                  radius: 15,
                  backgroundColor: _accent,
                  child: Text(
                    initials,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.player,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        entry.username,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: _muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 15,
            child: Text(
              '${entry.games} rounds',
              style: const TextStyle(fontSize: 13),
            ),
          ),
          Expanded(
            flex: 11,
            child: Text.rich(
              TextSpan(
                style: const TextStyle(fontSize: 14),
                children: [
                  TextSpan(
                    text: entry.score.toString(),
                    style: const TextStyle(
                      color: _accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const TextSpan(
                    text: ' pts',
                    style: TextStyle(color: _muted, fontSize: 11),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            flex: 10,
            child: Text(
              '${entry.accuracy}%',
              style: TextStyle(
                color: accuracyColor,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            flex: 9,
            child: Align(
              alignment: Alignment.centerLeft,
              child: _StreakBadge(days: entry.streakDays),
            ),
          ),
          Expanded(
            flex: 17,
            child: Text(
              entry.latestSession,
              style: const TextStyle(color: _muted, fontSize: 13),
            ),
          ),
          SizedBox(
            width: 100,
            child: OutlinedButton.icon(
              onPressed: onProfile,
              icon: const Icon(Icons.visibility_outlined, size: 16),
              label: const Text('Profile'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF526159),
                side: const BorderSide(color: Color(0xFFA3ADA7)),
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
                textStyle: const TextStyle(fontSize: 13),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StreakBadge extends StatelessWidget {
  const _StreakBadge({required this.days});

  final int days;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF3CC),
      borderRadius: BorderRadius.circular(4),
    ),
    child: Text(
      '$days d',
      style: const TextStyle(
        color: Color(0xFF886A13),
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

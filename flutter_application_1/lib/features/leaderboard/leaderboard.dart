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
  });

  final String player;
  final String username;
  final String gameMode;
  final int games;
  final int score;
  final int accuracy;
  final int streakDays;
  final String latestSession;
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
    final entries = data.entries.where((entry) {
      final matchesMode =
          data.appliedMode == 'All Modes Combined' ||
          entry.gameMode == data.appliedMode;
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
      final heading = const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Celebrate steady learning progress.',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
          SizedBox(height: 4),
          Text(
            'Rankings driven by actual recorded game sessions from the Flutter mobile application.',
            style: TextStyle(color: _muted, fontSize: 10),
          ),
        ],
      );
      final export = OutlinedButton.icon(
        onPressed: _exportLeaderboard,
        icon: const Icon(Icons.file_download_outlined, size: 14),
        label: const Text('Export CSV'),
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF526159),
          side: const BorderSide(color: _border),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
          textStyle: const TextStyle(fontSize: 9),
        ),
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

  Widget _leaderboardPodium(List<_LeaderboardEntry> entries) {
    final topThree = entries.take(3).toList();
    final positions = <int, _LeaderboardEntry>{
      for (var index = 0; index < topThree.length; index++)
        index: topThree[index],
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF5EC),
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.emoji_events_rounded, size: 13, color: Colors.amber),
              SizedBox(width: 6),
              Text(
                'TOP PERFORMING LEARNERS · ALL',
                style: TextStyle(
                  color: _accent,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: .5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 520;
              final second = positions[1];
              final champion = positions[0];
              final third = positions[2];
              if (compact) {
                return Column(
                  children: [
                    if (champion != null)
                      _PodiumLearner(entry: champion, rank: 1),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        if (second != null)
                          _PodiumLearner(entry: second, rank: 2),
                        if (third != null)
                          _PodiumLearner(entry: third, rank: 3),
                      ],
                    ),
                  ],
                );
              }
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (second != null)
                    Expanded(child: _PodiumLearner(entry: second, rank: 2)),
                  if (champion != null)
                    Expanded(child: _PodiumLearner(entry: champion, rank: 1)),
                  if (third != null)
                    Expanded(child: _PodiumLearner(entry: third, rank: 3)),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _leaderboardFilters() {
    final data = _leaderboardData;
    final modes = _FeatureFilterDropdown(
      key: const ValueKey('leaderboard-mode-filter'),
      value: data.modeSelection,
      items: const [
        'All Modes Combined',
        'Waste Catcher',
        'Eco Quiz',
        'Waste Match',
      ],
      onChanged: (value) => _update(() => data.modeSelection = value),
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

  Future<void> _exportLeaderboard() async {
    final entries = _rankedLeaderboardEntries();
    final csv = [
      'Rank,Player,Username,Games,Score,Accuracy,Streak,Latest Session',
      for (var index = 0; index < entries.length; index++)
        '${index + 1},"${entries[index].player}",${entries[index].username},${entries[index].games},${entries[index].score},${entries[index].accuracy}%,${entries[index].streakDays} days,${entries[index].latestSession}',
    ].join('\r\n');
    await Clipboard.setData(ClipboardData(text: csv));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Leaderboard CSV copied to clipboard.')),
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
    final initials = entry.player
        .split(' ')
        .map((part) => part[0])
        .take(2)
        .join();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (rank == 1)
          const Icon(Icons.emoji_events_rounded, color: Colors.amber, size: 23),
        CircleAvatar(
          radius: rank == 1 ? 22 : 18,
          backgroundColor: const Color(0xFF278B56),
          child: Text(
            initials,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 5),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(
            color: rank == 1
                ? const Color(0xFFFFC928)
                : const Color(0xFF718078),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            rank == 1
                ? '#1 Champion'
                : rank == 2
                ? '#2 Second'
                : '#3 Third',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 8,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          entry.player,
          style: TextStyle(
            fontSize: rank == 1 ? 13 : 11,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          '${entry.score} pts',
          style: const TextStyle(
            color: _accent,
            fontSize: 9,
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          '${entry.accuracy}% accuracy',
          style: const TextStyle(color: _muted, fontSize: 8),
        ),
      ],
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
      color: const Color(0xFFF7F9F7),
      child: const Row(
        children: [
          SizedBox(width: 65, child: Text('RANK', style: style)),
          SizedBox(width: 190, child: Text('PLAYER', style: style)),
          SizedBox(width: 150, child: Text('GAMES COMPLETED', style: style)),
          SizedBox(width: 115, child: Text('SCORE', style: style)),
          SizedBox(width: 105, child: Text('ACCURACY', style: style)),
          SizedBox(width: 95, child: Text('STREAK', style: style)),
          SizedBox(width: 170, child: Text('LATEST SESSION', style: style)),
          SizedBox(width: 100, child: Text('ACTION', style: style)),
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
          SizedBox(
            width: 65,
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
          SizedBox(
            width: 190,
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
          SizedBox(
            width: 150,
            child: Text(
              '${entry.games} rounds',
              style: const TextStyle(fontSize: 13),
            ),
          ),
          SizedBox(
            width: 115,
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
          SizedBox(
            width: 105,
            child: Text(
              '${entry.accuracy}%',
              style: TextStyle(
                color: accuracyColor,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          SizedBox(width: 95, child: _StreakBadge(days: entry.streakDays)),
          SizedBox(
            width: 170,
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

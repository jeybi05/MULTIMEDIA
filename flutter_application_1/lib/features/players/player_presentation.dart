part of '../../main.dart';

const _playerJade = Color(0xFF007649);
const _playerTeal = Color(0xFF047E79);
const _playerLime = Color(0xFF348A26);
const _playerGold = Color(0xFFA66A0B);
const _playerViolet = Color(0xFF7240B1);
const _playerRed = Color(0xFFB34341);

enum _PlayerScene {
  directory(Icons.groups_rounded, _playerTeal),
  records(Icons.assignment_rounded, _playerLime),
  accounts(Icons.verified_user_rounded, _playerJade),
  profile(Icons.badge_rounded, _playerGold);

  const _PlayerScene(this.icon, this.color);
  final IconData icon;
  final Color color;
}

class _PlayerEmblem extends StatelessWidget {
  const _PlayerEmblem(this.icon, this.color, {this.size = 52, this.art});

  final IconData icon;
  final Color color;
  final double size;
  final String? art;

  @override
  Widget build(BuildContext context) {
    if (art case final asset?) {
      return Image.asset(
        asset,
        width: size,
        height: size,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
      );
    }
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(size * .29),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(color, Colors.white, .40)!,
              color,
              Color.lerp(color, const Color(0xFF001E13), .43)!,
            ],
            stops: const [0, .48, 1],
          ),
          border: Border.all(color: Colors.white.withValues(alpha: .72)),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: .34),
              blurRadius: 11,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Icon(
          icon,
          size: size * .56,
          color: Colors.white,
          shadows: const [
            Shadow(
              color: Color(0xAA00251A),
              offset: Offset(0, 2),
              blurRadius: 3,
            ),
          ],
        ),
      ),
    );
  }
}

class _PlayersSegment extends StatelessWidget {
  const _PlayersSegment({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    child: DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: selected
              ? const [Color(0xFF46A63D), Color(0xFF007044), Color(0xFF005534)]
              : const [Colors.white, Color(0xFFEDF7F2)],
        ),
        border: Border.all(
          color: selected ? const Color(0xFF85CD65) : const Color(0xFFDBEBE3),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x21154D3A),
            blurRadius: 5,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: TextButton.icon(
        style: TextButton.styleFrom(
          minimumSize: const Size(0, 43),
          foregroundColor: selected ? Colors.white : const Color(0xFF104F39),
          backgroundColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        onPressed: onPressed,
        icon: Icon(icon, size: 21),
        label: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
    ),
  );
}

class _PlayerPanelTitle extends StatelessWidget {
  const _PlayerPanelTitle(
    this.title,
    this.icon, {
    this.subtitle,
    this.color = _playerJade,
  });
  final String title;
  final String? subtitle;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 10,
    children: [
      _PlayerEmblem(icon, color, size: 30),
      Expanded(
        child: _PanelTitle(title: title, subtitle: subtitle ?? ''),
      ),
    ],
  );
}

class _PlayerRowScope extends InheritedWidget {
  const _PlayerRowScope({required super.child});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_PlayerRowScope>() != null;

  @override
  bool updateShouldNotify(_PlayerRowScope oldWidget) => false;
}

class _PlayerPanels extends StatelessWidget {
  const _PlayerPanels(this.children, {this.flex, this.breakpoint = 800});
  final List<Widget> children;
  final List<int>? flex;
  final double breakpoint;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      if (bounds.maxWidth < breakpoint) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: children,
        );
      }
      final row = Row(
        spacing: 12,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (index, child) in children.indexed)
            Expanded(flex: flex?[index] ?? 1, child: child),
        ],
      );
      return Stack(
        children: [
          Positioned.fill(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                for (final (index, _) in children.indexed)
                  Expanded(
                    flex: flex?[index] ?? 1,
                    child: const _PlayerPanelSurface(child: SizedBox.expand()),
                  ),
              ],
            ),
          ),
          _PlayerRowScope(child: row),
        ],
      );
    },
  );
}

class _PlayerAnalyticsPanel extends StatelessWidget {
  const _PlayerAnalyticsPanel({
    required this.title,
    required this.child,
    this.tint = _playerTeal,
  });
  final Widget title;
  final Widget child;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [title, child],
      ),
    );
    if (_PlayerRowScope.of(context)) return content;
    return _PlayerPanelSurface(tint: tint, child: content);
  }
}

class _PlayerRosterAnalytics extends StatefulWidget {
  const _PlayerRosterAnalytics({
    super.key,
    required this.players,
    required this.accounts,
    this.loadDashboard,
  });
  final List<_Player> players;
  final bool accounts;
  final Future<_DashboardSnapshot?> Function(DateTimeRange)? loadDashboard;

  @override
  State<_PlayerRosterAnalytics> createState() => _PlayerRosterAnalyticsState();
}

class _PlayerRosterAnalyticsState extends State<_PlayerRosterAnalytics> {
  int _days = 7;
  late DateTimeRange _range = _dateRange(_days);
  late Future<_DashboardSnapshot?>? _snapshot = widget.accounts
      ? null
      : widget.loadDashboard?.call(_range);

  DateTimeRange _dateRange(int days) {
    final now = DateTime.now().toUtc();
    final end = DateTime.utc(now.year, now.month, now.day);
    return DateTimeRange(
      start: end.subtract(Duration(days: days - 1)),
      end: end,
    );
  }

  void _changeRange(int? days) {
    if (days == null) return;
    final range = _dateRange(days);
    final request = widget.accounts ? null : widget.loadDashboard?.call(range);
    setState(() {
      _days = days;
      _range = range;
      _snapshot = request;
    });
  }

  @override
  Widget build(BuildContext context) {
    final status = _PlayerStatusChart(players: widget.players);
    if (widget.accounts) {
      final dates = widget.players
          .map((player) => player.registrationDate)
          .nonNulls
          .toList();
      final counts = <String, int>{};
      for (final date in dates) {
        final label = _dashboardDate(date);
        counts.update(label, (count) => count + 1, ifAbsent: () => 1);
      }
      final points = _dailyDashboardPoints([
        for (final entry in counts.entries)
          (label: entry.key, value: entry.value, comparison: null),
      ], _range);
      return _PlayerPanels(
        [
          status,
          _trend(
            'Recent registrations',
            'Known registration dates in the loaded roster · UTC',
            _DashboardChart.registrations,
            dates.isEmpty && widget.players.isNotEmpty ? null : points,
          ),
        ],
        flex: const [2, 3],
      );
    }
    return FutureBuilder<_DashboardSnapshot?>(
      future: _snapshot,
      builder: (context, result) {
        final snapshot = result.connectionState == ConnectionState.done
            ? result.data
            : null;
        final points = snapshot?.charts[_DashboardChart.onlineQuizAttempts];
        final waiting = result.connectionState == ConnectionState.waiting;
        return _PlayerPanels(
          [
            _trend(
              'Player activity trend',
              'Submitted online quiz answers · UTC',
              _DashboardChart.onlineQuizAttempts,
              points == null ? null : _dailyDashboardPoints(points, _range),
              loading: waiting,
            ),
            status,
            _PlayerAnalyticsPanel(
              title: const _PlayerPanelTitle(
                'Online quiz results',
                Icons.school_rounded,
                color: _playerViolet,
              ),
              child: _quizResults(snapshot, waiting),
            ),
          ],
          flex: const [5, 3, 3],
          breakpoint: 960,
        );
      },
    );
  }

  Widget _trend(
    String title,
    String subtitle,
    _DashboardChart metric,
    List<_DashboardPoint>? points, {
    bool loading = false,
  }) => _PlayerAnalyticsPanel(
    title: Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      alignment: WrapAlignment.spaceBetween,
      spacing: 10,
      runSpacing: 8,
      children: [
        SizedBox(
          width: 205,
          child: _PlayerPanelTitle(
            title,
            Icons.query_stats_rounded,
            subtitle: subtitle,
          ),
        ),
        if (widget.accounts || widget.loadDashboard != null)
          DropdownButton<int>(
            key: const ValueKey('players-chart-period'),
            value: _days,
            isDense: true,
            items: const [
              DropdownMenuItem(value: 7, child: Text('Last 7 days')),
              DropdownMenuItem(value: 30, child: Text('Last 30 days')),
            ],
            onChanged: loading ? null : _changeRange,
          ),
      ],
    ),
    child: loading
        ? const LinearProgressIndicator(
            semanticsLabel: 'Loading player analytics',
          )
        : points == null || points.isEmpty
        ? const _AdminNotice(
            'Trend unavailable from this data source.',
            inline: true,
          )
        : _DashboardPlot(
            key: ValueKey((metric, _days)),
            chart: metric,
            points: points,
          ),
  );

  Widget _quizResults(_DashboardSnapshot? snapshot, bool waiting) {
    final summary = snapshot?.summary;
    final attempts = summary?[_DashboardSummary.onlineQuizAttempts];
    final accuracy = summary?[_DashboardSummary.onlineQuizAccuracy];
    final counts = widget.players.map((player) => player.quizAttempts).nonNulls;
    final rosterTotal = counts.isEmpty
        ? null
        : counts.fold(0, (sum, count) => sum + count);
    final accuracyRatio = accuracy == null
        ? null
        : (accuracy / 100).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF6F3FC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _playerViolet.withValues(alpha: .16)),
          ),
          child: Row(
            spacing: 12,
            children: [
              const _PlayerEmblem(Icons.quiz_rounded, _playerViolet, size: 46),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      attempts?.toString() ?? '—',
                      style: _adminNumber.copyWith(color: _ink, fontSize: 30),
                    ),
                    Text(
                      'Submitted · last $_days days',
                      style: const TextStyle(
                        fontSize: 12,
                        color: _muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (waiting)
          const LinearProgressIndicator()
        else
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: _background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      'Pilot accuracy',
                      style: TextStyle(
                        fontSize: 12,
                        color: _muted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      accuracy == null
                          ? 'Unavailable'
                          : '${_dashboardNumber(accuracy)}%',
                      style: _adminNumber.copyWith(
                        fontSize: 14,
                        color: accuracy == null ? _muted : _playerViolet,
                      ),
                    ),
                  ],
                ),
                if (accuracyRatio != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: accuracyRatio,
                      minHeight: 7,
                      color: _playerViolet,
                      backgroundColor: const Color(0xFFE7DDF7),
                    ),
                  )
                else
                  const Text(
                    'No graded submissions in this period',
                    style: TextStyle(fontSize: 12, color: _muted),
                  ),
              ],
            ),
          ),
        if (rosterTotal != null)
          Text(
            '$rosterTotal lifetime submissions across the loaded roster',
            style: const TextStyle(fontSize: 12, color: _muted),
          ),
      ],
    );
  }
}

class _PlayerStatusChart extends StatefulWidget {
  const _PlayerStatusChart({required this.players});
  final List<_Player> players;

  @override
  State<_PlayerStatusChart> createState() => _PlayerStatusChartState();
}

class _PlayerStatusChartState extends State<_PlayerStatusChart> {
  _PlayerStatus? _focused;

  @override
  Widget build(BuildContext context) {
    const colors = [
      _playerLime,
      _playerGold,
      _playerRed,
      _playerViolet,
      _playerTeal,
    ];
    final counts = {for (final status in _PlayerStatus.values) status: 0};
    for (final player in widget.players) {
      counts.update(player.status, (value) => value + 1);
    }
    final entries = counts.entries
        .where((entry) => entry.value != 0 || entry.key.index < 3)
        .toList();
    final total = widget.players.length;
    return _PlayerAnalyticsPanel(
      title: const _PlayerPanelTitle(
        'Account status',
        Icons.verified_user_outlined,
        subtitle: 'Loaded roster distribution',
      ),
      child: total == 0
          ? const _AdminNotice(
              'No accounts in the loaded roster.',
              inline: true,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                Wrap(
                  spacing: 14,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox.square(
                      dimension: 136,
                      child: CustomPaint(
                        painter: _DashboardRingPainter(
                          [
                            for (final entry in entries)
                              (
                                label: entry.key.name,
                                value: entry.value,
                                comparison: null,
                              ),
                          ],
                          [
                            for (final entry in entries)
                              colors[entry.key.index],
                          ],
                          total,
                          entries.indexWhere((entry) => entry.key == _focused),
                        ),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${counts[_focused] ?? total}',
                                style: _adminNumber.copyWith(
                                  fontSize: 26,
                                  color: _ink,
                                ),
                              ),
                              Text(
                                _focused?.label ?? 'Accounts',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: _muted,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        for (final entry in entries)
                          MouseRegion(
                            onEnter: (_) =>
                                setState(() => _focused = entry.key),
                            onExit: (_) => setState(() => _focused = null),
                            child: TextButton(
                              onPressed: () => setState(
                                () => _focused = _focused == entry.key
                                    ? null
                                    : entry.key,
                              ),
                              style: TextButton.styleFrom(
                                foregroundColor: _ink,
                                backgroundColor: _focused == entry.key
                                    ? colors[entry.key.index].withValues(
                                        alpha: .08,
                                      )
                                    : null,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                minimumSize: const Size(0, 34),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                spacing: 7,
                                children: [
                                  Icon(
                                    Icons.circle,
                                    color: colors[entry.key.index],
                                    size: 10,
                                  ),
                                  Flexible(
                                    child: Text(
                                      '${entry.key.label} · ${entry.value} (${_dashboardNumber(entry.value * 100 / total)}%)',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                const Text(
                  'Hover or select a status to inspect its share of the loaded roster.',
                  style: TextStyle(fontSize: 11, color: _muted),
                ),
              ],
            ),
    );
  }
}

part of '../../main.dart';

enum _DashboardPeriod {
  today('Today'),
  yesterday('Yesterday'),
  last7Days('Last 7 Days'),
  last30Days('Last 30 Days'),
  thisMonth('This Month'),
  custom('Custom Date Range');

  const _DashboardPeriod(this.label);
  final String label;

  DateTimeRange dates(DateTime today, DateTimeRange? custom) {
    DateTime daysAgo(int days) =>
        DateTime(today.year, today.month, today.day - days);
    final start = switch (this) {
      _DashboardPeriod.today => today,
      yesterday => daysAgo(1),
      last7Days => daysAgo(6),
      last30Days => daysAgo(29),
      thisMonth => DateTime(today.year, today.month),
      _DashboardPeriod.custom => custom!.start,
    };
    final end = switch (this) {
      yesterday => daysAgo(1),
      _DashboardPeriod.custom => custom!.end,
      _ => today,
    };
    return DateTimeRange(start: start, end: end);
  }
}

enum _DashboardSummary {
  totalRegisteredPlayers('Total Registered Players', Icons.groups_outlined),
  activePlayers('Active Players', Icons.person_outline_rounded),
  onlineNow('Online Now', Icons.sensors_rounded),
  newPlayers('New Players', Icons.person_add_outlined),
  onlineQuizAttempts('Pilot Quiz Answers', Icons.quiz_outlined),
  onlineQuizAccuracy('Pilot Quiz Accuracy', Icons.track_changes_outlined),
  totalGameSessions('Total Game Sessions', Icons.sports_esports_outlined),
  completedGames('Completed Games', Icons.task_alt_outlined),
  completedLevels('Distinct Player-Level Clears', Icons.flag_outlined),
  campaignFinishers('Lifetime Campaign Finishers', Icons.emoji_events_outlined),
  averageAccuracy('Average Accuracy', Icons.track_changes_outlined),
  totalXpAwarded('Total XP Awarded', Icons.bolt_outlined, reward: true),
  archiveDiscoveries('Lifetime Specimen Discoveries', Icons.menu_book_outlined),
  masteredSpecimens('Lifetime Mastered Specimens', Icons.school_outlined),
  confirmedRewards(
    'Confirmed EcoCoins Rewards',
    Icons.workspace_premium_outlined,
    reward: true,
  ),
  totalEcoCoinsIssued(
    'Total EcoCoins Issued',
    Icons.paid_outlined,
    reward: true,
  ),
  totalEcoCoinsSpent(
    'Total EcoCoins Spent',
    Icons.shopping_bag_outlined,
    reward: true,
  ),
  activeGameModes('Active Game Modes', Icons.videogame_asset_outlined),
  publishedLevels('Published Levels', Icons.layers_outlined),
  activeDailyChallenges(
    'Active Daily Challenges',
    Icons.event_available_outlined,
  );

  const _DashboardSummary(this.label, this.icon, {this.reward = false});
  final String label;
  final IconData icon;
  final bool reward;

  String get reportScope => switch (this) {
    totalRegisteredPlayers => 'All registered accounts',
    onlineNow => 'Live snapshot',
    campaignFinishers || archiveDiscoveries || masteredSpecimens =>
      'Lifetime records',
    activeGameModes || publishedLevels || activeDailyChallenges =>
      'Current configuration',
    _ => 'Selected reporting period',
  };

  Object? reportValue(num? value) => switch (this) {
    averageAccuracy || onlineQuizAccuracy when value != null =>
      ReportPercentage(value),
    activeGameModes when value != null => display(value, (number) => number.toString()),
    _ => value,
  };

  String display(num value, String Function(int) number) => switch (this) {
    averageAccuracy || onlineQuizAccuracy => '${_dashboardNumber(value)}%',
    activeGameModes => '${number(value.toInt())} / 3',
    _ => number(value.toInt()),
  };
}

enum _DashboardChart {
  registrations('Player Registration Trends'),
  onlineQuizAttempts('Pilot Quiz Answers Over Time'),
  dailyActivePlayers('Daily Active Players'),
  monthlyActivePlayers('Monthly Active Players'),
  gamesPlayed('Games Played Over Time'),
  gameModePopularity('Game Mode Popularity'),
  averageAccuracy('Average Accuracy per Game', percentage: true),
  levelCompletion('Level Completion Rates', percentage: true),
  ecoCoins('EcoCoins Earned vs. Spent'),
  cosmeticPurchases('Cosmetic Purchase Trends'),
  dailyChallengeCompletion(
    'Daily Challenge Completion Rates',
    percentage: true,
  );

  const _DashboardChart(this.label, {this.percentage = false});
  final String label;
  final bool percentage;

  String display(num value) =>
      '${_dashboardNumber(value)}${percentage ? '%' : ''}';
}

enum _DashboardActivity {
  registrations(
    'Recent Registrations',
    'No player registrations in this period.',
  ),
  onlineQuizAttempts(
    'Online Quiz Submissions',
    'No online quiz answers were submitted in this period.',
  ),
  completedSessions(
    'Completed Game Sessions',
    'No completed game sessions in this period.',
  ),
  cosmeticPurchases(
    'Cosmetic Purchases',
    'No cosmetic purchases in this period.',
  ),
  achievementUnlocks(
    'Achievement Unlocks',
    'No achievements were unlocked in this period.',
  ),
  challengeCompletions(
    'Challenge Completions',
    'No daily challenges were completed in this period.',
  ),
  contentPublications(
    'Content Publications',
    'No content was published in this period.',
  ),
  administratorActivities(
    'Administrator Activities',
    'No administrator activity in this period.',
  ),
  systemWarnings('System Warnings', 'No system warnings in this period.');

  const _DashboardActivity(this.label, this.emptyMessage);
  final String label;
  final String emptyMessage;
}

String _dashboardNumber(num value) => value == value.round()
    ? value.round().toString()
    : value.toStringAsFixed(1);

String _dashboardDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

typedef _DashboardPoint = ({String label, num value, num? comparison});
typedef _DashboardEvent = ({String title, String? detail, DateTime occurredAt});

class _DashboardSnapshot {
  const _DashboardSnapshot({
    required this.summary,
    required this.charts,
    required this.activity,
    required this.fetchedAt,
  });

  final Map<_DashboardSummary, num> summary;
  final Map<_DashboardChart, List<_DashboardPoint>> charts;
  final Map<_DashboardActivity, List<_DashboardEvent>> activity;
  final DateTime fetchedAt;

  factory _DashboardSnapshot.fromJson(Object? value) {
    final document = _dashboardObject(value);
    final summary = _dashboardObject(document['summary']);
    final charts = _dashboardObject(document['charts']);
    final activity = _dashboardObject(document['activity']);

    return _DashboardSnapshot(
      fetchedAt: DateTime.now(),
      summary: {
        for (final metric in _DashboardSummary.values)
          if (summary[metric.name] case final num value) metric: value,
      },
      charts: {
        for (final chart in _DashboardChart.values)
          if (charts[chart.name] case final List<Object?> points)
            chart: points.map(_dashboardPoint).toList(),
      },
      activity: {
        for (final category in _DashboardActivity.values)
          if (activity[category.name] case final List<Object?> events)
            category: events.map(_dashboardEvent).toList()
              ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt)),
      },
    );
  }
}

Map<String, Object?> _dashboardObject(Object? value) {
  if (value is Map<String, Object?>) return value;
  throw const FormatException('Expected a dashboard JSON object.');
}

_DashboardPoint _dashboardPoint(Object? value) {
  final point = _dashboardObject(value);
  if (point case {'label': final String label, 'value': final num total}) {
    final comparison = point['comparison'];
    if (total >= 0 &&
        (comparison == null || comparison is num && comparison >= 0)) {
      return (label: label, value: total, comparison: comparison as num?);
    }
  }
  throw const FormatException('Invalid dashboard chart point.');
}

_DashboardEvent _dashboardEvent(Object? value) {
  final event = _dashboardObject(value);
  if (event case {
    'title': final String title,
    'occurredAt': final String timestamp,
  }) {
    final time = DateTime.tryParse(timestamp);
    final detail = event['detail'];
    if (time != null && (detail == null || detail is String)) {
      return (title: title, detail: detail as String?, occurredAt: time);
    }
  }
  throw const FormatException('Invalid dashboard activity event.');
}

extension _DashboardData on _AdminDashboardState {
  bool get _usesSupabaseDashboard =>
      widget.supabase != null && widget.dashboardApiUrl.trim().isEmpty;

  DateTime get _dashboardToday => DateUtils.dateOnly(
    _usesSupabaseDashboard ? DateTime.now().toUtc() : DateTime.now(),
  );

  void _loadDashboard() {
    _dashboardDateRange = _dashboardPeriod.dates(
      _dashboardToday,
      _customDashboardRange,
    );
    final endpoint = widget.dashboardApiUrl.trim();
    final database = _usesSupabaseDashboard ? widget.supabase : null;
    _dashboardRequest = database != null
        ? _requestSupabaseDashboard(database, _dashboardDateRange)
        : endpoint.isEmpty
        ? null
        : _requestDashboard(endpoint, _dashboardDateRange);
  }

  Future<_DashboardSnapshot?> _requestSupabaseDashboard(
    SupabaseClient database,
    DateTimeRange range,
  ) async {
    try {
      final payload = await database
          .rpc(
            'ecosort_admin_dashboard',
            params: {
              'from_date': _dashboardDate(range.start),
              'to_date': _dashboardDate(range.end),
            },
          )
          .timeout(const Duration(seconds: 15));
      return _DashboardSnapshot.fromJson(payload);
    } on Exception {
      return null;
    }
  }

  Future<_DashboardSnapshot?> _requestDashboard(
    String endpoint,
    DateTimeRange range,
  ) async {
    try {
      return await _fetchDashboard(endpoint, range);
    } on Exception {
      return null;
    }
  }

  Future<_DashboardSnapshot> _fetchDashboard(
    String endpoint,
    DateTimeRange range,
  ) async {
    final uri = Uri.base.resolve(endpoint);
    if (uri.host.isEmpty || (uri.scheme != 'http' && uri.scheme != 'https')) {
      throw const FormatException('Expected an HTTP dashboard URL.');
    }
    final query = uri.replace(
      queryParameters: {
        ...uri.queryParameters,
        'from': _dashboardDate(range.start),
        'to': _dashboardDate(range.end),
      },
    );
    const headers = {'Accept': 'application/json'};
    final get = widget.dashboardClient?.get ?? http.get;
    final response = await get(
      query,
      headers: headers,
    ).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw http.ClientException('Dashboard request failed', query);
    }
    return _DashboardSnapshot.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)),
    );
  }

  Future<void> _changeDashboardPeriod(_DashboardPeriod? period) async {
    if (period == null) return;
    if (period == _DashboardPeriod.custom) {
      final today = _dashboardToday;
      final dates = await showDateRangePicker(
        context: context,
        firstDate: DateTime(1900),
        lastDate: today,
        initialDateRange: _customDashboardRange ?? _dashboardDateRange,
      );
      if (!mounted || dates == null) return;
      _customDashboardRange = dates;
    }
    _update(() {
      _dashboardPeriod = period;
      _loadDashboard();
    });
  }
}

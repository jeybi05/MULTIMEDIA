part of '../../main.dart';

const _officialPeriods = {
  'daily': 'Daily',
  'weekly': 'Weekly',
  'monthly': 'Monthly',
  'all_time': 'All Time',
};
const _officialModes = {
  'overall': 'Overall',
  'catcher': 'Waste Catcher',
  'maze': 'Maze Waste Sorting',
  'quiz': 'Eco Quiz',
};

typedef _OfficialRankingPage = ({
  List<_LeaderboardEntry> entries,
  bool hasMore,
});

Future<_OfficialRankingPage> _readOfficialRankings(
  SupabaseClient? client,
  String mode,
  String period,
  int page, {
  String search = '',
}) async {
  if (client == null) return (entries: <_LeaderboardEntry>[], hasMore: false);
  final response =
      await client
              .rpc(
                'ecosort_rankings',
                params: {
                  'mode_key': mode,
                  'period_key': period,
                  'page_number': page,
                  'page_size': 20,
                  'player_search': search,
                },
              )
              .timeout(const Duration(seconds: 12))
          as _GameJson;
  return (
    entries: [
      for (final row in (response['entries'] as List).map(_gameObject))
        _LeaderboardEntry(
          rank: row['rank'] as int,
          player: row['name'] as String,
          username: row['name'] as String,
          gameMode: _officialModes[mode]!,
          games: row['games'] as int,
          score: row['score'] as int,
          accuracy: (row['accuracy'] as num).round(),
          streakDays: 0,
          latestSession: '',
        ),
    ],
    hasMore: response['hasMore'] == true,
  );
}

Widget _rankingPageControls(int page, bool hasMore, ValueChanged<int> select) =>
    Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        TextButton(
          onPressed: page > 1 ? () => select(page - 1) : null,
          child: const Text('Previous'),
        ),
        Text('Page $page'),
        TextButton(
          onPressed: hasMore ? () => select(page + 1) : null,
          child: const Text('Next'),
        ),
      ],
    );

class _OfficialAdminRankings extends StatefulWidget {
  const _OfficialAdminRankings({
    super.key,
    required this.client,
    this.section,
    required this.podium,
  });

  final SupabaseClient client;
  final String? section;
  final Widget Function(List<_LeaderboardEntry>, {bool official}) podium;

  @override
  State<_OfficialAdminRankings> createState() => _OfficialAdminRankingsState();
}

class _OfficialAdminRankingsState extends State<_OfficialAdminRankings> {
  bool get _reviews =>
      widget.section == 'Session Validation' || widget.section == 'Moderation';
  late String _mode =
      _officialModes.entries
          .where((e) => e.value == widget.section)
          .firstOrNull
          ?.key ??
      'overall';
  String _period = 'all_time';
  late String _eligibility = widget.section == 'Moderation'
      ? 'invalidated'
      : 'all';
  String _search = '';
  int _page = 1;
  late Future<
    ({List<_LeaderboardEntry> ranks, List<_GameJson> sessions, bool more})
  >
  _future = _load();

  Future<({List<_LeaderboardEntry> ranks, List<_GameJson> sessions, bool more})>
  _load() async {
    if (!_reviews) {
      final result = await _readOfficialRankings(
        widget.client,
        _mode,
        _period,
        _page,
        search: _search,
      );
      return (
        ranks: result.entries,
        sessions: <_GameJson>[],
        more: result.hasMore,
      );
    }
    final records =
        await widget.client
                .rpc(
                  'ecosort_ranking_review_queue',
                  params: {
                    'mode_key': _mode,
                    'period_key': _period,
                    'search_text': _search,
                    'eligibility_filter': _eligibility,
                    'page_number': _page,
                  },
                )
                .timeout(const Duration(seconds: 12))
            as List;
    return (
      ranks: <_LeaderboardEntry>[],
      sessions: records.take(20).map(_gameObject).toList(),
      more: records.length > 20,
    );
  }

  void _refresh([int page = 1]) {
    _page = page;
    final result = _load();
    setState(() {
      _future = result;
    });
  }

  Future<void> _review(_GameJson evidence) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => _RankingEvidenceDialog(evidence: evidence),
    );
    if (!mounted || reason == null) return;
    String message;
    try {
      await widget.client
          .rpc(
            'ecosort_ranking_review',
            params: {
              'session_cursor': evidence['cursor'],
              'decision': evidence['eligibility'] == 'invalidated'
                  ? 'restore'
                  : 'invalidate',
              'review_reason': reason,
              'expected_review': evidence['review_id'],
            },
          )
          .timeout(const Duration(seconds: 12));
      message = 'Ranking review saved to the audit trail.';
    } on Exception {
      message = 'The review could not be confirmed. Check the refreshed session history.';
    }
    if (!mounted) return;
    _refresh(_page);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _filter(
    String label,
    String value,
    Map<String, String> options,
    ValueChanged<String> changed,
  ) => DropdownButton<String>(
    value: value,
    hint: Text(label),
    items: [
      for (final entry in options.entries)
        DropdownMenuItem(value: entry.key, child: Text(entry.value)),
    ],
    onChanged: (value) {
      if (value == null) return;
      changed(value);
      _refresh();
    },
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 16,
    children: [
      _PlayerSurface(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              _PlayerPanelTitle(
                _reviews ? 'Campaign Session Review' : 'Official Standings',
                Icons.emoji_events_outlined,
                subtitle: _reviews
                    ? 'Inspect recorded evidence and review history.'
                    : 'Compare best game scores or campaign stars across all modes.',
              ),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 20,
                runSpacing: 10,
                children: [
                  _filter(
                    'Game',
                    _mode,
                    _officialModes,
                    (value) => _mode = value,
                  ),
                  _filter(
                    'Period',
                    _period,
                    _officialPeriods,
                    (value) => _period = value,
                  ),
                  if (_reviews)
                    _filter('Eligibility', _eligibility, const {
                      'all': 'All sessions',
                      'eligible': 'Eligible',
                      'invalidated': 'Invalidated',
                      'ineligible': 'Ineligible',
                    }, (value) => _eligibility = value),
                  IconButton(
                    tooltip: 'Refresh official rankings',
                    onPressed: () => _refresh(_page),
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
              SizedBox(
                width: 460,
                child: TextFormField(
                  initialValue: _search,
                  maxLength: 80,
                  decoration: InputDecoration(
                    labelText: _reviews
                        ? 'Search by username, player ID, or session ID'
                        : 'Search standings by username',
                    suffixIcon: const Icon(Icons.search),
                  ),
                  onFieldSubmitted: (text) {
                    _search = text.trim();
                    _refresh();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      FutureBuilder(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LinearProgressIndicator();
          }
          if (snapshot.hasError) {
            return const _PlayerSurface(
              child: ListTile(
                title: Text(
                  'Official ranking data could not load. Refresh to try again.',
                ),
              ),
            );
          }
          final data = snapshot.data!;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              if (!_reviews && _page == 1 && _search.isEmpty)
                widget.podium(data.ranks, official: true),
              _PlayerSurface(
                child: Column(
                  children: [
                    if (_reviews && data.sessions.isEmpty)
                      const ListTile(
                        title: Text(
                          'No recorded sessions match these filters.',
                        ),
                      ),
                    if (!_reviews && data.ranks.isEmpty)
                      const ListTile(
                        title: Text(
                          'No eligible rankings match these filters.',
                        ),
                      ),
                    for (final entry in data.ranks)
                      ListTile(
                        leading: Text('#${entry.rank}'),
                        title: Text(entry.username),
                        subtitle: Text(
                          '${entry.accuracy}% accuracy · ${entry.games} eligible runs',
                        ),
                        trailing: Text(
                          '${entry.score} ${_mode == 'overall' ? 'stars' : 'pts'}',
                        ),
                      ),
                    for (final evidence in data.sessions)
                      ListTile(
                        title: Text(
                          '${evidence['player']} · ${evidence['title']}',
                        ),
                        subtitle: Text(
                          '${evidence['score']} pts · ${evidence['accuracy']}% · ${evidence['eligibility']}${evidence['suspended'] == true ? ' · suspended' : ''}',
                        ),
                        trailing: IconButton(
                          tooltip: 'Inspect recorded session',
                          onPressed: () => _review(evidence),
                          icon: const Icon(Icons.fact_check_outlined),
                        ),
                      ),
                  ],
                ),
              ),
              if (_page > 1 || data.more)
                _rankingPageControls(_page, data.more, _refresh),
            ],
          );
        },
      ),
    ],
  );
}

class _RankingEvidenceDialog extends StatefulWidget {
  const _RankingEvidenceDialog({required this.evidence});
  final _GameJson evidence;

  @override
  State<_RankingEvidenceDialog> createState() => _RankingEvidenceDialogState();
}

class _RankingEvidenceDialogState extends State<_RankingEvidenceDialog> {
  final _form = GlobalKey<FormState>();
  String _reason = '';

  @override
  Widget build(BuildContext context) {
    final row = widget.evidence;
    final restore = row['eligibility'] == 'invalidated';
    final canReview = restore || row['eligibility'] == 'eligible';
    return AlertDialog(
      title: Text(row['title'] as String),
      scrollable: true,
      content: SizedBox(
        width: 500,
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 9,
            children: [
              Text('Session ${row['session']} · ${row['eligibility']}'),
              Text('Player ${row['player']} · ${row['player_id']}'),
              Text(
                '${row['score']} pts · ${row['stars']} stars · ${row['accuracy']}% accuracy · ${row['duration_ms']} ms',
              ),
              Text(
                '${row['correct']} correct · ${row['incorrect']} incorrect · ${row['unanswered']} unanswered',
              ),
              Text('Received ${row['received_at']}'),
              Text(
                'Level version ${row['configuration'] ?? 'bundled'} · catalog ${row['catalog'] ?? 'bundled'} · quiz ${row['quiz'] ?? 'bundled'}',
              ),
              for (final review in _gameList(row['reviews']).map(_gameObject))
                Text(
                  '${review['action']} · ${review['at']} · ${review['actor']}\n${review['reason']}',
                ),
              if (canReview)
                TextFormField(
                  onChanged: (text) => _reason = text.trim(),
                  maxLength: 1000,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Document the review reason',
                  ),
                  validator: (text) =>
                      _reason.isEmpty ? 'Enter a reason.' : null,
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
        if (canReview)
          FilledButton(
            onPressed: () {
              if (_form.currentState!.validate()) {
                Navigator.pop(context, _reason);
              }
            },
            child: Text(
              restore
                  ? 'Restore ranking eligibility'
                  : 'Invalidate for ranking',
            ),
          ),
      ],
    );
  }
}

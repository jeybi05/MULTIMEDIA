part of '../../main.dart';

class _ArchiveQuickReference extends StatefulWidget {
  const _ArchiveQuickReference({required this.client});
  final SupabaseClient? client;

  @override
  State<_ArchiveQuickReference> createState() => _ArchiveQuickReferenceState();
}

class _ArchiveQuickReferenceState extends State<_ArchiveQuickReference> {
  late Future<_GameJson?> _feed = _load();
  Future<_GameJson?> _load() =>
      _loadArchiveContent(widget.client, _ArchiveKind.classification);

  @override
  Widget build(BuildContext context) => FutureBuilder<_GameJson?>(
    future: _feed,
    builder: (context, snapshot) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        const _ArchiveSectionHeading(
          title: 'Quick Reference',
          description: 'Disposal instructions and examples for the four official waste categories.',
        ),
        if (snapshot.connectionState == ConnectionState.waiting)
          const LinearProgressIndicator()
        else if (snapshot.hasError)
          _PlayerSurface(
            child: ListTile(
              title: const Text(
                'Showing bundled guidance. Published updates could not load.',
              ),
              trailing: IconButton(
                tooltip: 'Retry loading published guidance',
                icon: const Icon(Icons.refresh),
                onPressed: () {
                  final feed = _load();
                  setState(() {
                    _feed = feed;
                  });
                },
              ),
            ),
          )
        else if (widget.client != null && !snapshot.hasData)
          const Text(
            'Showing bundled guidance. The Archive content migration is pending.',
          ),
        for (final category in _WasteCategoryCatalog().categories)
          _category(
            context,
            category,
            _gameObject(snapshot.data?[category.id]),
          ),
      ],
    ),
  );

  Widget _category(
    BuildContext context,
    _WasteCategory category,
    _GameJson published,
  ) {
    final examples = published['examples'] as String?;
    return _PlayerSurface(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 12,
        ),
        leading: Icon(Icons.recycling, color: category.color),
        title: Text(
          category.name,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            Text(published['guidance'] as String? ?? category.preparation),
            Text(
              'Examples · ${examples?.split('\n').map((line) => line.trim()).where((line) => line.isNotEmpty).join(' · ') ?? category.examples}',
            ),
            if (published['safety'] case final String safety) Text(safety),
          ],
        ),
      ),
    );
  }
}

class _ArchiveSectionHeading extends StatelessWidget {
  const _ArchiveSectionHeading({
    required this.title,
    required this.description,
  });
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 5,
    children: [
      Text(title, style: Theme.of(context).textTheme.headlineSmall),
      Text(description, style: const TextStyle(color: _muted)),
    ],
  );
}

Future<_GameJson?> _loadArchiveAnalytics(SupabaseClient? client) async {
  if (client == null) return null;
  final response = await client
      .rpc('ecosort_archive_admin_analytics')
      .timeout(const Duration(seconds: 10));
  if (response is! _GameJson || response['specimens'] is! List) {
    throw const FormatException('Invalid Eco Archive analytics.');
  }
  return response;
}

class _ArchiveAnalytics extends StatefulWidget {
  const _ArchiveAnalytics({
    super.key,
    required this.client,
    required this.library,
    required this.mastery,
  });
  final SupabaseClient? client;
  final Future<_WasteLibrary?> library;
  final bool mastery;

  @override
  State<_ArchiveAnalytics> createState() => _ArchiveAnalyticsState();
}

class _ArchiveAnalyticsState extends State<_ArchiveAnalytics> {
  late Future<_GameJson?> _request = _load();

  Future<_GameJson?> _load() => _loadArchiveAnalytics(widget.client);

  void _refresh() {
    final request = _load();
    setState(() {
      _request = request;
    });
  }

  @override
  Widget build(BuildContext context) {
    final mastery = widget.mastery;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        _ArchiveSectionHeading(
          title: mastery ? 'Mastery Analytics' : 'Discovery Analytics',
          description: mastery
              ? 'Synced specimen performance. Mastery requires 5 attempts, 80% accuracy, and 3 correct answers.'
              : 'Unique players and specimen encounters from synced gameplay.',
        ),
        FutureBuilder<_GameJson?>(
          future: _request,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const LinearProgressIndicator();
            }
            final data = snapshot.data;
            if (data == null) {
              final error = snapshot.error;
              return _PlayerSurface(
                child: ListTile(
                  title: Text(switch (error) {
                    PostgrestException(code: 'PGRST202') => 'Apply the Eco Archive analytics migration to load this report.',
                    null => 'Connect the Supabase admin workspace to view this report.',
                    _ => 'Eco Archive analytics could not load.',
                  }),
                  trailing: widget.client == null ? null : _refreshButton(),
                ),
              );
            }
            final rows = [
              for (final row in data['specimens'] as List) _gameObject(row),
            ];
            final field = mastery ? 'masteredPlayers' : 'players';
            final playerCount = data[field] as int;
            final players = playerCount == 1 ? 'player' : 'players';
            final specimens = rows.length == 1 ? 'specimen' : 'specimens';
            rows.sort((a, b) {
              final byPlayers = (b[field] as int).compareTo(a[field] as int);
              return byPlayers != 0
                  ? byPlayers
                  : (a['id'] as String).compareTo(b['id'] as String);
            });
            return _PlayerSurface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ListTile(
                    leading: Icon(
                      mastery ? Icons.insights : Icons.travel_explore,
                    ),
                    title: Text(
                      mastery
                          ? '$playerCount $players mastered at least one specimen'
                          : '$playerCount $players discovered ${rows.length} $specimens',
                    ),
                    trailing: _refreshButton(),
                  ),
                  const Divider(height: 1),
                  if (rows.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(20),
                      child: Text(
                        'No synced gameplay evidence tied to specimens yet.',
                      ),
                    )
                  else
                    FutureBuilder<_WasteLibrary?>(
                      future: widget.library,
                      builder: (context, library) => Column(
                        children: [
                          for (final row in rows)
                            _resultRow(row, library.data?.items[row['id']]),
                        ],
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  IconButton _refreshButton() => IconButton(
    tooltip: 'Refresh Archive analytics',
    onPressed: _refresh,
    icon: const Icon(Icons.refresh),
  );

  Widget _resultRow(_GameJson row, _WasteItem? item) {
    final attempts = row['attempts'] as int;
    final correct = row['correct'] as int;
    final accuracy = attempts == 0
        ? 'No graded attempts'
        : '${(100 * correct / attempts).toStringAsFixed(1)}% accuracy';
    final encounterCount = row['encounters'] as int? ?? attempts;
    final date = DateTime.tryParse(row['lastSeen']?.toString() ?? '')
        ?.toLocal();
    final seen = date == null
        ? ''
        : ' · ${MaterialLocalizations.of(context).formatMediumDate(date)}';
    final players = row['players'] == 1 ? 'player' : 'players';
    final encounters = encounterCount == 1 ? 'encounter' : 'encounters';
    return ListTile(
      leading: _WasteThumbnail(path: item?.text('image') ?? ''),
      title: Text(item?.name ?? row['id'].toString()),
      subtitle: Text(
        widget.mastery
            ? '$accuracy · $correct correct · ${attempts - correct} incorrect · ${row['masteredPlayers']} mastered'
            : '${row['players']} $players · $encounterCount $encounters$seen',
      ),
    );
  }
}

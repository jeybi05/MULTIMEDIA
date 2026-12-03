part of '../../main.dart';

class _PublicLearningGuide extends StatefulWidget {
  const _PublicLearningGuide({this.client});
  final SupabaseClient? client;

  @override
  State<_PublicLearningGuide> createState() => _PublicLearningGuideState();
}

class _PublicLearningGuideState extends State<_PublicLearningGuide> {
  final _categories = _WasteCategoryCatalog().categories;
  late final Future<List<_WasteItem>> _specimens = _loadSpecimens();
  late Future<_GameJson?> _published = _loadArchiveContent(
    widget.client,
    _ArchiveKind.classification,
  );

  static const _visuals = {
    'biodegradable': ('bin_green.png', ['banana', 'apple']),
    'recyclable': ('bin_blue.png', ['bottle', 'aluminum']),
    'residual': ('bin_amber.png', ['tissue', 'wrapper']),
    'special': ('bin_red.png', ['battery', 'phone']),
  };

  @override
  void didUpdateWidget(covariant _PublicLearningGuide oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.client != oldWidget.client) {
      _published = _loadArchiveContent(
        widget.client,
        _ArchiveKind.classification,
      );
    }
  }

  Future<List<_WasteItem>> _loadSpecimens() async {
    final source = await rootBundle.loadString(
      'assets/expedition/games/waste_library.json',
    );
    return [
      for (final json in _gameList(jsonDecode(source)).map(_gameObject))
        if (json['status'] == 'Published' && json['guide'] == true)
          _WasteItem(json),
    ];
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<_GameJson?>(
    future: _published,
    builder: (context, feed) => FutureBuilder<List<_WasteItem>>(
      future: _specimens,
      builder: (context, catalog) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 18,
        children: [
          const _PublicHeading(
            eyebrow: 'LEARNING GUIDE',
            title: 'The 4-Stream Waste Classification Matrix',
            detail: 'Recognize the four main waste categories and learn how to prepare items for the right collection stream.',
          ),
          LayoutBuilder(
            builder: (context, bounds) {
              final columns = bounds.maxWidth >= 930
                  ? 4
                  : bounds.maxWidth >= 590
                  ? 2
                  : 1;
              const gap = 13.0;
              final width = (bounds.maxWidth - (columns - 1) * gap) / columns;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final category in _categories)
                    SizedBox(
                      width: width,
                      child: _category(
                        category,
                        _gameObject(feed.data?[category.id]),
                        catalog.data ?? const [],
                      ),
                    ),
                ],
              );
            },
          ),
          if (widget.client != null) ...[
            if (feed.connectionState == ConnectionState.waiting)
              const Text('Checking for published Eco Archive guidance…')
            else if (!feed.hasData)
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Showing the bundled guide. Published updates are currently unavailable.',
                    style: _publicType(13, color: _publicMuted),
                  ),
                  TextButton(
                    onPressed: () => setState(
                      () => _published = _loadArchiveContent(
                        widget.client,
                        _ArchiveKind.classification,
                      ),
                    ),
                    child: const Text('Retry'),
                  ),
                ],
              ),
          ],
          if (catalog.hasError)
            Text(
              'Specimen illustrations are currently unavailable.',
              style: _publicType(13, color: _publicMuted),
            ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _publicMint,
              borderRadius: BorderRadius.circular(21),
            ),
            child: Wrap(
              spacing: 16,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Maze material destinations',
                  style: _publicType(16, weight: FontWeight.w800),
                ),
                for (final material in [
                  'Paper',
                  'Organic',
                  'Plastic',
                  'Glass',
                  'Metal',
                ])
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Text(
                      material,
                      style: _publicType(13, color: _publicMuted),
                    ),
                  ),
              ],
            ),
          ),
          Text(
            'Check your local collection rules before disposing of waste.',
            style: _publicType(14, color: _publicMuted),
          ),
        ],
      ),
    ),
  );

  Widget _category(
    _WasteCategory category,
    _GameJson published,
    List<_WasteItem> catalog,
  ) {
    final (bin, ids) = _visuals[category.id]!;
    final examples = [
      for (final id in ids) ...catalog.where((entry) => entry.id == id),
    ];
    final description =
        published['description'] as String? ?? category.description;
    final guidance = published['guidance'] as String? ?? category.preparation;
    final categoryArt = _categoryArtworkUrl(widget.client, published['artwork']);
    final illustration = Image.asset(
      'assets/expedition/games/bins/$bin',
      width: 158,
      height: 158,
      fit: BoxFit.contain,
      excludeFromSemantics: true,
    );
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(25),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 181,
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(.10, -.20),
                colors: [
                  Colors.white,
                  Color.alphaBlend(
                    category.color.withValues(alpha: .23),
                    _publicPaper,
                  ),
                ],
                radius: .88,
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (categoryArt != null)
                  Positioned.fill(child: Image.network(
                    categoryArt, fit: BoxFit.cover, excludeFromSemantics: true,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  )),
                Positioned(
                  right: 6,
                  top: 7,
                  child: Icon(
                    Icons.recycling_rounded,
                    size: 51,
                    color: category.color.withValues(alpha: .20),
                  ),
                ),
                if (category.id == 'residual')
                  ColorFiltered(
                    colorFilter: const ColorFilter.matrix([
                      .22,
                      .63,
                      .09,
                      0,
                      0,
                      .235,
                      .67,
                      .095,
                      0,
                      3,
                      .26,
                      .72,
                      .10,
                      0,
                      7,
                      0,
                      0,
                      0,
                      1,
                      0,
                    ]),
                    child: illustration,
                  )
                else
                  illustration,
                if (examples.isNotEmpty)
                  Positioned(
                    bottom: 10,
                    left: 8,
                    right: 8,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (final item in examples)
                          Tooltip(
                            message: item.name,
                            child: Container(
                              width: 43,
                              height: 43,
                              padding: const EdgeInsets.all(3),
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Color(0x25264B3D),
                                    blurRadius: 12,
                                  ),
                                ],
                              ),
                              child: Image.asset(
                                item.text('image'),
                                fit: BoxFit.contain,
                                semanticLabel: item.name,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Text(
                  category.name,
                  style: _publicType(23, weight: FontWeight.w800, spacing: -.6),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 54),
                  child: Text(
                    description,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: _publicType(15, color: _publicMuted, height: 1.25),
                  ),
                ),
                if (examples.isNotEmpty)
                  Text(
                    examples.map((e) => e.name).join(' • '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: _publicType(14, weight: FontWeight.w700),
                  ),
                Semantics(
                  identifier: 'public-learn-${category.id}',
                  child: TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: _publicInk,
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                    ),
                    onPressed: () => _openCategory(
                      category,
                      published,
                      description,
                      guidance,
                      examples,
                    ),
                    icon: const Icon(Icons.arrow_outward_rounded, size: 17),
                    label: const Text('Explore Category'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openCategory(
    _WasteCategory category,
    _GameJson published,
    String description,
    String guidance,
    List<_WasteItem> examples,
  ) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          category.name,
          style: _publicType(29, weight: FontWeight.w800),
        ),
        scrollable: true,
        content: SizedBox(
          width: 530,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Text(description),
              if (_categoryArtworkUrl(widget.client, published['artwork']) case final image?)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: AspectRatio(aspectRatio: 2, child: Image.network(
                    image, fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Image.asset(
                      _categoryBundledArt(category.id), fit: BoxFit.cover,
                    ),
                  )),
                ),
              Text(
                'Accepted examples',
                style: _publicType(17, weight: FontWeight.w800),
              ),
              Text(published['examples'] as String? ?? category.examples),
              Text(
                'Disposal and handling',
                style: _publicType(17, weight: FontWeight.w800),
              ),
              Text(published['preparation'] as String? ?? category.preparation),
              if (published['guidance'] is String) Text(guidance),
              if (published['safety'] case final String safety) Text(safety),
              if (published['nonexamples'] case final String nonexamples)
                Text('Does not belong: $nonexamples'),
              if (published['sources'] case final String sources) Text(sources),
              for (final example in examples)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Image.asset(
                    example.text('image'),
                    width: 47,
                    height: 47,
                  ),
                  title: Text(example.name),
                  subtitle: Text(example.text('guidance')),
                ),
              const Text(
                'Check your local collection rules before disposing of waste.',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class _PublicLeaderboard extends StatefulWidget {
  const _PublicLeaderboard({required this.client});
  final SupabaseClient? client;

  @override
  State<_PublicLeaderboard> createState() => _PublicLeaderboardState();
}

class _PublicLeaderboardState extends State<_PublicLeaderboard> {
  _ManagedGame? _mode;
  String _period = 'all_time';
  int _page = 1;
  late Future<_OfficialRankingPage> _standings = _load();

  Future<_OfficialRankingPage> _load() => _readOfficialRankings(
    widget.client,
    _mode?.name ?? 'overall',
    _period,
    _page,
  );

  void _change({_ManagedGame? mode, required String period, int page = 1}) {
    _mode = mode;
    _period = period;
    _page = page;
    final standings = _load();
    setState(() {
      _standings = standings;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 15,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(31),
          child: Stack(
            fit: StackFit.passthrough,
            children: [
              Positioned.fill(
                child: Image.asset(
                  'assets/expedition/public/records-hall.webp',
                  fit: BoxFit.cover,
                  alignment: const Alignment(.35, -.13),
                  excludeFromSemantics: true,
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        _publicInk,
                        _publicInk.withValues(alpha: .90),
                        _publicInk.withValues(alpha: .25),
                      ],
                      stops: const [0, .61, 1],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(27),
                child: Row(
                  spacing: 11,
                  children: [
                    const Expanded(
                      child: _PublicHeading(
                        eyebrow: 'ECOSORT RECORDS',
                        title: 'EcoSort Leaderboard',
                        detail:
                            'Explore standings across the three EcoSort games.',
                        light: true,
                      ),
                    ),
                    if (MediaQuery.sizeOf(context).width >= 730)
                      Image.asset(
                        'assets/expedition/metrics/trophy.png',
                        height: 178,
                        width: 178,
                        fit: BoxFit.contain,
                        excludeFromSemantics: true,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 9,
          runSpacing: 7,
          children: [
            for (final game in <_ManagedGame?>[null, ..._ManagedGame.values])
              ChoiceChip(
                key: ValueKey('public-rank-${game?.name ?? 'overall'}'),
                label: Text(game?.nameOnMenu ?? 'Overall'),
                selected: _mode == game,
                selectedColor: _publicLime,
                onSelected: (selected) {
                  if (selected) _change(mode: game, period: _period);
                },
              ),
            DropdownButton<String>(
              value: _period,
              items: [
                for (final period in _officialPeriods.entries)
                  DropdownMenuItem(
                    value: period.key,
                    child: Text(period.value),
                  ),
              ],
              onChanged: (value) {
                if (value != null) _change(mode: _mode, period: value);
              },
            ),
            IconButton(
              tooltip: 'Refresh standings',
              onPressed: () =>
                  _change(mode: _mode, period: _period, page: _page),
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        Text(
          _mode == null
              ? 'Overall standings use the best stars earned per campaign level.'
              : 'Each player ranks by their best eligible score in this game.',
          style: _publicType(15, color: _publicMuted, height: 1.36),
        ),
        FutureBuilder<_OfficialRankingPage>(
          future: _standings,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const LinearProgressIndicator();
            }
            if (snapshot.hasError) {
              return _recordNotice(
                'Official standings could not load. Refresh to try again.',
              );
            }
            final rankings = snapshot.data!.entries;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                if (rankings.isEmpty)
                  _recordNotice(
                    'No eligible scores for this game and period yet.',
                  ),
                if (_page == 1 && rankings.isNotEmpty)
                  LayoutBuilder(
                    builder: (context, bounds) => bounds.maxWidth >= 690
                        ? Row(
                            spacing: 12,
                            children: [
                              for (var rank = 0; rank < 3; rank++)
                                Expanded(
                                  child: _podium(
                                    rank,
                                    rankings.elementAtOrNull(rank),
                                  ),
                                ),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: 9,
                            children: [
                              for (var rank = 0; rank < 3; rank++)
                                _podium(rank, rankings.elementAtOrNull(rank)),
                            ],
                          ),
                  ),
                for (final entry in rankings.skip(_page == 1 ? 3 : 0))
                  ListTile(
                    leading: Text(
                      '${entry.rank}',
                      style: _publicType(16, weight: FontWeight.w800),
                    ),
                    title: Text(entry.username),
                    subtitle: Text('${entry.accuracy}% accuracy'),
                    trailing: Text(
                      '${_formatReportNumber(entry.score)} ${_mode == null ? 'stars' : 'pts'}',
                    ),
                  ),
                if (_page > 1 || snapshot.data!.hasMore)
                  _rankingPageControls(
                    _page,
                    snapshot.data!.hasMore,
                    (page) => _change(mode: _mode, period: _period, page: page),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _recordNotice(String detail) => Container(
    padding: const EdgeInsets.all(23),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
    ),
    child: Row(
      spacing: 14,
      children: [
        const Icon(Icons.emoji_events_outlined, color: _publicGreen, size: 35),
        Expanded(
          child: Text(detail, style: _publicType(17, color: _publicMuted)),
        ),
      ],
    ),
  );

  Widget _podium(int rank, _LeaderboardEntry? entry) {
    const metals = [Color(0xFFB5811A), Color(0xFF687D85), Color(0xFFA05C3C)];
    const captions = ['First place', 'Second place', 'Third place'];
    final tint = metals[rank];
    return Container(
      constraints: const BoxConstraints(minHeight: 137),
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color.alphaBlend(tint.withValues(alpha: .18), Colors.white),
            Colors.white,
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: tint.withValues(alpha: .26)),
      ),
      child: Row(
        spacing: 16,
        children: [
          CircleAvatar(
            radius: 29,
            backgroundColor: tint,
            foregroundColor: Colors.white,
            child: Icon(
              rank == 0
                  ? Icons.emoji_events_rounded
                  : Icons.military_tech_rounded,
              size: 28,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 5,
              children: [
                Text(
                  captions[rank],
                  style: _publicType(12, color: tint, weight: FontWeight.w700),
                ),
                Text(
                  entry?.username ?? 'No entry',
                  style: _publicType(25, weight: FontWeight.w800),
                ),
                if (entry != null)
                  Text(
                    '${_formatReportNumber(entry.score)} ${_mode == null ? 'stars' : 'pts'} • ${entry.accuracy}% accuracy',
                    style: _publicType(14, color: _publicMuted),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

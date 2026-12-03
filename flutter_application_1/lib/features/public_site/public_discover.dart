part of '../../main.dart';

const _publicTopics = [
  (
    'What EcoSort Is',
    Icons.public_rounded,
    'assets/expedition/lagoon.jpg',
    'EcoSort turns waste segregation into a tropical field expedition. Play through island environments, sort real-world waste, and learn why each material belongs in its collection stream.',
  ),
  (
    'Why Waste Segregation Matters',
    Icons.eco_rounded,
    'assets/expedition/games/stages/maze-coast.jpg',
    'Sorting at the source keeps food waste from contaminating recyclables, helps organic waste become compost, and keeps hazardous materials out of ordinary collection. It protects waterways and the communities that depend on them.',
  ),
  (
    'How Gameplay Supports Learning',
    Icons.psychology_rounded,
    'assets/expedition/games/quiz-lab.jpg',
    'Practice spotting recognizable materials, make a choice, and see the result. Active recall, immediate feedback, and progressively harder challenges make real-world sorting rules easier to remember.',
  ),
  (
    'Who Can Benefit',
    Icons.groups_rounded,
    'assets/expedition/games/stages/maze-research.jpg',
    'Students, families, educators, and community groups can use EcoSort as a starting point for learning about waste. The same skills apply to a school activity, a family recycling routine, or a local cleanup.',
  ),
];

class _PublicAboutStory extends StatefulWidget {
  const _PublicAboutStory({
    required this.reducedMotion,
    this.onLearnMore,
    this.standalone = false,
  });
  final bool reducedMotion, standalone;
  final VoidCallback? onLearnMore;

  @override
  State<_PublicAboutStory> createState() => _PublicAboutStoryState();
}

class _PublicAboutStoryState extends State<_PublicAboutStory> {
  int _index = 0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final wide = bounds.maxWidth >= 880;
      final (topic, glyph, art, description) = _publicTopics[_index];
      final story = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 17,
        children: [
          if (!widget.standalone)
            const _PublicHeading(
              eyebrow: 'ABOUT ECOSORT',
              title: 'Gamified Environmental Education for a Cleaner Planet',
              detail: 'Explore how EcoSort connects everyday sorting choices with the places they help protect.',
            ),
          for (final (index, (label, icon, _, _)) in _publicTopics.indexed)
            Semantics(
              identifier: 'public-topic-$index',
              selected: index == _index,
              child: Material(
                color: index == _index ? _publicInk : Colors.white,
                shape: RoundedRectangleBorder(
                  side: BorderSide(
                    color: index == _index ? _publicInk : _publicLine,
                  ),
                  borderRadius: BorderRadius.circular(17),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => setState(() => _index = index),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      spacing: 13,
                      children: [
                        Icon(
                          icon,
                          size: 20,
                          color: index == _index ? _publicLime : _publicGreen,
                        ),
                        Expanded(
                          child: Text(
                            label,
                            style: _publicType(
                              16,
                              weight: FontWeight.w600,
                              color: index == _index
                                  ? Colors.white
                                  : _publicInk,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.arrow_outward_rounded,
                          size: 16,
                          color: index == _index ? _publicLime : _publicMuted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          if (widget.onLearnMore case final open?)
            _PublicAction(
              key: const ValueKey('about-learn-more-button'),
              id: 'public-about-more',
              label: 'Learn More About EcoSort',
              icon: Icons.arrow_forward_rounded,
              primary: true,
              onPressed: open,
            ),
        ],
      );
      final visual = AnimatedSwitcher(
        duration: widget.reducedMotion
            ? Duration.zero
            : const Duration(milliseconds: 240),
        child: Column(
          key: ValueKey(topic),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 15,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(73),
                topRight: Radius.circular(28),
                bottomLeft: Radius.circular(28),
                bottomRight: Radius.circular(95),
              ),
              child: SizedBox(
                height: wide
                    ? (bounds.maxWidth * .32).clamp(345, 498).toDouble()
                    : (bounds.maxWidth * .61).clamp(205, 390).toDouble(),
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      art,
                      fit: BoxFit.cover,
                      alignment: const Alignment(0, -.25),
                      excludeFromSemantics: true,
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Color(0xB1002C20)],
                          stops: [.5, 1],
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 19,
                      left: 20,
                      right: 27,
                      child: Row(
                        spacing: 9,
                        children: [
                          Icon(glyph, size: 21, color: _publicLime),
                          Expanded(
                            child: Text(
                              topic,
                              style: _publicType(
                                wide ? 25 : 20,
                                color: Colors.white,
                                weight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                description,
                style: _publicType(17, color: _publicMuted, height: 1.45),
              ),
            ),
          ],
        ),
      );
      return wide
          ? Row(
              spacing: 55,
              children: [
                Expanded(flex: 5, child: story),
                Expanded(flex: 6, child: visual),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 25,
              children: [story, visual],
            );
    },
  );
}

extension _PublicGameIdentity on _ManagedGame {
  String get publicCategory => switch (this) {
    _ManagedGame.catcher => 'Sorting arcade',
    _ManagedGame.maze => 'Material exploration',
    _ManagedGame.quiz => 'Environmental knowledge',
  };

  String get publicArt => switch (this) {
    _ManagedGame.catcher => 'assets/expedition/games/catcher.jpg',
    _ManagedGame.maze => 'assets/expedition/games/maze.jpg',
    _ManagedGame.quiz => 'assets/expedition/games/quiz.jpg',
  };

  String get publicDescription => switch (this) {
    _ManagedGame.catcher => 'Drag falling waste into the correct stationary bin before it reaches the bottom. Learn to recognize the four main waste streams under pressure.',
    _ManagedGame.maze => 'Guide collected waste through the maze to its material-specific destination. Match paper, organic waste, plastic, glass, and metal.',
    _ManagedGame.quiz => 'Take on environmental questions, identify waste from images, and work through scenarios that explain the choices behind better sorting.',
  };
}

class _PublicGameShowcase extends StatefulWidget {
  const _PublicGameShowcase({
    required this.reducedMotion,
    required this.onPreview,
    this.introduction,
    this.summaries = const {},
  });
  final bool reducedMotion;
  final VoidCallback onPreview;
  final String? introduction;
  final Map<_ManagedGame, String> summaries;

  @override
  State<_PublicGameShowcase> createState() => _PublicGameShowcaseState();
}

class _PublicGameShowcaseState extends State<_PublicGameShowcase> {
  final _catalog = _GameCatalog.load();
  var _selected = _ManagedGame.catcher;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final wide = bounds.maxWidth >= 840;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 20,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 16,
            runSpacing: 14,
            children: [
              _PublicHeading(
                eyebrow: 'INTERACTIVE GAMEPLAY',
                title: 'Explore the Island Game Modes',
                detail:
                    widget.introduction ??
                    'Three ways to practice better sorting.',
              ),
              _PublicAction(
                key: const ValueKey('hero-trailer-card'),
                id: 'public-gameplay-preview',
                label: 'Watch Gameplay Preview',
                icon: Icons.play_circle_outline_rounded,
                onPressed: widget.onPreview,
              ),
            ],
          ),
          FutureBuilder<_GameCatalog?>(
            future: _catalog,
            builder: (context, snapshot) => AnimatedSwitcher(
              duration: widget.reducedMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 225),
              child: _gameFeature(
                _selected,
                snapshot.data,
                wide: wide,
                loading: snapshot.connectionState == ConnectionState.waiting,
              ),
            ),
          ),
          if (bounds.maxWidth >= 640)
            Row(
              spacing: 12,
              children: [
                for (final game in _ManagedGame.values)
                  Expanded(child: _selector(game)),
              ],
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                for (final game in _ManagedGame.values) _selector(game),
              ],
            ),
        ],
      );
    },
  );

  Widget _gameFeature(
    _ManagedGame game,
    _GameCatalog? data, {
    required bool wide,
    required bool loading,
  }) {
    final details = data?.general(game);
    final levels = data
        ?.levels(game)
        .where((level) => level.published)
        .toList();
    final stages = levels?.map((level) => level.stage).toSet().length;
    final objectives = _gameList(details?['learningObjectives'])
        .whereType<String>()
        .toList();
    final specifics = stages == null
        ? (loading ? 'Loading campaign details…' : 'Level details unavailable')
        : '${levels!.length} levels • $stages stages';
    final art = SizedBox(
      height: wide ? 360 : 225,
      width: double.infinity,
      child: Image.asset(
        game.publicArt,
        fit: BoxFit.cover,
        excludeFromSemantics: true,
      ),
    );
    final information = Padding(
      padding: EdgeInsets.all(wide ? 31 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Text(
            game.publicCategory.toUpperCase(),
            style: _publicType(
              12,
              color: game.color,
              weight: FontWeight.w800,
              spacing: 1.65,
            ),
          ),
          Text(
            game.nameOnMenu,
            style: _publicType(
              wide ? 44 : 33,
              height: 1.01,
              spacing: -1.5,
              weight: FontWeight.w800,
            ),
          ),
          Text(
            widget.summaries[game] ?? game.publicDescription,
            style: _publicType(17, color: _publicMuted, height: 1.38),
          ),
          Text(
            specifics,
            style: _publicType(15, color: game.color, weight: FontWeight.w700),
          ),
          _PublicAction(
            id: 'public-game-details',
            label: 'Game Details',
            icon: Icons.arrow_outward_rounded,
            primary: true,
            onPressed: () => _showDetails(game, specifics, objectives),
          ),
        ],
      ),
    );
    return Container(
      key: ValueKey('public-feature-${game.name}'),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          game.color.withValues(alpha: .045),
          Colors.white,
        ),
        borderRadius: BorderRadius.circular(33),
        boxShadow: const [
          BoxShadow(
            color: Color(0x20205742),
            blurRadius: 27,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: wide
          ? Row(
              children: [
                Expanded(flex: 6, child: art),
                Expanded(flex: 4, child: information),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [art, information],
            ),
    );
  }

  Widget _selector(_ManagedGame game) {
    final selected = game == _selected;
    return Semantics(
      identifier: 'public-game-${game.name}',
      selected: selected,
      child: Material(
        color: selected ? _publicInk : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: selected ? _publicInk : _publicLine),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => setState(() => _selected = game),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              spacing: 10,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(11),
                  child: Image.asset(
                    game.publicArt,
                    width: 85,
                    height: 47,
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                  ),
                ),
                Expanded(
                  child: Text(
                    game.nameOnMenu,
                    style: _publicType(
                      16,
                      color: selected ? Colors.white : _publicInk,
                      weight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 2),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showDetails(_ManagedGame game, String levels, List<String> objectives) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          game.nameOnMenu,
          style: _publicType(28, weight: FontWeight.w800),
        ),
        scrollable: true,
        content: SizedBox(
          width: 550,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(17),
                child: Image.asset(game.publicArt),
              ),
              Text(widget.summaries[game] ?? game.publicDescription),
              Text(
                levels,
                style: _publicType(
                  15,
                  color: game.color,
                  weight: FontWeight.w700,
                ),
              ),
              if (objectives.isNotEmpty) const Text('Learning objectives'),
              for (final objective in objectives) Text('• $objective'),
              const Text('Play the full campaign in the EcoSort Android app.'),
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

class _GameplayTrailerDialog extends StatefulWidget {
  const _GameplayTrailerDialog({required this.reducedMotion});
  final bool reducedMotion;

  @override
  State<_GameplayTrailerDialog> createState() => _GameplayTrailerDialogState();
}

class _GameplayTrailerDialogState extends State<_GameplayTrailerDialog> {
  _ManagedGame _scene = _ManagedGame.catcher;
  bool _showCaptions = true;
  late bool _autoplay = !widget.reducedMotion;

  void _advance() {
    setState(() {
      final games = _ManagedGame.values;
      _scene = games[(_scene.index + 1) % games.length];
      _autoplay = true;
    });
  }

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: _publicPaper,
    child: SizedBox(
      width: 670,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 13,
          children: [
            Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Text(
                    'EcoSort Gameplay Preview',
                    style: _publicType(23, weight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  tooltip: 'Close preview',
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            SizedBox(
              height: (MediaQuery.sizeOf(context).height * .54).clamp(
                160.0,
                520.0,
              ),
              child: GameplayVideo(
                key: ValueKey(_scene),
                clip: _scene.name,
                autoplay: _autoplay,
                onEnded: _advance,
                fallback: ClipRRect(
                  borderRadius: BorderRadius.circular(19),
                  child: Image.asset(
                    _scene.publicArt,
                    fit: BoxFit.contain,
                    excludeFromSemantics: true,
                  ),
                ),
              ),
            ),
            Wrap(
              spacing: 9,
              runSpacing: 5,
              children: [
                for (final game in _ManagedGame.values)
                  ChoiceChip(
                    key: ValueKey('public-preview-${game.name}'),
                    label: Text(game.nameOnMenu),
                    selected: _scene == game,
                    onSelected: (_) => setState(() => _scene = game),
                  ),
                IconButton(
                  tooltip: 'Toggle Closed Captions',
                  isSelected: _showCaptions,
                  icon: const Icon(Icons.closed_caption_off_outlined),
                  selectedIcon: const Icon(Icons.closed_caption_outlined),
                  onPressed: () =>
                      setState(() => _showCaptions = !_showCaptions),
                ),
              ],
            ),
            if (_showCaptions)
              Text(
                _scene.publicDescription,
                style: _publicType(17, color: _publicMuted, height: 1.4),
              ),
          ],
        ),
      ),
    ),
  );
}

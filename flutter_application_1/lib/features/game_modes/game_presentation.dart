part of '../../main.dart';

class _GameThemeSpec {
  const _GameThemeSpec({
    required this.eyebrow,
    required this.accent,
    required this.highlight,
    required this.surfaceTint,
    required this.gradientColors,
    required this.mascotAsset,
    required this.backdropAsset,
    required this.icon,
  });

  final String eyebrow;
  final Color accent;
  final Color highlight;
  final Color surfaceTint;
  final List<Color> gradientColors;
  final String mascotAsset;
  final String backdropAsset;
  final IconData icon;

  static _GameThemeSpec of(_ManagedGame game) => switch (game) {
    _ManagedGame.catcher => const _GameThemeSpec(
      eyebrow: 'COASTAL SORTING STATION',
      accent: Color(0xFFC2590A),
      highlight: Color(0xFFF6B74E),
      surfaceTint: Color(0xFFFFF8F0),
      gradientColors: [
        Color(0xFF1E2220),
        Color(0xFF472711),
        Color(0xFF7B4116),
      ],
      mascotAsset: 'assets/expedition/games/mascot-coastal.png',
      backdropAsset: 'assets/expedition/games/catcher.jpg',
      icon: Icons.delete_sweep_rounded,
    ),
    _ManagedGame.maze => const _GameThemeSpec(
      eyebrow: 'BOTANICAL RESEARCH LABYRINTH',
      accent: Color(0xFF0E7452),
      highlight: Color(0xFF7DE2B8),
      surfaceTint: Color(0xFFF2FBF7),
      gradientColors: [
        Color(0xFF0B2720),
        Color(0xFF134736),
        Color(0xFF1D6A4E),
      ],
      mascotAsset: 'assets/expedition/games/mascot-forest.png',
      backdropAsset: 'assets/expedition/games/maze.jpg',
      icon: Icons.route_rounded,
    ),
    _ManagedGame.quiz => const _GameThemeSpec(
      eyebrow: 'ENVIRONMENTAL RESEARCH LAB',
      accent: Color(0xFF6541A2),
      highlight: Color(0xFFF2C365),
      surfaceTint: Color(0xFFF8F5FF),
      gradientColors: [
        Color(0xFF1B1330),
        Color(0xFF392363),
        Color(0xFF56378D),
      ],
      mascotAsset: 'assets/expedition/games/mascot-scientist.png',
      backdropAsset: 'assets/expedition/games/quiz-lab.jpg',
      icon: Icons.school_rounded,
    ),
  };
}

class _GameCinematicHero extends StatelessWidget {
  const _GameCinematicHero({
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.gradientColors,
    required this.accent,
    required this.backdropAsset,
    required this.mascotAsset,
    this.badges = const [],
    this.actions = const [],
    this.metrics = const [],
    this.bannerArt,
    this.bannerKey,
  });

  final String eyebrow;
  final String title;
  final String description;
  final List<Color> gradientColors;
  final Color accent;
  final String backdropAsset;
  final String mascotAsset;
  final List<Widget> badges;
  final List<Widget> actions;
  final List<(String, String)> metrics;
  final Object? bannerArt;
  final Key? bannerKey;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors,
        ),
        border: Border.all(color: Colors.white.withValues(alpha: .16)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26091F18),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: .22,
              child: Image.asset(
                backdropAsset,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    gradientColors.first.withValues(alpha: .94),
                    gradientColors[1].withValues(alpha: .82),
                    gradientColors.last.withValues(alpha: .65),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: LayoutBuilder(
              builder: (context, bounds) {
                final wide = bounds.maxWidth >= 780;
                final intro = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 12,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: .14),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: .22),
                            ),
                          ),
                          child: Text(
                            eyebrow,
                            style: const TextStyle(
                              color: Color(0xFFE7F5ED),
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: .8,
                            ),
                          ),
                        ),
                        ...badges,
                      ],
                    ),
                    Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -.6,
                          height: 1.1,
                        ),
                      ),
                    ),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 680),
                      child: Text(
                        description,
                        style: const TextStyle(
                          color: Color(0xFFE2EFE8),
                          fontSize: 15,
                          height: 1.48,
                        ),
                      ),
                    ),
                    if (metrics.isNotEmpty)
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          for (final (label, value) in metrics)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: .22),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: .16),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    label,
                                    style: const TextStyle(
                                      color: Color(0xFFC3DED2),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    value,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    if (actions.isNotEmpty)
                      Wrap(spacing: 10, runSpacing: 8, children: actions),
                  ],
                );

                final visual = _HeroVisualCluster(
                  mascotAsset: mascotAsset,
                  backdropAsset: backdropAsset,
                  bannerArt: bannerArt,
                  bannerKey: bannerKey,
                  accent: accent,
                );

                if (wide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    spacing: 24,
                    children: [
                      Expanded(flex: 6, child: intro),
                      Expanded(flex: 5, child: visual),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 18,
                  children: [visual, intro],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroVisualCluster extends StatelessWidget {
  const _HeroVisualCluster({
    required this.mascotAsset,
    required this.backdropAsset,
    required this.accent,
    this.bannerArt,
    this.bannerKey,
  });

  final String mascotAsset;
  final String backdropAsset;
  final Color accent;
  final Object? bannerArt;
  final Key? bannerKey;

  @override
  Widget build(BuildContext context) {
    final art = bannerArt;
    return LayoutBuilder(
      builder: (context, constraints) {
        final mascotSize = (constraints.maxWidth * .35).clamp(88.0, 220.0);
        return Stack(
          alignment: Alignment.bottomRight,
          children: [
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withValues(alpha: .26)),
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: .35),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: AspectRatio(
                key: bannerKey,
                aspectRatio: 2,
                child: _ManagedGameArt(
                  value: art,
                  bundledFallback: backdropAsset,
                ),
              ),
            ),
            Positioned(
              right: 8,
              bottom: 4,
              child: IgnorePointer(
                child: Container(
                  width: mascotSize,
                  height: mascotSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: .35),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Image.asset(
                    mascotAsset,
                    fit: BoxFit.contain,
                    excludeFromSemantics: true,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _GameEqualGridScope extends InheritedWidget {
  const _GameEqualGridScope({required super.child});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_GameEqualGridScope>() != null;

  @override
  bool updateShouldNotify(_GameEqualGridScope oldWidget) => false;
}

class _GameCardBody extends StatelessWidget {
  const _GameCardBody({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      _GameEqualGridScope.of(context) ? Expanded(child: child) : child;
}

class _GameCardSpacer extends StatelessWidget {
  const _GameCardSpacer();

  @override
  Widget build(BuildContext context) => _GameEqualGridScope.of(context)
      ? const Spacer()
      : const SizedBox(height: 2);
}

class _GameEqualGrid extends StatelessWidget {
  const _GameEqualGrid({
    required this.children,
    this.desktopColumns = 3,
    this.tabletColumns = 2,
    this.desktopBreakpoint = 980,
    this.tabletBreakpoint = 620,
    this.gap = 14,
  });

  final List<Widget> children;
  final int desktopColumns;
  final int tabletColumns;
  final double desktopBreakpoint;
  final double tabletBreakpoint;
  final double gap;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, bounds) {
        final columns = bounds.maxWidth >= desktopBreakpoint
            ? desktopColumns
            : bounds.maxWidth >= tabletBreakpoint
            ? tabletColumns
            : 1;
        if (columns == 1) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: gap,
            children: children,
          );
        }
        final rows = <Widget>[];
        for (var i = 0; i < children.length; i += columns) {
          final slice = children.skip(i).take(columns).toList();
          rows.add(
            _GameEqualGridScope(
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: gap,
                  children: [
                    for (final child in slice) Expanded(child: child),
                    for (var empty = slice.length; empty < columns; empty++)
                      const Expanded(child: SizedBox.shrink()),
                  ],
                ),
              ),
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: gap,
          children: rows,
        );
      },
    );
  }
}

class _GameKpiCard extends StatelessWidget {
  const _GameKpiCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.subtitle,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return _PlayerPanelSurface(
      tint: color,
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Row(
          spacing: 12,
          children: [
            _PlayerEmblem(icon, color, size: 46),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 2,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    value,
                    style: _adminNumber.copyWith(
                      color: _adminRail,
                      fontSize: 23,
                    ),
                  ),
                  if (subtitle case final text? when text.isNotEmpty)
                    Text(
                      text,
                      style: const TextStyle(color: _muted, fontSize: 11.5),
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

class _GameSourceBadge extends StatelessWidget {
  const _GameSourceBadge({
    required this.label,
    required this.color,
    this.icon = Icons.info_outline_rounded,
  });

  final String label;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .11),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: .28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 5,
        children: [
          Icon(icon, size: 14, color: color),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GameUnavailableCard extends StatelessWidget {
  const _GameUnavailableCard({
    required this.title,
    required this.message,
    this.icon = Icons.cloud_off_rounded,
    this.accent = _playerTeal,
  });

  final String title;
  final String message;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Color.lerp(Colors.white, accent, .04),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          _PlayerEmblem(icon, accent, size: 38),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: _adminRail,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                Text(
                  message,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Deterministic Maze Layout Preview (aligned with ecosort_lobby/lib/maze)
// ---------------------------------------------------------------------------

typedef _AdminMazeCell = (int column, int row);

class _AdminMazePreviewData {
  const _AdminMazePreviewData({
    required this.columns,
    required this.rows,
    required this.paths,
    required this.start,
    required this.destinations,
  });

  final int columns;
  final int rows;
  final Set<_AdminMazeCell> paths;
  final _AdminMazeCell start;
  final Map<String, _AdminMazeCell> destinations;
}

const _mazeDirections = [(1, 0), (-1, 0), (0, 1), (0, -1)];
const _mazeSeeds = [
  107, 251, 401, 619, 733, 941, 1153, 1373, 1559, 1823,
  2063, 2221, 2423, 2683, 2903, 3181, 3373, 3571, 3779, 4019,
];

_AdminMazePreviewData? _buildAdminMazePreview(
  String templateId,
  List<String> materials,
) {
  final match = RegExp(r'^maze-l(\d+)$').firstMatch(templateId);
  final levelNum = int.tryParse(match?.group(1) ?? '');
  if (levelNum == null || levelNum < 1 || levelNum > _mazeSeeds.length) {
    return null;
  }
  final index = levelNum - 1;
  final stageOrder = (index ~/ 5) + 1;
  final columns = switch (stageOrder) {
    1 => 7,
    2 => 9,
    _ => 11,
  };
  final rows = switch (stageOrder) {
    1 => 9,
    2 => 11,
    3 => 13,
    _ => 15,
  };
  final extraPassages = switch (stageOrder) {
    1 => 4,
    2 => 3,
    3 => 2,
    _ => 1,
  };
  final seed = _mazeSeeds[index];
  final random = math.Random(seed);
  final start = ((columns ~/ 2) | 1, (rows ~/ 2) | 1);
  final activeMaterials = materials.isEmpty
      ? const ['paper', 'organic', 'plastic', 'glass', 'metal']
      : materials;

  for (var attempt = 0; attempt < 200; attempt++) {
    final paths = <_AdminMazeCell>{start};
    final active = <_AdminMazeCell>[start];
    while (active.isNotEmpty) {
      final pick = random.nextInt(3) == 0
          ? active.length - 1
          : random.nextInt(active.length);
      final (x, y) = active[pick];
      final options = [
        for (final (dx, dy) in _mazeDirections)
          if (x + 2 * dx > 0 &&
              x + 2 * dx < columns - 1 &&
              y + 2 * dy > 0 &&
              y + 2 * dy < rows - 1 &&
              !paths.contains((x + 2 * dx, y + 2 * dy)))
            (dx, dy),
      ];
      if (options.isEmpty) {
        active.removeAt(pick);
      } else {
        final (dx, dy) = options[random.nextInt(options.length)];
        paths.add((x + dx, y + dy));
        final next = (x + 2 * dx, y + 2 * dy);
        paths.add(next);
        active.add(next);
      }
    }
    final exits =
        paths
            .where(
              (cell) =>
                  cell != start &&
                  _mazeDirections
                          .where(
                            (step) => paths.contains((
                              cell.$1 + step.$1,
                              cell.$2 + step.$2,
                            )),
                          )
                          .length ==
                      1,
            )
            .toList()
          ..shuffle(random);
    if (exits.length < activeMaterials.length) continue;
    final reserved = exits.take(activeMaterials.length).toSet();
    final shortcuts = <_AdminMazeCell>[];
    for (var y = 1; y < rows - 1; y++) {
      for (var x = 1; x < columns - 1; x++) {
        if (x.isEven == y.isEven || paths.contains((x, y))) continue;
        final neighbors = _mazeDirections.map((step) => (x + step.$1, y + step.$2));
        if (neighbors.any(reserved.contains)) continue;
        if (neighbors.where(paths.contains).length == 2) shortcuts.add((x, y));
      }
    }
    shortcuts.shuffle(random);
    paths.addAll(shortcuts.take(extraPassages));
    return _AdminMazePreviewData(
      columns: columns,
      rows: rows,
      paths: paths,
      start: start,
      destinations: {
        for (final (idx, mat) in activeMaterials.indexed) mat: exits[idx],
      },
    );
  }
  return null;
}

class _AdminMazePreviewWidget extends StatefulWidget {
  const _AdminMazePreviewWidget({
    required this.templateId,
    required this.themeKey,
    required this.materials,
  });

  final String templateId;
  final String themeKey;
  final List<String> materials;

  @override
  State<_AdminMazePreviewWidget> createState() =>
      _AdminMazePreviewWidgetState();
}

class _AdminMazePreviewWidgetState extends State<_AdminMazePreviewWidget> {
  double _zoom = 1.0;

  Color _wallColor() => switch (widget.themeKey) {
    'maze-coast' => const Color(0xFF1F5D57),
    'maze-research' => const Color(0xFF28583E),
    'maze-mastery' => const Color(0xFF173D32),
    _ => const Color(0xFF236640),
  };

  Color _pathColor() => switch (widget.themeKey) {
    'maze-coast' => const Color(0xFFF3EFE3),
    'maze-research' => const Color(0xFFEAF3ED),
    'maze-mastery' => const Color(0xFFE6EFEA),
    _ => const Color(0xFFF3F6EE),
  };

  static Color _materialColor(String material) => switch (material) {
    'paper' => const Color(0xFF2563EB),
    'organic' => const Color(0xFF16A34A),
    'plastic' => const Color(0xFFD97706),
    'glass' => const Color(0xFF0891B2),
    'metal' => const Color(0xFF64748B),
    _ => _playerTeal,
  };

  @override
  Widget build(BuildContext context) {
    final data = _buildAdminMazePreview(widget.templateId, widget.materials);
    if (data == null) {
      return const _GameUnavailableCard(
        title: 'Maze layout unavailable',
        message: 'No deterministic mobile maze template matches this ID.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          runSpacing: 8,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _GameSourceBadge(
                  label: '${data.columns} × ${data.rows} grid',
                  color: _playerJade,
                  icon: Icons.grid_on_rounded,
                ),
                _GameSourceBadge(
                  label: 'Template: ${widget.templateId}',
                  color: _playerTeal,
                  icon: Icons.map_outlined,
                ),
                _GameSourceBadge(
                  label: '${data.destinations.length} material bays',
                  color: _playerGold,
                  icon: Icons.place_outlined,
                ),
              ],
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Zoom out maze',
                  onPressed: _zoom > 0.8
                      ? () => setState(() => _zoom = (_zoom - 0.2).clamp(0.8, 1.6))
                      : null,
                  icon: const Icon(Icons.zoom_out_rounded, size: 20),
                ),
                Text(
                  '${(_zoom * 100).round()}%',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: _adminRail,
                    fontSize: 12,
                  ),
                ),
                IconButton(
                  tooltip: 'Zoom in maze',
                  onPressed: _zoom < 1.6
                      ? () => setState(() => _zoom = (_zoom + 0.2).clamp(0.8, 1.6))
                      : null,
                  icon: const Icon(Icons.zoom_in_rounded, size: 20),
                ),
              ],
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _pathColor(),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _border),
          ),
          child: Center(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: (data.columns * 24.0 * _zoom).clamp(210.0, 480.0),
                child: AspectRatio(
                  aspectRatio: data.columns / data.rows,
                  child: Column(
                    children: [
                      for (var y = 0; y < data.rows; y++)
                        Expanded(
                          child: Row(
                            children: [
                              for (var x = 0; x < data.columns; x++)
                                Expanded(
                                  child: _mazeCellWidget(data, x, y),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        Wrap(
          spacing: 10,
          runSpacing: 6,
          children: [
            const Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 5,
              children: [
                Icon(Icons.play_circle_filled, size: 15, color: _adminRail),
                Text(
                  'Start position',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ],
            ),
            for (final entry in data.destinations.entries)
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 5,
                children: [
                  Icon(
                    Icons.circle,
                    size: 12,
                    color: _materialColor(entry.key),
                  ),
                  Text(
                    _wasteMaterials[entry.key] ?? entry.key,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }

  Widget _mazeCellWidget(_AdminMazePreviewData data, int x, int y) {
    final cell = (x, y);
    final isPath = data.paths.contains(cell);
    final isStart = data.start == cell;
    final dest = data.destinations.entries
        .where((entry) => entry.value == cell)
        .firstOrNull;
    return Container(
      margin: const EdgeInsets.all(.6),
      decoration: BoxDecoration(
        color: isPath ? _pathColor() : _wallColor(),
        borderRadius: BorderRadius.circular(isPath ? 2 : 3),
      ),
      child: isStart
          ? const Center(
              child: Icon(
                Icons.play_arrow_rounded,
                size: 14,
                color: _adminRail,
              ),
            )
          : dest != null
          ? Tooltip(
              message: _wasteMaterials[dest.key] ?? dest.key,
              child: Center(
                child: Container(
                  width: 14,
                  height: 14,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _materialColor(dest.key),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    (_wasteMaterials[dest.key] ?? dest.key)
                        .substring(0, 1)
                        .toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            )
          : null,
    );
  }
}

// ---------------------------------------------------------------------------
// Isolated Waste Catcher Administrative Sandbox Preview
// ---------------------------------------------------------------------------

class _CatcherSandboxPreview extends StatefulWidget {
  const _CatcherSandboxPreview({
    required this.items,
    required this.correctPoints,
    required this.incorrectPenalty,
  });

  final List<_WasteItem> items;
  final int correctPoints;
  final int incorrectPenalty;

  @override
  State<_CatcherSandboxPreview> createState() => _CatcherSandboxPreviewState();
}

class _CatcherSandboxPreviewState extends State<_CatcherSandboxPreview> {
  int _index = 0;
  int _score = 0;
  int _correct = 0;
  int _attempts = 0;
  String _feedback = 'Drag the specimen into one of the four stationary bins.';

  static const _bins = [
    (
      'biodegradable',
      'Biodegradable',
      'assets/expedition/games/bins/bin_green.png',
      Color(0xFF1B7A43),
    ),
    (
      'recyclable',
      'Recyclable',
      'assets/expedition/games/bins/bin_blue.png',
      Color(0xFF1D6FB8),
    ),
    (
      'residual',
      'Residual',
      'assets/expedition/games/bins/bin_amber.png',
      Color(0xFFB4690E),
    ),
    (
      'special',
      'Special Waste',
      'assets/expedition/games/bins/bin_red.png',
      Color(0xFFB33939),
    ),
  ];

  void _sortInto(String binKey, _WasteItem item) {
    final expected = item.text('category');
    final ok = expected == binKey;
    setState(() {
      _attempts++;
      if (ok) {
        _correct++;
        _score += widget.correctPoints;
        _feedback =
            'Correct: ${item.name} belongs in ${_wasteCategories[expected] ?? expected} (+${widget.correctPoints}).';
      } else {
        _score = (_score - widget.incorrectPenalty).clamp(0, 999999);
        _feedback =
            'Incorrect: ${item.name} belongs in ${_wasteCategories[expected] ?? expected} (−${widget.incorrectPenalty}).';
      }
      _index = (_index + 1) % widget.items.length;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) {
      return const _GameUnavailableCard(
        title: 'No specimens assigned',
        message: 'Assign at least one waste specimen to preview sorting.',
      );
    }
    final current = widget.items[_index % widget.items.length];
    final imagePath = current.text('image');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFDF8F1), Color(0xFFF5EFE6)],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE6D5BF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [
              const _GameSourceBadge(
                label: 'Isolated admin preview · No XP or official scores',
                color: Color(0xFFC2590A),
                icon: Icons.science_outlined,
              ),
              Wrap(
                spacing: 10,
                children: [
                  Text(
                    'Preview score: $_score',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: _adminRail,
                    ),
                  ),
                  Text(
                    'Accuracy: ${_attempts == 0 ? '—' : '${(_correct * 100 / _attempts).round()}%'}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _muted,
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() {
                      _index = 0;
                      _score = 0;
                      _correct = 0;
                      _attempts = 0;
                      _feedback =
                          'Drag the specimen into one of the four stationary bins.';
                    }),
                    child: const Text('Reset'),
                  ),
                ],
              ),
            ],
          ),
          Center(
            child: Draggable<_WasteItem>(
              data: current,
              feedback: Material(
                color: Colors.transparent,
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: _adminShadow,
                  ),
                  child: _WasteThumbnail(path: imagePath, size: 64),
                ),
              ),
              childWhenDragging: Opacity(
                opacity: .35,
                child: _specimenCard(current, imagePath),
              ),
              child: _specimenCard(current, imagePath),
            ),
          ),
          Text(
            _feedback,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _adminRail,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
          _GameEqualGrid(
            desktopColumns: 4,
            tabletColumns: 2,
            desktopBreakpoint: 720,
            tabletBreakpoint: 360,
            gap: 10,
            children: [
              for (final (key, label, asset, color) in _bins)
                DragTarget<_WasteItem>(
                  onAcceptWithDetails: (details) => _sortInto(key, details.data),
                  builder: (context, candidate, _) {
                    final hovered = candidate.isNotEmpty;
                    return InkWell(
                      onTap: () => _sortInto(key, current),
                      borderRadius: BorderRadius.circular(12),
                      child: AnimatedContainer(
                        duration: _adminMotion,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: hovered
                              ? color.withValues(alpha: .16)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: hovered ? color : color.withValues(alpha: .35),
                            width: hovered ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          spacing: 6,
                          children: [
                            Image.asset(
                              asset,
                              height: 46,
                              fit: BoxFit.contain,
                              excludeFromSemantics: true,
                            ),
                            Text(
                              label,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: color,
                                fontWeight: FontWeight.w800,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _specimenCard(_WasteItem item, String imagePath) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFFE6D5BF)),
      boxShadow: _adminShadow,
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        _WasteThumbnail(path: imagePath, size: 54),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              item.name,
              style: const TextStyle(
                color: _adminRail,
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
            const Text(
              'Drag to a stationary bin or click a bin below',
              style: TextStyle(color: _muted, fontSize: 12),
            ),
          ],
        ),
      ],
    ),
  );
}

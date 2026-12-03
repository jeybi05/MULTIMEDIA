part of '../../main.dart';

String _categoryBundledArt(String id) =>
    'assets/expedition/games/waste/category-$id.jpg';

String? _categoryArtworkUrl(SupabaseClient? client, Object? path) =>
    client != null &&
        path is String &&
        RegExp(r'^[0-9a-f-]{36}/[0-9a-f-]{36}\.(png|jpg|webp)$').hasMatch(path)
    ? client.storage.from('waste-catalog-images').getPublicUrl(path)
    : null;

class _WasteCategory {
  const _WasteCategory({
    required this.name,
    required this.color,
    required this.hexColor,
    required this.description,
    required this.examples,
    required this.preparation,
    required this.objective,
    required this.impact,
    this.artwork = '',
  });

  final String name;
  final Color color;
  final String hexColor;
  final String description;
  final String examples;
  final String preparation;
  final String objective;
  final String impact;
  final String artwork;
  String get id =>
      _wasteCategories.entries.firstWhere((entry) => entry.value == name).key;

  _WasteCategory copyWith({
    String? description,
    String? examples,
    String? preparation,
    String? artwork,
  }) {
    return _WasteCategory(
      name: name,
      color: color,
      hexColor: hexColor,
      description: description ?? this.description,
      examples: examples ?? this.examples,
      preparation: preparation ?? this.preparation,
      objective: objective,
      impact: impact,
      artwork: artwork ?? this.artwork,
    );
  }
}

class _WasteCategoryCatalog {
  final List<_WasteCategory> categories = [
    const _WasteCategory(
      name: 'Biodegradable',
      color: Color(0xFF228B45),
      hexColor: '#228B45 (Forest Green)',
      description: 'Organic waste originating from plants or animals that breaks down naturally in the environment.',
      examples: 'Fruit and vegetable peelings, food leftovers, dried leaves, coffee grounds, garden clippings.',
      preparation: 'Separate food waste from plastics and metals. Keep free of harsh chemicals. Suitable for home or community composting.',
      objective: 'Organic diversion & nutrient recovery',
      impact: 'Prevents methane generation in landfills via composting.',
    ),
    const _WasteCategory(
      name: 'Recyclable',
      color: Color(0xFF2F80ED),
      hexColor: '#2F80ED (Vibrant Blue)',
      description: 'Solid waste materials that can be sorted, cleaned, and reprocessed into useful new products or raw resources.',
      examples: 'PET plastic bottles, cardboard, newspaper, aluminum beverage cans, glass jars, tin containers.',
      preparation: 'Ensure items are empty, rinsed, and dry. Remove caps and rings if required by local collection standards.',
      objective: 'Clean material pulping & reprocessing',
      impact: 'Conserves virgin natural resources and energy.',
    ),
    const _WasteCategory(
      name: 'Residual',
      color: Color(0xFF7B8794),
      hexColor: '#7B8794 (Neutral Slate Gray)',
      description: 'Waste that currently has no practical recovery, recycling, or composting option through standard collection streams.',
      examples: 'Used sanitary napkins, soiled tissues, sachet wrappers, multi-layer laminated snack packaging, broken ceramics.',
      preparation: 'Wrap safely and securely before disposing in the gray residual bin to prevent litter and contamination.',
      objective: 'Safe sanitary disposal of unrecoverable items',
      impact: 'Minimizes contamination in legitimate recycling streams.',
    ),
    const _WasteCategory(
      name: 'Special Waste',
      color: Color(0xFFD95B59),
      hexColor: '#D95B59 (Hazard Warning Red)',
      description: 'Hazardous or electronic household waste containing toxic or reactive materials requiring controlled handling.',
      examples: 'Alkaline batteries, fluorescent light tubes, broken thermometers, pesticide containers, e-waste, expired medicines.',
      preparation: 'Never mix with ordinary household trash or burn. Store in a secure, leak-proof container and bring to an accredited collection drop-off.',
      objective: 'Strict isolation of toxic, reactive materials',
      impact: 'Shields water tables and sanitation workers from toxicity.',
    ),
  ];
}

extension _WasteCategoriesPage on _AdminDashboardState {
  Widget _wasteCategoriesModule() => FutureBuilder<_WasteLibrary?>(
    future: _wasteLibrary,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const LinearProgressIndicator();
      }
      final library = snapshot.data;
      if (library == null) {
        return const Text('The waste categories could not be loaded.');
      }
      final database = _wasteDatabase;
      if (database == null) return _wasteCategoryPage(library);
      return FutureBuilder<_GameJson?>(
        future: _categoryGuidance ??= _loadArchiveContent(
          database,
          _ArchiveKind.classification,
        ),
        builder: (context, feed) => _wasteCategoryPage(
          library,
          guidance: feed.data,
          loading: feed.connectionState == ConnectionState.waiting,
        ),
      );
    },
  );

  Widget _wasteCategoryPage(
    _WasteLibrary library, {
    _GameJson? guidance,
    bool loading = false,
  }) {
    final categories = [
      for (final base in _wasteCategoryCatalog.categories)
        base.copyWith(
          description:
              _gameObject(
                    guidance?[base.id] ?? library.categories[base.id],
                  )['description']
                  as String?,
          examples:
              _gameObject(
                    guidance?[base.id] ?? library.categories[base.id],
                  )['examples']
                  as String?,
          preparation:
              _gameObject(
                    guidance?[base.id] ?? library.categories[base.id],
                  )['preparation']
                  as String?,
          artwork:
              _categoryArtworkUrl(
                _wasteDatabase,
                _gameObject(guidance?[base.id])['thumbnail'],
              ) ??
              library.categories[base.id]?['artwork'] as String? ??
              _categoryBundledArt(base.id),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _WasteCategoryHeader(),
        if (guidance != null)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => _update(_reloadWaste),
              icon: const Icon(Icons.refresh),
              label: const Text('Refresh classifications'),
            ),
          ),
        if (_wasteDatabase != null && guidance == null)
          if (loading)
            const LinearProgressIndicator()
          else
            TextButton.icon(
              onPressed: () => _update(() => _categoryGuidance = null),
              icon: const Icon(Icons.refresh),
              label: const Text('Published guidance unavailable. Retry'),
            ),
        const SizedBox(height: 22),
        _AdminBalancedGrid(
          desktopWidth: 1060,
          tabletWidth: 650,
          children: [
            for (final category in categories)
              _WasteCategoryCard(
                category: category,
                activeItems: library.published
                    .where((item) => item.category == category.name)
                    .length,
                onViewItems: () => _viewCategoryItems(category),
                onEdit:
                    library.canEdit &&
                        !_savingWaste &&
                        (_wasteDatabase == null || guidance != null)
                    ? () => _wasteDatabase == null
                          ? _editWasteCategory(library, category)
                          : _editPublishedCategory(
                              category,
                              _gameObject(guidance?[category.id]),
                            )
                    : null,
              ),
          ],
        ),
        const SizedBox(height: 18),
        _categoryReferenceTable(categories),
        const SizedBox(height: 16),
        Text(
          'Maze material destinations',
          style: _adminTheme.textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        const Text(
          'Maze sorts eligible specimens by material. Waste Catcher uses the four waste categories above.',
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final key in ['paper', 'organic', 'plastic', 'glass', 'metal'])
              Chip(label: Text(_wasteMaterials[key]!)),
          ],
        ),
      ],
    );
  }

  Future<void> _editPublishedCategory(
    _WasteCategory category,
    _GameJson saved,
  ) async {
    final published = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ArchiveContentEditor(
        client: _wasteDatabase!,
        kind: _ArchiveKind.classification,
        id: category.id,
        title: 'Edit ${category.name} guidance',
        values: {
          'description': category.description,
          'examples': category.examples,
          'preparation': category.preparation,
          if (!saved.containsKey('preparation'))
            '_bundledPreparation': category.preparation,
          ...saved,
        },
      ),
    );
    if (mounted && published == true) {
      _update(() => _categoryGuidance = null);
      _wasteMessage('Category guidance published.');
    }
  }

  Widget _categoryReferenceTable(List<_WasteCategory> categories) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Text(
          'Category Classification Reference',
          style: _adminTheme.textTheme.titleLarge,
        ),
        _featureTable(
          width: 760,
          header: const _WasteCategoryReferenceHeader(),
          rows: [
            for (final category in categories)
              _WasteCategoryReferenceRow(category: category),
          ],
          isEmpty: categories.isEmpty,
        ),
      ],
    );
  }

  void _viewCategoryItems(_WasteCategory category) {
    _update(() {
      _wasteItemCatalog.resetFilters();
      _wasteSearch.clear();
      _wasteItemCatalog.categorySelection = category.name;
      _wasteItemCatalog.appliedCategory = category.name;
    });
    _openAdminSection(_AdminModule.waste);
  }

  Future<void> _editWasteCategory(
    _WasteLibrary library,
    _WasteCategory category,
  ) async {
    var description = category.description;
    var examples = category.examples;
    var preparation = category.preparation;
    var artwork = category.artwork;
    final result = await showDialog<_WasteCategory>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Edit ${category.name} guidance'),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  key: const ValueKey('category-description'),
                  initialValue: description,
                  onChanged: (value) => description = value,
                  minLines: 2,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Category description',
                    alignLabelWithHint: true,
                  ),
                ),
                TextFormField(
                  key: const ValueKey('category-examples'),
                  initialValue: examples,
                  onChanged: (value) => examples = value,
                  minLines: 2,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Accepted examples',
                    alignLabelWithHint: true,
                  ),
                ),
                TextFormField(
                  key: const ValueKey('category-preparation'),
                  initialValue: preparation,
                  onChanged: (value) => preparation = value,
                  minLines: 2,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Handling and preparation',
                    alignLabelWithHint: true,
                  ),
                ),
                TextFormField(
                  initialValue: artwork,
                  onChanged: (value) => artwork = value,
                  decoration: const InputDecoration(
                    labelText: 'Artwork URL or bundled asset path',
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (description.trim().isEmpty ||
                  examples.trim().isEmpty ||
                  preparation.trim().isEmpty) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(
                    content: Text('Complete all guidance fields.'),
                  ),
                );
                return;
              }
              Navigator.pop(
                dialogContext,
                category.copyWith(
                  description: description.trim(),
                  examples: examples.trim(),
                  preparation: preparation.trim(),
                  artwork: artwork.trim(),
                ),
              );
            },
            child: const Text('Save Guidance'),
          ),
        ],
      ),
    );
    if (!mounted || result == null) return;
    if (result.artwork.isNotEmpty && !await _verifyWasteImage(result.artwork)) {
      if (mounted) _wasteMessage('Provide a supported category image.');
      return;
    }
    if (!mounted) return;
    final update = {
      'description': result.description,
      'examples': result.examples,
      'preparation': result.preparation,
      'artwork': result.artwork,
    };
    final saved = await _saveWaste({
      'categories': {category.id: update},
    }, () => library.categories[category.id] = update);
    if (mounted) {
      _wasteMessage(
        saved
            ? 'Category guidance saved.'
            : 'Category guidance could not be saved.',
      );
    }
  }
}

class _CategoryThumbnail extends StatelessWidget {
  const _CategoryThumbnail({required this.category});
  final _WasteCategory category;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 42,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: category.artwork.startsWith('https://')
          ? Image.network(
              category.artwork,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) =>
                  _WasteThumbnail(path: _categoryBundledArt(category.id)),
            )
          : _WasteThumbnail(path: category.artwork),
    ),
  );
}

class _WasteCategoryHeader extends StatelessWidget {
  const _WasteCategoryHeader();

  @override
  Widget build(BuildContext context) => const _AdminSurface(
    raised: true,
    padding: EdgeInsets.all(_adminInset),
    child: _AdminPanelHeading(
      'Official waste categories',
      'Manage educational guidance and artwork for the four categories used by Waste Catcher.',
      icon: Icons.recycling_rounded,
    ),
  );
}

class _WasteCategoryCard extends StatelessWidget {
  const _WasteCategoryCard({
    required this.category,
    required this.activeItems,
    required this.onViewItems,
    required this.onEdit,
  });

  final _WasteCategory category;
  final int activeItems;
  final VoidCallback onViewItems;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    return _AdminSurface(
      raised: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 3,
            decoration: BoxDecoration(
              color: category.color,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(9),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                if (category.artwork.isNotEmpty)
                  _CategoryThumbnail(category: category)
                else
                  Icon(Icons.circle, size: 9, color: category.color),
                const SizedBox(width: 7),
                Expanded(
                  child: _WasteCell(
                    title: category.name,
                    detail: '$activeItems published specimens',
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: _border),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  category.description,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 11),
                const _CategoryLabel(
                  icon: Icons.check_rounded,
                  text: 'Accepted examples',
                  color: _accent,
                ),
                const SizedBox(height: 5),
                _CategoryTextBox(text: category.examples),
                const SizedBox(height: 10),
                const _CategoryLabel(
                  icon: Icons.back_hand_rounded,
                  text: 'Handling and preparation',
                  color: _adminRailSelected,
                ),
                const SizedBox(height: 5),
                _CategoryTextBox(text: category.preparation),
              ],
            ),
          ),
          const Spacer(),
          const Divider(height: 1, color: _border),
          Container(
            color: const Color(0xFFF8FAF8),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            child: Wrap(
              spacing: 10,
              runSpacing: 6,
              children: [
                TextButton(
                  onPressed: onViewItems,
                  child: const Text('View items'),
                ),
                OutlinedButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 12),
                  label: const Text('Edit Guidance'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryLabel extends StatelessWidget {
  const _CategoryLabel({
    required this.icon,
    required this.text,
    required this.color,
  });

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 11, color: color),
      const SizedBox(width: 4),
      Text(
        text,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      ),
    ],
  );
}

class _CategoryTextBox extends StatelessWidget {
  const _CategoryTextBox({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(8),
    decoration: BoxDecoration(
      color: const Color(0xFFF7F9FA),
      border: Border.all(color: _border),
      borderRadius: BorderRadius.circular(4),
    ),
    child: Text(
      text,
      style: const TextStyle(color: _muted, fontSize: 12, height: 1.4),
    ),
  );
}

class _WasteCategoryReferenceHeader extends StatelessWidget {
  const _WasteCategoryReferenceHeader();

  @override
  Widget build(BuildContext context) => Container(
    height: 44,
    padding: EdgeInsets.symmetric(horizontal: 14),
    color: _adminTableHeader,
    child: const Row(
      spacing: 12,
      children: [
        Expanded(flex: 2, child: Text('STREAM', style: _categoryHeaderStyle)),
        Expanded(
          flex: 3,
          child: Text('DESIGNATED HEX COLOR', style: _categoryHeaderStyle),
        ),
        Expanded(
          flex: 4,
          child: Text('PRIMARY OBJECTIVE', style: _categoryHeaderStyle),
        ),
        Expanded(
          flex: 5,
          child: Text('ENVIRONMENTAL IMPACT', style: _categoryHeaderStyle),
        ),
      ],
    ),
  );
}

const _categoryHeaderStyle = TextStyle(
  color: _muted,
  fontSize: 12,
  fontWeight: FontWeight.w700,
  letterSpacing: .35,
);

class _WasteCategoryReferenceRow extends StatelessWidget {
  const _WasteCategoryReferenceRow({required this.category});

  final _WasteCategory category;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 56),
    padding: const EdgeInsets.symmetric(horizontal: 14),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: _border)),
    ),
    child: Row(
      spacing: 12,
      children: [
        Expanded(
          flex: 2,
          child: Text(
            category.name,
            style: TextStyle(
              color: category.color,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Expanded(
          flex: 3,
          child: Text(
            category.hexColor,
            style: TextStyle(color: category.color, fontSize: 13),
          ),
        ),
        Expanded(
          flex: 4,
          child: Text(category.objective, style: const TextStyle(fontSize: 13)),
        ),
        Expanded(
          flex: 5,
          child: Text(category.impact, style: const TextStyle(fontSize: 13)),
        ),
      ],
    ),
  );
}

import 'package:flutter/material.dart';

import '../../models/level_definition.dart';
import '../../models/maze_material.dart';
import '../../theme/game_theme.dart';
import '../models/archive_models.dart';
import '../widgets/archive_widgets.dart';

class SpecimenLibraryScreen extends StatefulWidget {
  const SpecimenLibraryScreen({
    required this.snapshot,
    required this.onInspectSpecimen,
    this.initialFocusSearch = false,
    this.initialStatus = ArchiveStatusFilter.all,
    this.initialCategory,
    super.key,
  });

  final ArchiveSnapshot snapshot;
  final ValueChanged<ArchiveSpecimen> onInspectSpecimen;
  final bool initialFocusSearch;
  final ArchiveStatusFilter initialStatus;
  final WasteClassification? initialCategory;

  @override
  State<SpecimenLibraryScreen> createState() => _SpecimenLibraryScreenState();
}

class _SpecimenLibraryScreenState extends State<SpecimenLibraryScreen> {
  late final TextEditingController _searchController = TextEditingController();
  late final FocusNode _searchFocus = FocusNode();
  late ArchiveStatusFilter _status = widget.initialStatus;
  late WasteClassification? _category = widget.initialCategory;
  MazeMaterial? _material;
  ArchiveSort _sort = ArchiveSort.alphabetical;
  String _query = '';

  static const _suggestions = [
    'Banana peel',
    'Plastic bottle',
    'Newspaper',
    'Aluminum can',
    'Battery',
    'Glass',
    'Cardboard',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialFocusSearch) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _searchFocus.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  List<ArchiveSpecimen> _filtered() {
    final list = widget.snapshot.specimens.where((specimen) {
      if (_category != null && specimen.category != _category) return false;
      if (_material != null && specimen.mazeMaterial != _material) return false;
      switch (_status) {
        case ArchiveStatusFilter.all:
          break;
        case ArchiveStatusFilter.discovered:
          if (!specimen.isDiscovered) return false;
        case ArchiveStatusFilter.undiscovered:
          if (specimen.isDiscovered) return false;
        case ArchiveStatusFilter.mastered:
          if (!specimen.isMastered) return false;
        case ArchiveStatusFilter.bookmarked:
          if (!specimen.isBookmarked) return false;
      }
      return specimen.matchesQuery(_query);
    }).toList();

    switch (_sort) {
      case ArchiveSort.alphabetical:
        list.sort((a, b) => a.name.compareTo(b.name));
      case ArchiveSort.recentlyDiscovered:
        list.sort((a, b) {
          final da = a.stats.lastEncounteredAt;
          final db = b.stats.lastEncounteredAt;
          if (da == null && db == null) return a.name.compareTo(b.name);
          if (da == null) return 1;
          if (db == null) return -1;
          return db.compareTo(da);
        });
      case ArchiveSort.mostMisclassified:
        list.sort((a, b) {
          final cmp = b.stats.incorrect.compareTo(a.stats.incorrect);
          return cmp != 0 ? cmp : a.name.compareTo(b.name);
        });
      case ArchiveSort.masteryProgress:
        list.sort((a, b) {
          final cmp = b.stats
              .masteryProgress(widget.snapshot.policy)
              .compareTo(a.stats.masteryProgress(widget.snapshot.policy));
          return cmp != 0 ? cmp : a.name.compareTo(b.name);
        });
    }
    return list;
  }

  void _clearAll() {
    _searchController.clear();
    setState(() {
      _query = '';
      _category = null;
      _material = null;
      _status = ArchiveStatusFilter.all;
    });
  }

  @override
  Widget build(BuildContext context) {
    final results = _filtered();
    final hasActiveFilters =
        _query.isNotEmpty ||
        _category != null ||
        _material != null ||
        _status != ArchiveStatusFilter.all;

    return Scaffold(
      backgroundColor: GameColors.deep,
      appBar: AppBar(
        backgroundColor: GameColors.deep,
        title: Text('Specimen Library', style: GameType.text(20, weight: 810)),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: TextField(
                key: const ValueKey('archive-search-input'),
                controller: _searchController,
                focusNode: _searchFocus,
                onChanged: (value) => setState(() => _query = value),
                style: GameType.text(14.5),
                decoration: InputDecoration(
                  hintText: 'Search banana, plastic, glass, battery…',
                  hintStyle: GameType.text(14, color: GameColors.muted),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: GameColors.mint,
                  ),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          key: const ValueKey('archive-search-clear'),
                          tooltip: 'Clear search',
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                          icon: const Icon(
                            Icons.close_rounded,
                            color: GameColors.muted,
                          ),
                        ),
                  filled: true,
                  fillColor: GameColors.surface,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: GameColors.edge),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: GameColors.edge),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: GameColors.mint,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ),

            // Quick search suggestions when query is empty
            if (_query.isEmpty)
              SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _suggestions.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (_, index) {
                    final suggestion = _suggestions[index];
                    return ActionChip(
                      label: Text(suggestion, style: GameType.text(12)),
                      backgroundColor: GameColors.surface,
                      side: const BorderSide(color: GameColors.edge),
                      onPressed: () {
                        _searchController.text = suggestion;
                        setState(() => _query = suggestion);
                      },
                    );
                  },
                ),
              ),
            const SizedBox(height: 6),

            // Classification & Status filters
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final status in ArchiveStatusFilter.values) ...[
                    ChoiceChip(
                      key: ValueKey('filter-status-${status.name}'),
                      label: Text(status.label),
                      selected: _status == status,
                      selectedColor: GameColors.edge,
                      backgroundColor: GameColors.surface,
                      onSelected: (_) => setState(() => _status = status),
                    ),
                    const SizedBox(width: 6),
                  ],
                  for (final cat in WasteClassification.values) ...[
                    FilterChip(
                      key: ValueKey('filter-cat-${cat.name}'),
                      label: Text(cat.label),
                      selected: _category == cat,
                      selectedColor: GameColors.edge,
                      backgroundColor: GameColors.surface,
                      onSelected: (selected) => setState(
                        () => _category = selected ? cat : null,
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  for (final mat in MazeMaterial.values) ...[
                    FilterChip(
                      key: ValueKey('filter-mat-${mat.name}'),
                      label: Text(mat.label),
                      selected: _material == mat,
                      selectedColor: GameColors.edge,
                      backgroundColor: GameColors.surface,
                      onSelected: (selected) => setState(
                        () => _material = selected ? mat : null,
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                ],
              ),
            ),

            // Result count & Sort bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${results.length} specimen${results.length == 1 ? '' : 's'}',
                      key: const ValueKey('archive-result-count'),
                      style: GameType.text(
                        13,
                        color: GameColors.muted,
                        weight: 650,
                      ),
                    ),
                  ),
                  if (hasActiveFilters)
                    TextButton(
                      key: const ValueKey('archive-clear-filters'),
                      onPressed: _clearAll,
                      child: const Text('Clear'),
                    ),
                  DropdownButton<ArchiveSort>(
                    key: const ValueKey('archive-sort-dropdown'),
                    value: _sort,
                    dropdownColor: GameColors.surface,
                    underline: const SizedBox.shrink(),
                    style: GameType.text(13, color: GameColors.mint, weight: 700),
                    items: [
                      for (final sort in ArchiveSort.values)
                        DropdownMenuItem(
                          value: sort,
                          child: Text('Sort: ${sort.label}'),
                        ),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _sort = value);
                    },
                  ),
                ],
              ),
            ),

            Expanded(
              child: results.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(16),
                      child: Center(
                        child: ArchiveEmptyState(
                          icon: Icons.search_off_rounded,
                          title: 'No matching specimens',
                          message:
                              'No waste specimens match your current search or active filters.',
                          actionLabel: 'Reset Search & Filters',
                          onAction: _clearAll,
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                      itemCount: results.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, index) {
                        final specimen = results[index];
                        return SpecimenInventoryCard(
                          specimen: specimen,
                          subtitle: specimen.item.recognitionTip ??
                              specimen.item.explanation,
                          onTap: () => widget.onInspectSpecimen(specimen),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

part of '../../main.dart';

class _WasteItem {
  const _WasteItem({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.guidance,
    required this.notes,
    required this.difficulty,
    required this.gameMode,
    required this.level,
    required this.active,
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
  });

  final int id;
  final String name;
  final String description;
  final String category;
  final String guidance;
  final String notes;
  final String difficulty;
  final String gameMode;
  final String level;
  final bool active;
  final IconData icon;
  final Color iconColor;
  final Color iconBackground;

  _WasteItem copyWith({
    String? name,
    String? description,
    String? category,
    String? guidance,
    String? notes,
    String? difficulty,
    String? gameMode,
    String? level,
    bool? active,
  }) {
    return _WasteItem(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      category: category ?? this.category,
      guidance: guidance ?? this.guidance,
      notes: notes ?? this.notes,
      difficulty: difficulty ?? this.difficulty,
      gameMode: gameMode ?? this.gameMode,
      level: level ?? this.level,
      active: active ?? this.active,
      icon: icon,
      iconColor: iconColor,
      iconBackground: iconBackground,
    );
  }
}

class _WasteItemCatalog {
  final List<_WasteItem> items = [
    const _WasteItem(
      id: 1,
      name: 'Fallen dry leaves',
      description: 'Natural yard and garden biomass rich in organic matter.',
      category: 'Biodegradable',
      guidance: 'Gather into compost piles or brown biodegradable sacks for municipal composting.',
      notes: 'Keep free of plastic bags, stones, and litter.',
      difficulty: 'Easy',
      gameMode: 'Waste Catcher',
      level: 'First Sort',
      active: true,
      icon: Icons.eco_rounded,
      iconColor: Color(0xFFD66E38),
      iconBackground: Color(0xFFFFEEE4),
    ),
    const _WasteItem(
      id: 2,
      name: 'Fluorescent light tube',
      description: 'Gas-discharge lamp containing trace mercury.',
      category: 'Special Waste',
      guidance: 'Wrap in protective cardboard or bubble wrap and surrender to a barangay hazardous waste collection.',
      notes: 'Do not break or shatter.',
      difficulty: 'Hard',
      gameMode: 'Eco Quiz',
      level: 'Hazard Awareness',
      active: true,
      icon: Icons.lightbulb_rounded,
      iconColor: Color(0xFFF0B429),
      iconBackground: Color(0xFFFFF0F0),
    ),
    const _WasteItem(
      id: 3,
      name: 'Plastic snack wrapper',
      description: 'Metallized multi-layer film packaging.',
      category: 'Residual',
      guidance:
          'Wipe out food crumbs and dispose in the residual waste receptacle.',
      notes: 'Difficult to recycle mechanically due to mixed plastic-aluminum layers.',
      difficulty: 'Medium',
      gameMode: 'Waste Catcher',
      level: '',
      active: true,
      icon: Icons.label_rounded,
      iconColor: Color(0xFF8A6556),
      iconBackground: Color(0xFFF1F2F4),
    ),
    const _WasteItem(
      id: 4,
      name: 'Glass beverage jar',
      description: 'Durable transparent glass container for beverages.',
      category: 'Recyclable',
      guidance: 'Rinse thoroughly with water, remove the metal lid, and recycle both separately.',
      notes: 'Do not mix with broken window glass or mirrors.',
      difficulty: 'Medium',
      gameMode: 'Waste Match',
      level: 'Community Champion',
      active: true,
      icon: Icons.local_drink_rounded,
      iconColor: Color(0xFF4382E8),
      iconBackground: Color(0xFFEAF1FF),
    ),
    const _WasteItem(
      id: 5,
      name: 'Soiled paper tissue',
      description: 'Contaminated paper fiber used for hygiene.',
      category: 'Residual',
      guidance:
          'Roll up securely and place inside the gray residual waste bin.',
      notes:
          'Cannot be recycled due to biological fluid and oil contamination.',
      difficulty: 'Easy',
      gameMode: 'Waste Catcher',
      level: '',
      active: true,
      icon: Icons.cleaning_services_rounded,
      iconColor: Color(0xFF8A8F99),
      iconBackground: Color(0xFFF1F2F4),
    ),
    const _WasteItem(
      id: 6,
      name: 'Used battery (AA)',
      description: 'Portable chemical power cell containing heavy metals.',
      category: 'Special Waste',
      guidance: 'Wrap terminals with electrical tape and bring to an accredited e-waste collection center.',
      notes: 'Never crush, puncture, incinerate, or throw in regular garbage.',
      difficulty: 'Hard',
      gameMode: 'Eco Quiz',
      level: 'Hazard Awareness',
      active: true,
      icon: Icons.battery_1_bar_rounded,
      iconColor: Color(0xFF75A84A),
      iconBackground: Color(0xFFFFF0F0),
    ),
    const _WasteItem(
      id: 7,
      name: 'Aluminum soda can',
      description: 'Lightweight metal beverage container.',
      category: 'Recyclable',
      guidance: 'Rinse residue with clean water, dry, and place into the blue recycling bin.',
      notes: 'Can be crushed to conserve storage space.',
      difficulty: 'Easy',
      gameMode: 'Waste Match',
      level: 'Community Champion',
      active: true,
      icon: Icons.local_drink_rounded,
      iconColor: Color(0xFF4382E8),
      iconBackground: Color(0xFFEAF1FF),
    ),
    const _WasteItem(
      id: 8,
      name: 'Cardboard box',
      description: 'Corrugated paper packaging used for shipping.',
      category: 'Recyclable',
      guidance: 'Flatten completely, keep dry, and stack neatly into the recyclable container.',
      notes: 'Remove packaging tape. Oily or wet cardboard belongs in residual waste.',
      difficulty: 'Easy',
      gameMode: 'Waste Catcher',
      level: 'Kitchen Helpers',
      active: true,
      icon: Icons.inventory_2_rounded,
      iconColor: Color(0xFFAF784B),
      iconBackground: Color(0xFFFFF3E8),
    ),
    const _WasteItem(
      id: 9,
      name: 'Plastic water bottle',
      description: 'Clear PET (Polyethylene Terephthalate) bottle.',
      category: 'Recyclable',
      guidance: 'Empty any leftover liquid, crush gently, and deposit in the blue recycling bin.',
      notes: 'Must be clean and dry. Remove plastic wrap label if requested locally.',
      difficulty: 'Easy',
      gameMode: 'Waste Catcher',
      level: 'First Sort',
      active: true,
      icon: Icons.water_drop_rounded,
      iconColor: Color(0xFFE790A0),
      iconBackground: Color(0xFFEAF1FF),
    ),
    const _WasteItem(
      id: 10,
      name: 'Banana peel',
      description: 'Organic fruit residue rich in potassium.',
      category: 'Biodegradable',
      guidance: 'Place in the green biodegradable bin or deposit directly into compost.',
      notes: 'Free of stickers and synthetic packaging.',
      difficulty: 'Easy',
      gameMode: 'Waste Catcher',
      level: 'First Sort',
      active: true,
      icon: Icons.eco_rounded,
      iconColor: Color(0xFF62A755),
      iconBackground: Color(0xFFEAF7EB),
    ),
  ];

  String searchInput = '';
  String appliedSearch = '';
  String categorySelection = 'All Categories';
  String appliedCategory = 'All Categories';
  String difficultySelection = 'All Difficulties';
  String appliedDifficulty = 'All Difficulties';
  String statusSelection = 'All Statuses';
  String appliedStatus = 'All Statuses';
  int nextId = 11;
}

extension _WasteItemsPage on _AdminDashboardState {
  Widget _wasteItemsModule() {
    final catalog = _wasteItemCatalog;
    final query = catalog.appliedSearch.trim().toLowerCase();
    final items = catalog.items.where((item) {
      final matchesSearch =
          query.isEmpty ||
          '${item.name} ${item.description} ${item.guidance} ${item.notes}'
              .toLowerCase()
              .contains(query);
      final matchesCategory =
          catalog.appliedCategory == 'All Categories' ||
          item.category == catalog.appliedCategory;
      final matchesDifficulty =
          catalog.appliedDifficulty == 'All Difficulties' ||
          item.difficulty == catalog.appliedDifficulty;
      final matchesStatus =
          catalog.appliedStatus == 'All Statuses' ||
          (catalog.appliedStatus == 'Active' && item.active) ||
          (catalog.appliedStatus == 'Inactive' && !item.active);
      return matchesSearch &&
          matchesCategory &&
          matchesDifficulty &&
          matchesStatus;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _wasteItemsHeader(),
        const SizedBox(height: 20),
        _wasteItemFilters(),
        const SizedBox(height: 16),
        _wasteItemTable(items),
      ],
    );
  }

  Widget _wasteItemsHeader() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final title = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.circle, size: 6, color: _accent),
                SizedBox(width: 6),
                Text(
                  'CORE DATABASE · WASTE ITEM REPOSITORY',
                  style: TextStyle(
                    color: _accent,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .6,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            const Text(
              'Give every waste item an accurate next step.',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            const Text(
              'Central repository of items shared across Waste Catcher, Waste Match, the mobile learning guide, and error reports.',
              style: TextStyle(color: _muted, fontSize: 10),
            ),
          ],
        );
        final addButton = FilledButton.icon(
          onPressed: () => _editWasteItem(),
          icon: const Icon(Icons.add_rounded, size: 15),
          label: const Text('Add Waste Item'),
          style: FilledButton.styleFrom(
            backgroundColor: _accent,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            textStyle: const TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
        );
        return constraints.maxWidth < 650
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [title, const SizedBox(height: 10), addButton],
              )
            : Row(
                children: [
                  Expanded(child: title),
                  addButton,
                ],
              );
      },
    );
  }

  Widget _wasteItemFilters() {
    final catalog = _wasteItemCatalog;
    final search = TextField(
      key: const ValueKey('waste-item-search'),
      onChanged: (value) => catalog.searchInput = value,
      onSubmitted: (_) => _applyWasteItemFilters(),
      decoration: _featureSearchDecoration(
        'Search item name, guidance, or material...',
      ),
    );
    final categories = _FeatureFilterDropdown(
      key: const ValueKey('waste-item-category-filter'),
      value: catalog.categorySelection,
      items: const [
        'All Categories',
        'Biodegradable',
        'Recyclable',
        'Residual',
        'Special Waste',
      ],
      onChanged: (value) => _update(() => catalog.categorySelection = value),
    );
    final difficulties = _FeatureFilterDropdown(
      value: catalog.difficultySelection,
      items: const ['All Difficulties', 'Easy', 'Medium', 'Hard'],
      onChanged: (value) => _update(() => catalog.difficultySelection = value),
    );
    final statuses = _FeatureFilterDropdown(
      value: catalog.statusSelection,
      items: const ['All Statuses', 'Active', 'Inactive'],
      onChanged: (value) => _update(() => catalog.statusSelection = value),
    );
    final filter = _featureFilterButton(_applyWasteItemFilters);

    return _featureFilterPanel(
      LayoutBuilder(
        builder: (context, constraints) => constraints.maxWidth < 1100
            ? Column(
                children: [
                  Row(
                    children: [
                      Expanded(flex: 3, child: search),
                      const SizedBox(width: 7),
                      Expanded(flex: 2, child: categories),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      Expanded(child: difficulties),
                      const SizedBox(width: 7),
                      Expanded(child: statuses),
                      const SizedBox(width: 7),
                      SizedBox(width: 78, child: filter),
                    ],
                  ),
                ],
              )
            : Row(
                children: [
                  Expanded(flex: 4, child: search),
                  const SizedBox(width: 6),
                  Expanded(flex: 3, child: categories),
                  const SizedBox(width: 6),
                  Expanded(flex: 2, child: difficulties),
                  const SizedBox(width: 6),
                  Expanded(flex: 2, child: statuses),
                  const SizedBox(width: 6),
                  SizedBox(width: 78, child: filter),
                ],
              ),
      ),
    );
  }

  Widget _wasteItemTable(List<_WasteItem> items) {
    return _featureTable(
      width: 1260,
      header: const _WasteItemTableHeader(),
      rows: [
        for (final item in items)
          _WasteItemTableRow(
            item: item,
            onEdit: () => _editWasteItem(item),
            onDelete: () => _deleteWasteItem(item),
          ),
      ],
      isEmpty: items.isEmpty,
    );
  }

  void _applyWasteItemFilters() {
    final catalog = _wasteItemCatalog;
    _update(() {
      catalog.appliedSearch = catalog.searchInput;
      catalog.appliedCategory = catalog.categorySelection;
      catalog.appliedDifficulty = catalog.difficultySelection;
      catalog.appliedStatus = catalog.statusSelection;
    });
  }

  Future<void> _editWasteItem([_WasteItem? existing]) async {
    final catalog = _wasteItemCatalog;
    var name = existing?.name ?? '';
    var description = existing?.description ?? '';
    var guidance = existing?.guidance ?? '';
    var notes = existing?.notes ?? '';
    var category = existing?.category ?? 'Recyclable';
    var difficulty = existing?.difficulty ?? 'Easy';
    var gameMode = existing?.gameMode ?? 'Waste Catcher';
    var level = existing?.level ?? '';
    var active = existing?.active ?? true;
    var validationMessage = '';
    final result = await showDialog<_WasteItem>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Add Waste Item' : 'Edit Waste Item'),
          content: SizedBox(
            width: 500,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    key: const ValueKey('waste-item-name'),
                    initialValue: name,
                    onChanged: (value) => name = value,
                    decoration: const InputDecoration(labelText: 'Item name'),
                  ),
                  TextFormField(
                    initialValue: description,
                    onChanged: (value) => description = value,
                    decoration: const InputDecoration(
                      labelText: 'Material description',
                    ),
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: const [
                      DropdownMenuItem(
                        value: 'Biodegradable',
                        child: Text('Biodegradable'),
                      ),
                      DropdownMenuItem(
                        value: 'Recyclable',
                        child: Text('Recyclable'),
                      ),
                      DropdownMenuItem(
                        value: 'Residual',
                        child: Text('Residual'),
                      ),
                      DropdownMenuItem(
                        value: 'Special Waste',
                        child: Text('Special Waste'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => category = value);
                      }
                    },
                  ),
                  TextFormField(
                    initialValue: guidance,
                    onChanged: (value) => guidance = value,
                    minLines: 2,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Proper disposal guidance',
                      alignLabelWithHint: true,
                    ),
                  ),
                  TextFormField(
                    initialValue: notes,
                    onChanged: (value) => notes = value,
                    decoration: const InputDecoration(
                      labelText: 'Condition / contamination notes',
                    ),
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: difficulty,
                    decoration: const InputDecoration(labelText: 'Difficulty'),
                    items: const [
                      DropdownMenuItem(value: 'Easy', child: Text('Easy')),
                      DropdownMenuItem(value: 'Medium', child: Text('Medium')),
                      DropdownMenuItem(value: 'Hard', child: Text('Hard')),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => difficulty = value);
                      }
                    },
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: gameMode,
                    decoration: const InputDecoration(
                      labelText: 'Assigned game mode',
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'Waste Catcher',
                        child: Text('Waste Catcher'),
                      ),
                      DropdownMenuItem(
                        value: 'Waste Match',
                        child: Text('Waste Match'),
                      ),
                      DropdownMenuItem(
                        value: 'Eco Quiz',
                        child: Text('Eco Quiz'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => gameMode = value);
                      }
                    },
                  ),
                  TextFormField(
                    initialValue: level,
                    onChanged: (value) => level = value,
                    decoration: const InputDecoration(
                      labelText: 'Assigned level (optional)',
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: active,
                    title: const Text(
                      'Active in the game catalog',
                      style: TextStyle(fontSize: 12),
                    ),
                    onChanged: (value) => setDialogState(() => active = value),
                  ),
                  if (validationMessage.isNotEmpty)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        validationMessage,
                        style: const TextStyle(
                          color: Color(0xFFB3261E),
                          fontSize: 12,
                        ),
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
                if (name.trim().isEmpty ||
                    description.trim().isEmpty ||
                    guidance.trim().isEmpty) {
                  setDialogState(
                    () => validationMessage = 'Enter an item name, description, and disposal guidance.',
                  );
                  return;
                }
                Navigator.pop(
                  dialogContext,
                  _WasteItem(
                    id: existing?.id ?? catalog.nextId,
                    name: name.trim(),
                    description: description.trim(),
                    category: category,
                    guidance: guidance.trim(),
                    notes: notes.trim(),
                    difficulty: difficulty,
                    gameMode: gameMode,
                    level: level.trim(),
                    active: active,
                    icon: existing?.icon ?? Icons.recycling_rounded,
                    iconColor: existing?.iconColor ?? _accent,
                    iconBackground:
                        existing?.iconBackground ?? const Color(0xFFE7F4E9),
                  ),
                );
              },
              child: Text(existing == null ? 'Add Item' : 'Save Changes'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || result == null) return;
    if (existing == null) {
      _update(() {
        catalog.items.add(result);
        catalog.nextId++;
      });
    } else {
      final index = catalog.items.indexWhere((item) => item.id == existing.id);
      if (index == -1) return;
      _update(() => catalog.items[index] = result);
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${result.name} saved to the item catalog.')),
    );
  }

  Future<void> _deleteWasteItem(_WasteItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete waste item?'),
        content: Text('Remove "${item.name}" from the item catalog?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFB3261E),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    _update(
      () => _wasteItemCatalog.items.removeWhere(
        (candidate) => candidate.id == item.id,
      ),
    );
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('${item.name} deleted.')));
  }
}

class _WasteItemTableHeader extends StatelessWidget {
  const _WasteItemTableHeader();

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
          SizedBox(width: 195, child: Text('ITEM', style: style)),
          SizedBox(width: 120, child: Text('WASTE CATEGORY', style: style)),
          SizedBox(
            width: 210,
            child: Text('PROPER DISPOSAL GUIDANCE', style: style),
          ),
          SizedBox(
            width: 185,
            child: Text('CONDITION / CONTAMINATION NOTES', style: style),
          ),
          SizedBox(width: 75, child: Text('DIFFICULTY', style: style)),
          SizedBox(
            width: 115,
            child: Text('ASSIGNED MODE / LEVEL', style: style),
          ),
          SizedBox(width: 90, child: Text('STATUS', style: style)),
          SizedBox(width: 75, child: Text('ACTIONS', style: style)),
        ],
      ),
    );
  }
}

class _WasteItemTableRow extends StatelessWidget {
  const _WasteItemTableRow({
    required this.item,
    required this.onEdit,
    required this.onDelete,
  });

  final _WasteItem item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final categoryColor = switch (item.category) {
      'Biodegradable' => const Color(0xFF21894F),
      'Recyclable' => const Color(0xFF4382E8),
      'Special Waste' => const Color(0xFFE45D62),
      _ => const Color(0xFF7B8794),
    };
    return Container(
      height: 78,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: _border)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 195,
            child: Row(
              children: [
                Container(
                  width: 29,
                  height: 29,
                  decoration: BoxDecoration(
                    color: item.iconBackground,
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(color: _border),
                  ),
                  child: Icon(item.icon, size: 15, color: item.iconColor),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        item.description,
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
            width: 120,
            child: Align(
              alignment: Alignment.centerLeft,
              child: _FeatureStatusPill(
                label: item.category,
                color: categoryColor,
              ),
            ),
          ),
          SizedBox(
            width: 210,
            child: Text(
              item.guidance,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, height: 1.25),
            ),
          ),
          SizedBox(
            width: 185,
            child: Text(
              item.notes.isEmpty ? '—' : item.notes,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: _muted,
                fontSize: 12,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
          SizedBox(
            width: 75,
            child: Text(item.difficulty, style: const TextStyle(fontSize: 13)),
          ),
          SizedBox(
            width: 115,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.gameMode,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (item.level.isNotEmpty)
                  Text(
                    item.level,
                    style: const TextStyle(color: _muted, fontSize: 12),
                  ),
              ],
            ),
          ),
          SizedBox(
            width: 90,
            child: _FeatureStatusPill(
              label: item.active ? 'Active' : 'Inactive',
              color: item.active ? _accent : _muted,
            ),
          ),
          SizedBox(
            width: 75,
            child: Row(
              children: [
                _FeatureActionButton(
                  tooltip: 'Edit ${item.name}',
                  icon: Icons.edit_outlined,
                  onPressed: onEdit,
                ),
                _FeatureActionButton(
                  tooltip: 'Delete ${item.name}',
                  icon: Icons.delete_outline_rounded,
                  color: const Color(0xFFE34D59),
                  onPressed: onDelete,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

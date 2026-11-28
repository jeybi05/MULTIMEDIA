part of '../../main.dart';

class _Level {
  const _Level({
    required this.stage,
    required this.title,
    required this.description,
    required this.gameMode,
    required this.difficulty,
    required this.challengeCount,
    required this.unlockPoints,
    required this.status,
  });

  final String stage;
  final String title;
  final String description;
  final String gameMode;
  final String difficulty;
  final int challengeCount;
  final int? unlockPoints;
  final String status;
}

extension _LevelManagementPage on _AdminDashboardState {
  Widget _levelManagementModule(bool compact) {
    final query = _levelQuery.trim().toLowerCase();
    final levels = _levels.where((level) {
      final matchesQuery =
          query.isEmpty ||
          '${level.title} ${level.description}'.toLowerCase().contains(query);
      final matchesGameMode =
          _levelGameModeFilter == 'All Game Modes' ||
          level.gameMode == _levelGameModeFilter;
      final matchesDifficulty =
          _levelDifficultyFilter == 'All Difficulties' ||
          level.difficulty == _levelDifficultyFilter;
      final matchesStatus =
          _levelStatusFilter == 'All Statuses' ||
          level.status == _levelStatusFilter;
      return matchesQuery &&
          matchesGameMode &&
          matchesDifficulty &&
          matchesStatus;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _levelManagementHeader(compact),
        const SizedBox(height: 22),
        _levelFilterBar(),
        const SizedBox(height: 18),
        _levelTable(levels),
      ],
    );
  }

  Widget _levelManagementHeader(bool compact) {
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.circle, size: 6, color: _accent),
            SizedBox(width: 6),
            Text(
              'CONTENT · LEVEL PROGRESSION',
              style: TextStyle(
                color: _accent,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: .6,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          'Build a steady learning climb.',
          style: TextStyle(fontSize: 25, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 5),
        const Text(
          'Sequence game challenges so students progress smoothly from basic item recognition to confident waste disposal decisions.',
          style: TextStyle(color: _muted, fontSize: 11),
        ),
      ],
    );
    final addButton = FilledButton.icon(
      onPressed: () => _editLevel(),
      icon: const Icon(Icons.add_rounded, size: 15),
      label: const Text('Add New Level'),
      style: FilledButton.styleFrom(
        backgroundColor: _accent,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
        textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) => constraints.maxWidth < 650
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [heading, const SizedBox(height: 12), addButton],
            )
          : Row(
              children: [
                Expanded(child: heading),
                if (!compact || constraints.maxWidth > 420) addButton,
              ],
            ),
    );
  }

  Widget _levelFilterBar() {
    final search = TextField(
      key: const ValueKey('level-search'),
      onChanged: (value) => _levelQueryInput = value,
      onSubmitted: (_) => _applyLevelFilters(),
      decoration: InputDecoration(
        hintText: 'Search level name or description...',
        hintStyle: const TextStyle(fontSize: 10, color: _muted),
        prefixIcon: const Icon(Icons.search_rounded, size: 16),
        prefixIconConstraints: const BoxConstraints(minWidth: 32),
        contentPadding: const EdgeInsets.symmetric(vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: _border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: _border),
        ),
      ),
    );
    final gameModes = _LevelFilterDropdown(
      key: const ValueKey('level-mode-filter'),
      value: _levelGameModeSelection,
      items: const [
        'All Game Modes',
        'Waste Catcher',
        'Eco Quiz',
        'Waste Match',
      ],
      onChanged: (value) => _update(() => _levelGameModeSelection = value),
    );
    final difficulties = _LevelFilterDropdown(
      key: const ValueKey('level-difficulty-filter'),
      value: _levelDifficultySelection,
      items: const ['All Difficulties', 'Easy', 'Medium', 'Hard'],
      onChanged: (value) => _update(() => _levelDifficultySelection = value),
    );
    final statuses = _LevelFilterDropdown(
      key: const ValueKey('level-status-filter'),
      value: _levelStatusSelection,
      items: const ['All Statuses', 'Published', 'Archived'],
      onChanged: (value) => _update(() => _levelStatusSelection = value),
    );
    final filterButton = FilledButton(
      onPressed: _applyLevelFilters,
      style: FilledButton.styleFrom(
        backgroundColor: _accent,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 11),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      ),
      child: const Text(
        'Filter',
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
      ),
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: _surface,
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(10),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080D3B20),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => constraints.maxWidth < 1000
            ? Column(
                children: [
                  Row(
                    children: [
                      Expanded(flex: 3, child: search),
                      const SizedBox(width: 7),
                      Expanded(flex: 2, child: gameModes),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      Expanded(child: difficulties),
                      const SizedBox(width: 7),
                      Expanded(child: statuses),
                      const SizedBox(width: 7),
                      SizedBox(width: 92, child: filterButton),
                    ],
                  ),
                ],
              )
            : Row(
                children: [
                  Expanded(flex: 4, child: search),
                  const SizedBox(width: 7),
                  Expanded(flex: 3, child: gameModes),
                  const SizedBox(width: 7),
                  Expanded(flex: 2, child: difficulties),
                  const SizedBox(width: 7),
                  Expanded(flex: 2, child: statuses),
                  const SizedBox(width: 7),
                  SizedBox(width: 92, child: filterButton),
                ],
              ),
      ),
    );
  }

  Widget _levelTable(List<_Level> levels) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: _surface,
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(10),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080D3B20),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: 1250,
            child: Column(
              children: [
                const _LevelTableHeader(),
                for (final level in levels)
                  _LevelTableRow(
                    level: level,
                    onEdit: () => _editLevel(level),
                    onDelete: () => _deleteLevel(level),
                  ),
                if (levels.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No levels match the selected filters.',
                      style: TextStyle(color: _muted, fontSize: 12),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _applyLevelFilters() {
    _update(() {
      _levelQuery = _levelQueryInput;
      _levelGameModeFilter = _levelGameModeSelection;
      _levelDifficultyFilter = _levelDifficultySelection;
      _levelStatusFilter = _levelStatusSelection;
    });
  }

  String _nextLevelStage() {
    var highest = 0;
    for (final level in _levels) {
      final value = int.tryParse(level.stage.replaceAll('Level ', ''));
      if (value != null && value > highest) highest = value;
    }
    return 'Level ${(highest + 1).toString().padLeft(2, '0')}';
  }

  Future<void> _editLevel([_Level? existing]) async {
    var title = existing?.title ?? '';
    var description = existing?.description ?? '';
    var challenges = '${existing?.challengeCount ?? 8}';
    var unlockPoints = '${existing?.unlockPoints ?? 600}';
    var gameMode = existing?.gameMode ?? 'Waste Catcher';
    var difficulty = existing?.difficulty ?? 'Easy';
    var status = existing?.status ?? 'Published';
    var startsUnlocked = existing?.unlockPoints == null;
    var validationMessage = '';

    final result = await showDialog<_Level>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Add New Level' : 'Edit Level'),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    key: const ValueKey('level-title'),
                    initialValue: title,
                    onChanged: (value) => title = value,
                    decoration: const InputDecoration(labelText: 'Level title'),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    key: const ValueKey('level-description'),
                    initialValue: description,
                    onChanged: (value) => description = value,
                    minLines: 2,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: gameMode,
                    decoration: const InputDecoration(labelText: 'Game mode'),
                    items: const [
                      DropdownMenuItem(
                        value: 'Waste Catcher',
                        child: Text('Waste Catcher'),
                      ),
                      DropdownMenuItem(
                        value: 'Eco Quiz',
                        child: Text('Eco Quiz'),
                      ),
                      DropdownMenuItem(
                        value: 'Waste Match',
                        child: Text('Waste Match'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => gameMode = value);
                      }
                    },
                  ),
                  const SizedBox(height: 8),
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
                  const SizedBox(height: 8),
                  TextFormField(
                    key: const ValueKey('level-challenges'),
                    initialValue: challenges,
                    onChanged: (value) => challenges = value,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Challenges (items / cards)',
                    ),
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: startsUnlocked,
                    title: const Text(
                      'Available without a score requirement',
                      style: TextStyle(fontSize: 12),
                    ),
                    onChanged: (value) =>
                        setDialogState(() => startsUnlocked = value ?? false),
                  ),
                  if (!startsUnlocked)
                    TextFormField(
                      initialValue: unlockPoints,
                      onChanged: (value) => unlockPoints = value,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Unlock score requirement',
                        suffixText: 'pts',
                      ),
                    ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: status,
                    decoration: const InputDecoration(labelText: 'Status'),
                    items: const [
                      DropdownMenuItem(
                        value: 'Published',
                        child: Text('Published'),
                      ),
                      DropdownMenuItem(
                        value: 'Archived',
                        child: Text('Archived'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => status = value);
                      }
                    },
                  ),
                  if (validationMessage.isNotEmpty) ...[
                    const SizedBox(height: 8),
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
                final challengeCount = int.tryParse(challenges);
                final requiredScore = startsUnlocked
                    ? null
                    : int.tryParse(unlockPoints);
                if (title.trim().isEmpty ||
                    description.trim().isEmpty ||
                    challengeCount == null ||
                    challengeCount <= 0 ||
                    (!startsUnlocked &&
                        (requiredScore == null || requiredScore <= 0))) {
                  setDialogState(
                    () => validationMessage = 'Enter a title, description, and valid positive counts.',
                  );
                  return;
                }
                Navigator.pop(
                  dialogContext,
                  _Level(
                    stage: existing?.stage ?? _nextLevelStage(),
                    title: title.trim(),
                    description: description.trim(),
                    gameMode: gameMode,
                    difficulty: difficulty,
                    challengeCount: challengeCount,
                    unlockPoints: requiredScore,
                    status: status,
                  ),
                );
              },
              child: Text(existing == null ? 'Create Level' : 'Save Changes'),
            ),
          ],
        ),
      ),
    );

    if (!mounted || result == null) return;

    if (existing == null) {
      _update(() => _levels.add(result));
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('${result.title} added.')));
      return;
    }

    final index = _levels.indexWhere((level) => level.stage == existing.stage);
    if (index == -1) return;
    _update(() => _levels[index] = result);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('${result.title} updated.')));
  }

  Future<void> _deleteLevel(_Level level) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete level?'),
        content: Text('This will remove "${level.title}" from the level list.'),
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
      () => _levels.removeWhere((candidate) => candidate.stage == level.stage),
    );
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('${level.title} deleted.')));
  }
}

class _LevelFilterDropdown extends StatelessWidget {
  const _LevelFilterDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String value;
  final List<String> items;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(4),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          style: const TextStyle(color: Color(0xFF526159), fontSize: 10),
          items: [
            for (final item in items)
              DropdownMenuItem(value: item, child: Text(item)),
          ],
          onChanged: (selected) {
            if (selected != null) onChanged(selected);
          },
        ),
      ),
    );
  }
}

class _LevelTableHeader extends StatelessWidget {
  const _LevelTableHeader();

  @override
  Widget build(BuildContext context) {
    const textStyle = TextStyle(
      color: _muted,
      fontSize: 12,
      fontWeight: FontWeight.w700,
      letterSpacing: .4,
    );
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: const BoxDecoration(
        color: Color(0xFFF7F9F7),
        border: Border(bottom: BorderSide(color: _border)),
      ),
      child: const Row(
        children: [
          SizedBox(width: 88, child: Text('STAGE', style: textStyle)),
          SizedBox(width: 490, child: Text('LEVEL TITLE', style: textStyle)),
          SizedBox(width: 110, child: Text('GAME MODE', style: textStyle)),
          SizedBox(width: 92, child: Text('DIFFICULTY', style: textStyle)),
          SizedBox(width: 120, child: Text('CHALLENGES', style: textStyle)),
          SizedBox(
            width: 140,
            child: Text('UNLOCK REQUIREMENT', style: textStyle),
          ),
          SizedBox(width: 110, child: Text('STATUS', style: textStyle)),
          SizedBox(width: 70, child: Text('ACTIONS', style: textStyle)),
        ],
      ),
    );
  }
}

class _LevelTableRow extends StatelessWidget {
  const _LevelTableRow({
    required this.level,
    required this.onEdit,
    required this.onDelete,
  });

  final _Level level;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final modeColor = switch (level.gameMode) {
      'Waste Catcher' => const Color(0xFF21894F),
      'Eco Quiz' => const Color(0xFF4382E8),
      _ => const Color(0xFFF39A20),
    };
    final archived = level.status == 'Archived';
    return Container(
      height: 70,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: _border)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 88,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F9FA),
                border: Border.all(color: _border),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                level.stage,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          SizedBox(
            width: 490,
            child: Padding(
              padding: const EdgeInsets.only(left: 14, right: 12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    level.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    level.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _muted, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(
            width: 110,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                decoration: BoxDecoration(
                  color: modeColor.withValues(alpha: .1),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  level.gameMode,
                  style: TextStyle(
                    color: modeColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 92,
            child: Text(level.difficulty, style: const TextStyle(fontSize: 13)),
          ),
          SizedBox(
            width: 120,
            child: Text(
              '${level.challengeCount} items / cards',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ),
          SizedBox(
            width: 140,
            child: Row(
              children: [
                Icon(
                  level.unlockPoints == null
                      ? Icons.lock_open_rounded
                      : Icons.lock_rounded,
                  size: 11,
                  color: level.unlockPoints == null
                      ? _accent
                      : const Color(0xFFE0A800),
                ),
                const SizedBox(width: 5),
                Text(
                  level.unlockPoints == null
                      ? 'Unlocked'
                      : '${level.unlockPoints} pts',
                  style: TextStyle(
                    color: level.unlockPoints == null ? _accent : _muted,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 110,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: archived
                      ? const Color(0xFFFFE9E9)
                      : const Color(0xFFE7F4E9),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  level.status,
                  style: TextStyle(
                    color: archived ? const Color(0xFFD94B54) : _accent,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 70,
            child: Row(
              children: [
                _LevelActionButton(
                  tooltip: 'Edit ${level.title}',
                  icon: Icons.edit_outlined,
                  onPressed: onEdit,
                ),
                _LevelActionButton(
                  tooltip: 'Delete ${level.title}',
                  icon: Icons.delete_outline_rounded,
                  color: const Color(0xFFD94B54),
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

class _LevelActionButton extends StatelessWidget {
  const _LevelActionButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.color = _muted,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 27,
      height: 27,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        padding: EdgeInsets.zero,
        iconSize: 13,
        color: color,
        visualDensity: VisualDensity.compact,
        style: IconButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(3),
            side: BorderSide(color: color.withValues(alpha: .5)),
          ),
        ),
        icon: Icon(icon),
      ),
    );
  }
}

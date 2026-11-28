part of '../../main.dart';

class _Player {
  const _Player({
    required this.id,
    required this.name,
    required this.username,
    required this.email,
    required this.registered,
    required this.gamesPlayed,
    required this.bestScore,
    required this.streakDays,
    required this.isActive,
  });

  final String id;
  final String name;
  final String username;
  final String email;
  final String registered;
  final int gamesPlayed;
  final int bestScore;
  final int streakDays;
  final bool isActive;

  String get status => isActive ? 'Active' : 'Inactive';

  _Player copyWith({
    String? name,
    String? username,
    String? email,
    bool? isActive,
  }) {
    return _Player(
      id: id,
      name: name ?? this.name,
      username: username ?? this.username,
      email: email ?? this.email,
      registered: registered,
      gamesPlayed: gamesPlayed,
      bestScore: bestScore,
      streakDays: streakDays,
      isActive: isActive ?? this.isActive,
    );
  }
}

extension _PlayerManagementPage on _AdminDashboardState {
  Widget _playerManagementPage(bool compact) {
    final query = _playerQuery.trim().toLowerCase();
    final players = _players.where((player) {
      final matchesQuery =
          query.isEmpty ||
          '${player.name} ${player.username} ${player.email} ${player.id}'
              .toLowerCase()
              .contains(query);
      final matchesStatus =
          _playerStatusFilter == 'All Statuses' ||
          player.status == _playerStatusFilter;
      return matchesQuery && matchesStatus;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _playerPageHeader(compact),
        const SizedBox(height: 22),
        _playerFilterBar(),
        const SizedBox(height: 18),
        _playerTable(players),
      ],
    );
  }

  Widget _playerPageHeader(bool compact) {
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.circle, size: 6, color: _accent),
            SizedBox(width: 6),
            Text(
              'PEOPLE · PLAYER MANAGEMENT',
              style: TextStyle(
                color: _accent,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: .7,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          'Know who is learning.',
          style: TextStyle(fontSize: 25, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 5),
        const Text(
          'Monitor student participation, review game histories, and celebrate sorting milestones.',
          style: TextStyle(color: _muted, fontSize: 11),
        ),
      ],
    );
    final export = OutlinedButton.icon(
      onPressed: _exportPlayersCsv,
      icon: const Icon(Icons.file_download_outlined, size: 15),
      label: const Text('Export CSV'),
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF53665B),
        side: const BorderSide(color: _border),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
        textStyle: const TextStyle(fontSize: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) => constraints.maxWidth < 650
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [heading, const SizedBox(height: 12), export],
            )
          : Row(
              children: [
                Expanded(child: heading),
                if (!compact || constraints.maxWidth > 420) export,
              ],
            ),
    );
  }

  Widget _playerFilterBar() {
    final search = TextField(
      key: const ValueKey('player-search'),
      onChanged: (value) => _playerQueryInput = value,
      onSubmitted: (_) => _applyPlayerFilters(),
      decoration: InputDecoration(
        hintText: 'Search by player name, username, or ID...',
        hintStyle: const TextStyle(fontSize: 11, color: _muted),
        prefixIcon: const Icon(Icons.search_rounded, size: 17),
        prefixIconConstraints: const BoxConstraints(minWidth: 34),
        contentPadding: const EdgeInsets.symmetric(vertical: 11),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(5),
          borderSide: const BorderSide(color: _border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(5),
          borderSide: const BorderSide(color: _border),
        ),
      ),
    );
    final status = Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(5),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          key: const ValueKey('player-status-filter'),
          value: _playerStatusSelection,
          isExpanded: true,
          items: const [
            DropdownMenuItem(
              value: 'All Statuses',
              child: Text('All Statuses', style: TextStyle(fontSize: 11)),
            ),
            DropdownMenuItem(
              value: 'Active',
              child: Text('Active', style: TextStyle(fontSize: 11)),
            ),
            DropdownMenuItem(
              value: 'Inactive',
              child: Text('Inactive', style: TextStyle(fontSize: 11)),
            ),
          ],
          onChanged: (value) {
            if (value != null) {
              _update(() => _playerStatusSelection = value);
            }
          },
        ),
      ),
    );
    final filterButton = FilledButton(
      onPressed: _applyPlayerFilters,
      style: FilledButton.styleFrom(
        backgroundColor: _accent,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      child: const Text(
        'Filter',
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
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
        builder: (context, constraints) => constraints.maxWidth < 650
            ? Column(
                children: [
                  search,
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: status),
                      const SizedBox(width: 8),
                      Expanded(child: filterButton),
                    ],
                  ),
                ],
              )
            : Row(
                children: [
                  Expanded(flex: 5, child: search),
                  const SizedBox(width: 8),
                  Expanded(flex: 3, child: status),
                  const SizedBox(width: 8),
                  Expanded(flex: 2, child: filterButton),
                ],
              ),
      ),
    );
  }

  Widget _playerTable(List<_Player> players) {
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
            width: 1145,
            child: Column(
              children: [
                const _PlayerTableHeader(),
                for (final player in players)
                  _PlayerTableRow(
                    player: player,
                    onView: () => _viewPlayer(player),
                    onEdit: () => _editPlayer(player),
                    onToggleStatus: () => _togglePlayerStatus(player),
                  ),
                if (players.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No players match the selected filters.',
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

  void _applyPlayerFilters() {
    _update(() {
      _playerQuery = _playerQueryInput;
      _playerStatusFilter = _playerStatusSelection;
    });
  }

  Future<void> _exportPlayersCsv() async {
    String csvValue(String value) => '"${value.replaceAll('"', '""')}"';
    final rows = [
      [
        'Player',
        'Player ID',
        'Username',
        'Email',
        'Registered',
        'Games Played',
        'Best Score',
        'Streak',
        'Status',
      ],
      for (final player in _players)
        [
          player.name,
          player.id,
          player.username,
          player.email,
          player.registered,
          '${player.gamesPlayed}',
          '${player.bestScore}',
          '${player.streakDays} days',
          player.status,
        ],
    ];
    final csv = rows.map((row) => row.map(csvValue).join(',')).join('\r\n');
    await Clipboard.setData(ClipboardData(text: csv));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Player CSV copied to clipboard.')),
    );
  }

  Future<void> _viewPlayer(_Player player) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(player.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _PlayerDetailLine(label: 'Player ID', value: player.id),
            _PlayerDetailLine(label: 'Username', value: player.username),
            _PlayerDetailLine(label: 'Email', value: player.email),
            _PlayerDetailLine(label: 'Registered', value: player.registered),
            _PlayerDetailLine(
              label: 'Games played',
              value: '${player.gamesPlayed}',
            ),
            _PlayerDetailLine(
              label: 'Best score',
              value: player.bestScore.toString(),
            ),
            _PlayerDetailLine(
              label: 'Current streak',
              value: '${player.streakDays} days',
            ),
            _PlayerDetailLine(label: 'Status', value: player.status),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _editPlayer(_Player player) async {
    final name = TextEditingController(text: player.name);
    final username = TextEditingController(text: player.username);
    final email = TextEditingController(text: player.email);
    var validationMessage = '';
    final updatedPlayer = await showDialog<_Player>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Edit player'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Player name'),
                ),
                TextField(
                  controller: username,
                  decoration: const InputDecoration(labelText: 'Username'),
                ),
                TextField(
                  controller: email,
                  decoration: const InputDecoration(labelText: 'Email'),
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
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (name.text.trim().isEmpty ||
                    username.text.trim().isEmpty ||
                    email.text.trim().isEmpty) {
                  setDialogState(
                    () => validationMessage = 'Complete all fields to save.',
                  );
                  return;
                }
                Navigator.pop(
                  dialogContext,
                  player.copyWith(
                    name: name.text.trim(),
                    username: username.text.trim(),
                    email: email.text.trim(),
                  ),
                );
              },
              child: const Text('Save changes'),
            ),
          ],
        ),
      ),
    );
    name.dispose();
    username.dispose();
    email.dispose();

    if (!mounted || updatedPlayer == null) return;
    final index = _players.indexWhere((candidate) => candidate.id == player.id);
    if (index == -1) return;
    _update(() => _players[index] = updatedPlayer);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('${updatedPlayer.name} updated.')));
  }

  void _togglePlayerStatus(_Player player) {
    final index = _players.indexWhere((candidate) => candidate.id == player.id);
    if (index == -1) return;
    final updatedPlayer = player.copyWith(isActive: !player.isActive);
    _update(() => _players[index] = updatedPlayer);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${player.name} is now ${updatedPlayer.status.toLowerCase()}.',
        ),
      ),
    );
  }
}

class _PlayerTableHeader extends StatelessWidget {
  const _PlayerTableHeader();

  @override
  Widget build(BuildContext context) {
    const textStyle = TextStyle(
      color: _muted,
      fontSize: 12,
      fontWeight: FontWeight.w700,
      letterSpacing: .5,
    );
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 15),
      decoration: const BoxDecoration(
        color: Color(0xFFF7F9F7),
        border: Border(bottom: BorderSide(color: _border)),
      ),
      child: const Row(
        children: [
          SizedBox(width: 290, child: Text('PLAYER', style: textStyle)),
          SizedBox(width: 120, child: Text('PLAYER ID', style: textStyle)),
          SizedBox(width: 130, child: Text('REGISTERED', style: textStyle)),
          SizedBox(width: 125, child: Text('GAMES PLAYED', style: textStyle)),
          SizedBox(width: 125, child: Text('BEST SCORE', style: textStyle)),
          SizedBox(width: 105, child: Text('STREAK', style: textStyle)),
          SizedBox(width: 120, child: Text('STATUS', style: textStyle)),
          SizedBox(width: 100, child: Text('ACTIONS', style: textStyle)),
        ],
      ),
    );
  }
}

class _PlayerTableRow extends StatelessWidget {
  const _PlayerTableRow({
    required this.player,
    required this.onView,
    required this.onEdit,
    required this.onToggleStatus,
  });

  final _Player player;
  final VoidCallback onView;
  final VoidCallback onEdit;
  final VoidCallback onToggleStatus;

  @override
  Widget build(BuildContext context) {
    final initials = player.name
        .split(' ')
        .map((part) => part[0])
        .take(2)
        .join()
        .toUpperCase();
    final statusColor = player.isActive
        ? const Color(0xFF21894F)
        : const Color(0xFF718078);
    return Container(
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: 15),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: _border)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 290,
            child: Row(
              children: [
                CircleAvatar(
                  radius: 17,
                  backgroundColor: _accent,
                  child: Text(
                    initials,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        player.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${player.username} · ${player.email}',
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
            child: Text(player.id, style: const TextStyle(fontSize: 13)),
          ),
          SizedBox(
            width: 130,
            child: Text(
              player.registered,
              style: const TextStyle(fontSize: 13),
            ),
          ),
          SizedBox(
            width: 125,
            child: Text(
              '${player.gamesPlayed}',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ),
          SizedBox(
            width: 125,
            child: Text(
              player.bestScore.toString(),
              style: const TextStyle(
                color: _accent,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          SizedBox(
            width: 105,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3CC),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  '${player.streakDays}d',
                  style: const TextStyle(
                    color: Color(0xFF886A13),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 120,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: player.isActive
                      ? const Color(0xFFE7F4E9)
                      : const Color(0xFFF0F2F1),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  player.status,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 100,
            child: Row(
              children: [
                _PlayerActionButton(
                  tooltip: 'View ${player.name}',
                  icon: Icons.visibility_outlined,
                  onPressed: onView,
                ),
                _PlayerActionButton(
                  tooltip: 'Edit ${player.name}',
                  icon: Icons.edit_outlined,
                  onPressed: onEdit,
                ),
                _PlayerActionButton(
                  tooltip:
                      '${player.isActive ? 'Deactivate' : 'Activate'} ${player.name}',
                  icon: Icons.power_settings_new_rounded,
                  color: player.isActive ? _accent : _muted,
                  onPressed: onToggleStatus,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PlayerActionButton extends StatelessWidget {
  const _PlayerActionButton({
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
      width: 30,
      height: 30,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        padding: EdgeInsets.zero,
        iconSize: 16,
        color: color,
        visualDensity: VisualDensity.compact,
        style: IconButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(3),
            side: const BorderSide(color: Color(0xFF9AA7A0)),
          ),
        ),
        icon: Icon(icon),
      ),
    );
  }
}

class _PlayerDetailLine extends StatelessWidget {
  const _PlayerDetailLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(color: _muted, fontSize: 12),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

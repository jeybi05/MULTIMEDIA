part of '../../main.dart';

class _GameMode {
  const _GameMode({
    required this.name,
    required this.description,
    required this.icon,
    required this.color,
    required this.iconBackground,
    required this.lives,
    required this.seconds,
    required this.correctPoints,
    required this.penaltyPoints,
    required this.plays,
    required this.averageScore,
    required this.accuracy,
    this.enabled = true,
  });

  final String name;
  final String description;
  final IconData icon;
  final Color color;
  final Color iconBackground;
  final int lives;
  final int seconds;
  final int correctPoints;
  final int penaltyPoints;
  final int plays;
  final int averageScore;
  final int accuracy;
  final bool enabled;

  _GameMode copyWith({
    int? lives,
    int? seconds,
    int? correctPoints,
    int? penaltyPoints,
    bool? enabled,
  }) {
    return _GameMode(
      name: name,
      description: description,
      icon: icon,
      color: color,
      iconBackground: iconBackground,
      lives: lives ?? this.lives,
      seconds: seconds ?? this.seconds,
      correctPoints: correctPoints ?? this.correctPoints,
      penaltyPoints: penaltyPoints ?? this.penaltyPoints,
      plays: plays,
      averageScore: averageScore,
      accuracy: accuracy,
      enabled: enabled ?? this.enabled,
    );
  }
}

extension _GameModeManagementPage on _AdminDashboardState {
  Widget _gameModeManagementPage({String? mode}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _gameModeHeader(),
        const SizedBox(height: 22),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 1100
                ? 3
                : constraints.maxWidth >= 700
                ? 2
                : 1;
            const spacing = 14.0;
            final cardWidth =
                (constraints.maxWidth - spacing * (columns - 1)) / columns;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                for (var index = 0; index < _gameModes.length; index++)
                  if (mode == null || _gameModes[index].name == mode)
                    SizedBox(
                      width: cardWidth,
                      child: _GameModeCard(
                        mode: _gameModes[index],
                        onConfigure: () => _configureGameMode(index),
                        onToggle: () => _toggleGameMode(index),
                      ),
                    ),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        _gameModeSystemNote(),
      ],
    );
  }

  Widget _gameModeHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.circle, size: 6, color: _accent),
            SizedBox(width: 6),
            Text(
              'CORE MECHANICS · GAME MODE MANAGEMENT',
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
          'Shape how students learn.',
          style: TextStyle(fontSize: 25, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 5),
        const Text(
          'Manage the three approved game modes: Waste Catcher, Eco Quiz, and Waste Match. Configurable parameters are prepared for synchronization with the Flutter mobile application.',
          style: TextStyle(color: _muted, fontSize: 11),
        ),
      ],
    );
  }

  Widget _gameModeSystemNote() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFE0F7FC),
        borderRadius: BorderRadius.circular(7),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080D3B20),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_rounded, color: Color(0xFF1684F8), size: 18),
          SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: TextStyle(
                  color: Color(0xFF255568),
                  fontSize: 10,
                  height: 1.5,
                ),
                children: [
                  TextSpan(
                    text: 'System Architecture Note: ',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(
                    text: 'There are exactly three approved initial game modes. A web form cannot create new playable mobile game mechanics; this module manages availability, rules, and scoring parameters. These demo settings need a shared backend before the Flutter app can retrieve them.',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _configureGameMode(int index) async {
    final mode = _gameModes[index];
    var lives = '${mode.lives}';
    var seconds = '${mode.seconds}';
    var correctPoints = '${mode.correctPoints}';
    var penaltyPoints = '${mode.penaltyPoints}';
    var errorMessage = '';
    final updatedMode = await showDialog<_GameMode>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Configure ${mode.name}'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _ModeNumberField(
                    label: 'Lives',
                    initialValue: lives,
                    onChanged: (value) => lives = value,
                  ),
                  _ModeNumberField(
                    label: 'Timer (seconds)',
                    initialValue: seconds,
                    onChanged: (value) => seconds = value,
                  ),
                  _ModeNumberField(
                    label: 'Points for correct answer',
                    initialValue: correctPoints,
                    onChanged: (value) => correctPoints = value,
                  ),
                  _ModeNumberField(
                    label: 'Penalty points',
                    initialValue: penaltyPoints,
                    onChanged: (value) => penaltyPoints = value,
                  ),
                  if (errorMessage.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        errorMessage,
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
                final values = [
                  int.tryParse(lives),
                  int.tryParse(seconds),
                  int.tryParse(correctPoints),
                  int.tryParse(penaltyPoints),
                ];
                if (values.any((value) => value == null || value <= 0)) {
                  setDialogState(
                    () => errorMessage =
                        'Enter a positive whole number for each rule.',
                  );
                  return;
                }
                Navigator.pop(
                  dialogContext,
                  mode.copyWith(
                    lives: values[0],
                    seconds: values[1],
                    correctPoints: values[2],
                    penaltyPoints: values[3],
                  ),
                );
              },
              child: const Text('Save changes'),
            ),
          ],
        ),
      ),
    );

    if (!mounted || updatedMode == null) return;
    _update(() => _gameModes[index] = updatedMode);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('${mode.name} settings saved.')));
  }

  void _toggleGameMode(int index) {
    final mode = _gameModes[index];
    final updated = mode.copyWith(enabled: !mode.enabled);
    _update(() => _gameModes[index] = updated);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${mode.name} ${updated.enabled ? 'enabled' : 'disabled'}.',
        ),
      ),
    );
  }
}

class _ModeNumberField extends StatelessWidget {
  const _ModeNumberField({
    required this.label,
    required this.initialValue,
    required this.onChanged,
  });

  final String label;
  final String initialValue;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        key: ValueKey('mode-rule-$label'),
        initialValue: initialValue,
        onChanged: onChanged,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          isDense: true,
        ),
      ),
    );
  }
}

class _GameModeCard extends StatelessWidget {
  const _GameModeCard({
    required this.mode,
    required this.onConfigure,
    required this.onToggle,
  });

  final _GameMode mode;
  final VoidCallback onConfigure;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: mode.iconBackground,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(mode.icon, size: 17, color: mode.color),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    mode.name,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                _ModeStatusPill(enabled: mode.enabled),
              ],
            ),
          ),
          const Divider(height: 1, color: _border),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  mode.description,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                _ModeRules(mode: mode),
                const SizedBox(height: 14),
                const Text(
                  'GAMEPLAY PERFORMANCE SIGNALS',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: .4,
                  ),
                ),
                const SizedBox(height: 7),
                Row(
                  children: [
                    _ModeMetric(value: '${mode.plays}', label: 'Plays'),
                    _ModeMetric(
                      value: '${mode.averageScore}',
                      label: 'Avg Score',
                    ),
                    _ModeMetric(
                      value: '${mode.accuracy}%',
                      label: 'Accuracy',
                      color: mode.color,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Completion Rate',
                        style: TextStyle(color: _muted, fontSize: 12),
                      ),
                    ),
                    Text(
                      mode.enabled ? '100%' : '0%',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: LinearProgressIndicator(
                    value: mode.enabled ? 1 : 0,
                    minHeight: 4,
                    backgroundColor: const Color(0xFFE8EEE9),
                    color: mode.color,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: _border),
          Container(
            color: const Color(0xFFF8FAF8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                Tooltip(
                  message: 'Configure ${mode.name}',
                  child: OutlinedButton.icon(
                    onPressed: onConfigure,
                    icon: const Icon(Icons.edit_outlined, size: 13),
                    label: const Text('Configure'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF526159),
                      side: const BorderSide(color: Color(0xFFA3ADA7)),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 8,
                      ),
                      textStyle: const TextStyle(fontSize: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                OutlinedButton.icon(
                  onPressed: onToggle,
                  icon: Icon(
                    Icons.power_settings_new_rounded,
                    size: 13,
                    color: mode.enabled ? const Color(0xFFE34D59) : _accent,
                  ),
                  label: Text(mode.enabled ? 'Disable Mode' : 'Enable Mode'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: mode.enabled
                        ? const Color(0xFFE34D59)
                        : _accent,
                    side: BorderSide(
                      color: mode.enabled
                          ? const Color(0xFFFF9DA3)
                          : const Color(0xFF8AC99E),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 8,
                    ),
                    textStyle: const TextStyle(fontSize: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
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

class _ModeStatusPill extends StatelessWidget {
  const _ModeStatusPill({required this.enabled});

  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final color = enabled ? _accent : const Color(0xFF718078);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: enabled ? const Color(0xFFE7F4E9) : const Color(0xFFF0F2F1),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 5, color: color),
          const SizedBox(width: 4),
          Text(
            enabled ? 'Enabled' : 'Disabled',
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeRules extends StatelessWidget {
  const _ModeRules({required this.mode});

  final _GameMode mode;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F9FA),
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.videogame_asset_rounded, size: 11, color: _muted),
              SizedBox(width: 5),
              Text(
                'Supported Game Rules:',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              Expanded(
                child: _RuleValue(label: 'Lives', value: '${mode.lives} lives'),
              ),
              Expanded(
                child: _RuleValue(label: 'Timer', value: '${mode.seconds}s'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: _RuleValue(
                  label: 'Correct',
                  value: '+${mode.correctPoints} pts',
                  valueColor: _accent,
                ),
              ),
              Expanded(
                child: _RuleValue(
                  label: 'Penalty',
                  value: '-${mode.penaltyPoints} pts',
                  valueColor: const Color(0xFFE34D59),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RuleValue extends StatelessWidget {
  const _RuleValue({required this.label, required this.value, this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text('$label: ', style: const TextStyle(color: _muted, fontSize: 12)),
        Expanded(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: valueColor ?? const Color(0xFF526159),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _ModeMetric extends StatelessWidget {
  const _ModeMetric({
    required this.value,
    required this.label,
    this.color = const Color(0xFF1F2D25),
  });

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(label, style: const TextStyle(color: _muted, fontSize: 12)),
        ],
      ),
    );
  }
}

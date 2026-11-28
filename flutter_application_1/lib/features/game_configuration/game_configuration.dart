part of '../../main.dart';

extension _GameConfigurationPage on _AdminDashboardState {
  Widget _gameConfigurationModule() => const _GameConfigurationScreen();
}

class _GameConfigurationScreen extends StatefulWidget {
  const _GameConfigurationScreen();

  @override
  State<_GameConfigurationScreen> createState() =>
      _GameConfigurationScreenState();
}

class _GameConfigurationScreenState extends State<_GameConfigurationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _applicationTitle = TextEditingController(
    text: 'EcoSort Educational Game',
  );
  final _institution = TextEditingController(
    text: 'Greenfield Environmental Learning Network',
  );
  final _welcomeMessage = TextEditingController(
    text: 'Small sorting choices today build a cleaner, sustainable tomorrow.',
  );
  final _basePoints = TextEditingController(text: '100');
  final _streakStep = TextEditingController(text: '25');
  final _perfectBonus = TextEditingController(text: '250');
  final _mistakePenalty = TextEditingController(text: '25');
  final _easyTimer = TextEditingController(text: '60');
  final _mediumTimer = TextEditingController(text: '45');
  final _hardTimer = TextEditingController(text: '30');
  bool _showExplanations = true;
  bool _maintenanceFreeze = false;
  bool _adaptiveDifficulty = true;
  bool _ambientMusic = true;
  bool _feedbackChimes = true;
  double _volume = 75;
  String _lastUpdated = 'Nov 19, 2026 07:32 AM';

  @override
  void dispose() {
    _applicationTitle.dispose();
    _institution.dispose();
    _welcomeMessage.dispose();
    _basePoints.dispose();
    _streakStep.dispose();
    _perfectBonus.dispose();
    _mistakePenalty.dispose();
    _easyTimer.dispose();
    _mediumTimer.dispose();
    _hardTimer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _formKey,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _configurationHeader(),
        const SizedBox(height: 18),
        LayoutBuilder(
          builder: (context, constraints) {
            final gap = 14.0;
            final columns = constraints.maxWidth >= 760 ? 2 : 1;
            final width =
                (constraints.maxWidth - gap * (columns - 1)) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                SizedBox(width: width, child: _identityCard()),
                SizedBox(width: width, child: _scoringCard()),
                SizedBox(width: width, child: _stageLimitsCard()),
                SizedBox(width: width, child: _sensoryCard()),
              ],
            );
          },
        ),
        const SizedBox(height: 14),
        _configurationFooter(),
      ],
    ),
  );

  Widget _configurationHeader() => LayoutBuilder(
    builder: (context, constraints) {
      final title = const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ConfigurationEyebrow('SYSTEM ADMINISTRATION · CENTRALIZED RULES'),
          SizedBox(height: 7),
          Text(
            'Set the conditions for good learning.',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
          SizedBox(height: 4),
          Text(
            'Centralized configuration values are queried by the Flutter mobile application at runtime.',
            style: TextStyle(color: _muted, fontSize: 12),
          ),
        ],
      );
      final updated = _ConfigurationNotice(
        icon: Icons.history_rounded,
        message: 'Last updated: $_lastUpdated',
      );
      if (constraints.maxWidth < 760) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [title, const SizedBox(height: 10), updated],
        );
      }
      return Row(
        children: [
          Expanded(child: title),
          const SizedBox(width: 14),
          updated,
        ],
      );
    },
  );

  Widget _identityCard() => _ConfigurationCard(
    title: 'General Application Identity',
    icon: Icons.inventory_2_rounded,
    color: _accent,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ConfigurationField(
          label: 'Official Application Title',
          controller: _applicationTitle,
          validator: _requiredValue,
        ),
        const SizedBox(height: 11),
        _ConfigurationField(
          label: 'Academic Institution / Partner',
          controller: _institution,
          validator: _requiredValue,
        ),
        const SizedBox(height: 11),
        _ConfigurationField(
          label: 'Welcome Motto / Greeting',
          controller: _welcomeMessage,
          validator: _requiredValue,
        ),
        const SizedBox(height: 8),
        _ConfigurationSwitch(
          title:
              'Display learning explanations upon missed catches / questions',
          value: _showExplanations,
          onChanged: (value) => setState(() => _showExplanations = value),
        ),
        _ConfigurationSwitch(
          title:
              'Enable Maintenance Freeze (Temporarily halts mobile gameplay)',
          value: _maintenanceFreeze,
          warning: true,
          onChanged: (value) => setState(() => _maintenanceFreeze = value),
        ),
      ],
    ),
  );

  Widget _scoringCard() => _ConfigurationCard(
    title: 'Scoring & Reward Multipliers',
    icon: Icons.workspace_premium_rounded,
    color: const Color(0xFFE99A20),
    child: Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            const gap = 10.0;
            final columns = constraints.maxWidth >= 390 ? 2 : 1;
            final width =
                (constraints.maxWidth - gap * (columns - 1)) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: 10,
              children: [
                SizedBox(
                  width: width,
                  child: _numberField('Base Catch Points', _basePoints),
                ),
                SizedBox(
                  width: width,
                  child: _numberField('Streak Bonus Step', _streakStep),
                ),
                SizedBox(
                  width: width,
                  child: _numberField('Perfect Round Bonus', _perfectBonus),
                ),
                SizedBox(
                  width: width,
                  child: _numberField('Mistake Penalty', _mistakePenalty),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 14),
        const _ConfigurationCallout(
          icon: Icons.info_rounded,
          message: 'Changes apply to new game sessions when a connected mobile client requests settings.',
        ),
      ],
    ),
  );

  Widget _stageLimitsCard() => _ConfigurationCard(
    title: 'Stage Duration Limits (Seconds)',
    icon: Icons.timer_rounded,
    color: const Color(0xFF4382E8),
    child: Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            const gap = 9.0;
            final columns = constraints.maxWidth >= 390 ? 3 : 1;
            final width =
                (constraints.maxWidth - gap * (columns - 1)) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: 10,
              children: [
                SizedBox(
                  width: width,
                  child: _numberField('Easy Timer', _easyTimer),
                ),
                SizedBox(
                  width: width,
                  child: _numberField('Medium Timer', _mediumTimer),
                ),
                SizedBox(
                  width: width,
                  child: _numberField('Hard Timer', _hardTimer),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 10),
        _ConfigurationSwitch(
          title: 'Adaptive Difficulty Acceleration (Speeds up falls on long streaks)',
          value: _adaptiveDifficulty,
          onChanged: (value) => setState(() => _adaptiveDifficulty = value),
        ),
      ],
    ),
  );

  Widget _sensoryCard() => _ConfigurationCard(
    title: 'Sensory & Audio Defaults',
    icon: Icons.volume_up_rounded,
    color: const Color(0xFF9A62CF),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ConfigurationSwitch(
          title: 'Ambient Background Music Enabled',
          value: _ambientMusic,
          onChanged: (value) => setState(() => _ambientMusic = value),
        ),
        _ConfigurationSwitch(
          title: 'Auditory Feedback Chimes on Correct / Incorrect Sorting',
          value: _feedbackChimes,
          onChanged: (value) => setState(() => _feedbackChimes = value),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Master Sound Volume (%)',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ),
            Text(
              '${_volume.round()}%',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        Slider(
          value: _volume,
          min: 0,
          max: 100,
          divisions: 20,
          onChanged: (value) => setState(() => _volume = value),
        ),
      ],
    ),
  );

  Widget _configurationFooter() => LayoutBuilder(
    builder: (context, constraints) {
      const notice = Row(
        children: [
          Icon(Icons.cloud_sync_rounded, color: _accent, size: 15),
          SizedBox(width: 7),
          Expanded(
            child: Text(
              'Preview only: settings are not saved to MySQL or synced to a mobile API.',
              style: TextStyle(color: _muted, fontSize: 12),
            ),
          ),
        ],
      );
      final saveButton = FilledButton.icon(
        onPressed: _saveSettings,
        icon: const Icon(Icons.check_rounded, size: 16),
        label: const Text('Save All Game Settings'),
        style: FilledButton.styleFrom(
          backgroundColor: _accent,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
        ),
      );
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _surface,
          border: Border.all(color: _border),
          borderRadius: BorderRadius.circular(10),
        ),
        child: constraints.maxWidth < 720
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  notice,
                  const SizedBox(height: 12),
                  Align(alignment: Alignment.centerRight, child: saveButton),
                ],
              )
            : Row(
                children: [
                  const Expanded(child: notice),
                  const SizedBox(width: 12),
                  saveButton,
                ],
              ),
      );
    },
  );

  Widget _numberField(String label, TextEditingController controller) =>
      _ConfigurationField(
        label: label,
        controller: controller,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        validator: (value) {
          if (value == null || value.trim().isEmpty) return 'Required';
          if (int.tryParse(value) == null) return 'Enter a whole number';
          return null;
        },
      );

  String? _requiredValue(String? value) =>
      value == null || value.trim().isEmpty ? 'Required' : null;

  void _saveSettings() {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _lastUpdated = _formatUpdatedTime(DateTime.now());
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Settings validated. Connect a backend to persist or sync these changes.',
        ),
      ),
    );
  }

  String _formatUpdatedTime(DateTime time) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.hour < 12 ? 'AM' : 'PM';
    return '${months[time.month - 1]} ${time.day}, ${time.year} '
        '${hour.toString().padLeft(2, '0')}:$minute $period';
  }
}

class _ConfigurationCard extends StatelessWidget {
  const _ConfigurationCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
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
        Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: color.withValues(alpha: .1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 16, color: color),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Divider(height: 1, color: _border),
        ),
        child,
      ],
    ),
  );
}

class _ConfigurationField extends StatelessWidget {
  const _ConfigurationField({
    required this.label,
    required this.controller,
    this.validator,
    this.keyboardType,
    this.inputFormatters,
  });

  final String label;
  final TextEditingController controller;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
      const SizedBox(height: 5),
      TextFormField(
        controller: controller,
        validator: validator,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        style: const TextStyle(fontSize: 14),
        decoration: const InputDecoration(
          isDense: true,
          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          border: OutlineInputBorder(),
        ),
      ),
    ],
  );
}

class _ConfigurationSwitch extends StatelessWidget {
  const _ConfigurationSwitch({
    required this.title,
    required this.value,
    required this.onChanged,
    this.warning = false,
  });

  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool warning;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: SwitchListTile.adaptive(
      contentPadding: EdgeInsets.zero,
      dense: true,
      visualDensity: const VisualDensity(vertical: -2),
      title: Text(
        title,
        style: TextStyle(
          color: warning ? const Color(0xFFD84C54) : const Color(0xFF314139),
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
      value: value,
      onChanged: onChanged,
    ),
  );
}

class _ConfigurationCallout extends StatelessWidget {
  const _ConfigurationCallout({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(11),
    decoration: BoxDecoration(
      color: const Color(0xFFF9FBFC),
      border: Border.all(color: _border),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 14, color: const Color(0xFF4382E8)),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            message,
            style: const TextStyle(color: _muted, fontSize: 12),
          ),
        ),
      ],
    ),
  );
}

class _ConfigurationNotice extends StatelessWidget {
  const _ConfigurationNotice({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: BoxDecoration(
      color: _surface,
      border: Border.all(color: _border),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: _muted),
        const SizedBox(width: 6),
        Text(message, style: const TextStyle(color: _muted, fontSize: 12)),
      ],
    ),
  );
}

class _ConfigurationEyebrow extends StatelessWidget {
  const _ConfigurationEyebrow(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const Icon(Icons.circle, size: 6, color: _accent),
      const SizedBox(width: 6),
      Flexible(
        child: Text(
          text,
          style: const TextStyle(
            color: _accent,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: .5,
          ),
        ),
      ),
    ],
  );
}

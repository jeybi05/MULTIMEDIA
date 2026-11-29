part of '../../main.dart';

extension _SecurityLogsPage on _AdminDashboardState {
  Widget _securityLogsModule() {
    final user = widget.supabase?.auth.currentUser;
    if (widget.supabase == null) return const _AdminProfileSecurityScreen();
    final name = user?.userMetadata?['full_name'];
    return _workspaceCard(
      icon: Icons.verified_user_outlined,
      title: 'Administrator profile',
      description: 'Profile and password updates require a connected account management workflow.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          if (name is String && name.trim().isNotEmpty) Text(name.trim()),
          if (user?.email case final email?) Text(email),
          const Text('Admin'),
          TextButton(
            onPressed: () =>
                _openAdminSection(_AdminModule.security, 'Audit Logs'),
            child: const Text('View Audit Logs'),
          ),
        ],
      ),
    );
  }
}

class _AdminProfileSecurityScreen extends StatefulWidget {
  const _AdminProfileSecurityScreen();

  @override
  State<_AdminProfileSecurityScreen> createState() =>
      _AdminProfileSecurityScreenState();
}

class _AdminProfileSecurityScreenState
    extends State<_AdminProfileSecurityScreen> {
  final _profileFormKey = GlobalKey<FormState>();
  final _passwordFormKey = GlobalKey<FormState>();
  final _displayName = TextEditingController(text: 'Jordan Lee');
  final _email = TextEditingController(text: _LoginPageState._demoEmail);
  final _currentPassword = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirmPassword = TextEditingController();
  bool _obscurePasswords = true;

  static const _auditEntries = [
    (
      date: 'Nov 27, 2026 06:52 AM',
      action: 'Successful administrator sign-in',
      actor: 'Jordan Lee',
      result: 'Success',
    ),
    (
      date: 'Nov 26, 2026 04:10 PM',
      action: 'Updated game mode settings',
      actor: 'Jordan Lee',
      result: 'Success',
    ),
    (
      date: 'Nov 25, 2026 11:15 AM',
      action: 'Exported player roster',
      actor: 'Jordan Lee',
      result: 'Success',
    ),
  ];

  @override
  void dispose() {
    _displayName.dispose();
    _email.dispose();
    _currentPassword.dispose();
    _newPassword.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _securityHeader(),
      const SizedBox(height: 18),
      _AdminBalancedGrid(
        desktopColumns: 2,
        tabletWidth: 760,
        children: [_profileDetailsCard(), _passwordCard()],
      ),
    ],
  );

  Widget _securityHeader() => LayoutBuilder(
    builder: (context, constraints) {
      const heading = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SecurityEyebrow('SECURITY · ACCOUNT ADMINISTRATION'),
          SizedBox(height: 7),
          Text(
            'Administrator Profile & Security',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
          SizedBox(height: 4),
          Text(
            'Manage credentials, update contact details, and review administrative audit logs.',
            style: TextStyle(color: _muted, fontSize: 12),
          ),
        ],
      );
      final auditButton = OutlinedButton.icon(
        onPressed: _viewAuditTrail,
        icon: const Icon(Icons.history_rounded, size: 15),
        label: const Text('View Audit Trail'),
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF526159),
          side: const BorderSide(color: _border),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        ),
      );
      if (constraints.maxWidth < 720) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [heading, const SizedBox(height: 10), auditButton],
        );
      }
      return Row(
        children: [
          Expanded(child: heading),
          const SizedBox(width: 12),
          auditButton,
        ],
      );
    },
  );

  Widget _profileDetailsCard() => _SecurityCard(
    title: 'Profile Details',
    child: Form(
      key: _profileFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 22,
                backgroundColor: _accent,
                child: Text(
                  'JO',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _displayName.text,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      '@admin · Admin',
                      style: TextStyle(color: _muted, fontSize: 12),
                    ),
                    const SizedBox(height: 5),
                    const _SecurityBadge(
                      label: 'Verified Administrator',
                      color: _accent,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _SecurityField(
            label: 'Display Name',
            controller: _displayName,
            validator: _requiredValidator,
            requiredField: true,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 11),
          const _SecurityReadOnlyField(
            label: 'Username',
            value: 'admin',
            helper: 'Username identifier is permanent for audit integrity.',
          ),
          const SizedBox(height: 11),
          _SecurityField(
            label: 'Email Address',
            controller: _email,
            validator: _emailValidator,
            keyboardType: TextInputType.emailAddress,
            requiredField: true,
          ),
          const SizedBox(height: 11),
          const _SecurityReadOnlyField(
            label: 'Last Successful Sign In',
            value: 'Nov 27, 2026 06:52 AM',
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: _border),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: _saveProfile,
              icon: const Icon(Icons.check_rounded, size: 15),
              label: const Text('Save Profile Details'),
              style: FilledButton.styleFrom(
                backgroundColor: _accent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 10,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _passwordCard() => _SecurityCard(
    title: 'Update Security Password',
    child: Form(
      key: _passwordFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SecurityField(
            label: 'Current Password',
            controller: _currentPassword,
            validator: _passwordRequiredValidator,
            obscureText: _obscurePasswords,
            requiredField: true,
          ),
          const SizedBox(height: 13),
          _SecurityField(
            label: 'New Password',
            controller: _newPassword,
            validator: _newPasswordValidator,
            obscureText: _obscurePasswords,
            requiredField: true,
            helper: 'Minimum 8 characters',
          ),
          const SizedBox(height: 13),
          _SecurityField(
            label: 'Confirm New Password',
            controller: _confirmPassword,
            validator: _confirmPasswordValidator,
            obscureText: _obscurePasswords,
            requiredField: true,
          ),
          const SizedBox(height: 14),
          const _SecurityNotice(
            icon: Icons.lock_rounded,
            message: 'Password changes require a secure backend. Passwords are not stored in this preview.',
          ),
          const SizedBox(height: 15),
          const Divider(height: 1, color: _border),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            runSpacing: 8,
            children: [
              TextButton.icon(
                onPressed: () =>
                    setState(() => _obscurePasswords = !_obscurePasswords),
                icon: Icon(
                  _obscurePasswords
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 15,
                ),
                label: Text(
                  _obscurePasswords ? 'Show passwords' : 'Hide passwords',
                ),
              ),
              FilledButton.icon(
                onPressed: _submitPasswordChange,
                icon: const Icon(Icons.key_rounded, size: 15),
                label: const Text('Change Password'),
                style: FilledButton.styleFrom(
                  backgroundColor: _accent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 10,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );

  String? _requiredValidator(String? value) =>
      value == null || value.trim().isEmpty ? 'This field is required.' : null;

  String? _emailValidator(String? value) {
    if (value == null || value.trim().isEmpty) return 'This field is required.';
    if (!value.contains('@') || !value.contains('.')) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  String? _passwordRequiredValidator(String? value) =>
      value == null || value.isEmpty ? 'Enter your current password.' : null;

  String? _newPasswordValidator(String? value) {
    if (value == null || value.isEmpty) return 'Enter a new password.';
    if (value.length < 8) return 'Use at least 8 characters.';
    return null;
  }

  String? _confirmPasswordValidator(String? value) {
    if (value == null || value.isEmpty) return 'Confirm your new password.';
    if (value != _newPassword.text) return 'Passwords do not match.';
    return null;
  }

  void _saveProfile() {
    if (!_profileFormKey.currentState!.validate()) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Profile details updated for this preview session only.'),
      ),
    );
  }

  void _submitPasswordChange() {
    if (!_passwordFormKey.currentState!.validate()) return;
    _currentPassword.clear();
    _newPassword.clear();
    _confirmPassword.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Password was not changed. Connect a secure backend to enable password updates.',
        ),
      ),
    );
  }

  Future<void> _viewAuditTrail() => showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Administrative Audit Trail'),
      content: SizedBox(
        width: 640,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Sample audit events shown for this UI preview.',
                style: TextStyle(color: _muted, fontSize: 12),
              ),
              const SizedBox(height: 14),
              for (final entry in _auditEntries)
                _AuditTrailRow(
                  date: entry.date,
                  action: entry.action,
                  actor: entry.actor,
                  result: entry.result,
                ),
            ],
          ),
        ),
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

class _SecurityCard extends StatelessWidget {
  const _SecurityCard({required this.title, required this.child});

  final String title;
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
        Text(
          title,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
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

class _SecurityField extends StatelessWidget {
  const _SecurityField({
    required this.label,
    required this.controller,
    this.validator,
    this.keyboardType,
    this.obscureText = false,
    this.requiredField = false,
    this.helper,
    this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final bool obscureText;
  final bool requiredField;
  final String? helper;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text.rich(
        TextSpan(
          text: label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          children: [
            if (requiredField)
              const TextSpan(
                text: ' *',
                style: TextStyle(color: Color(0xFFD84C54)),
              ),
          ],
        ),
      ),
      const SizedBox(height: 5),
      TextFormField(
        controller: controller,
        validator: validator,
        keyboardType: keyboardType,
        obscureText: obscureText,
        onChanged: onChanged,
        style: const TextStyle(fontSize: 14),
        decoration: InputDecoration(
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 11,
          ),
          helperText: helper,
          helperStyle: const TextStyle(color: _muted, fontSize: 12),
          border: const OutlineInputBorder(),
        ),
      ),
    ],
  );
}

class _SecurityReadOnlyField extends StatelessWidget {
  const _SecurityReadOnlyField({
    required this.label,
    required this.value,
    this.helper,
  });

  final String label;
  final String value;
  final String? helper;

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
        initialValue: value,
        readOnly: true,
        style: const TextStyle(fontSize: 14),
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: const Color(0xFFF6F8F9),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 11,
          ),
          helperText: helper,
          helperStyle: const TextStyle(color: _muted, fontSize: 12),
          border: const OutlineInputBorder(),
        ),
      ),
    ],
  );
}

class _SecurityBadge extends StatelessWidget {
  const _SecurityBadge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .1),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      label,
      style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
    ),
  );
}

class _SecurityNotice extends StatelessWidget {
  const _SecurityNotice({required this.icon, required this.message});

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
        Icon(icon, size: 14, color: _accent),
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

class _AuditTrailRow extends StatelessWidget {
  const _AuditTrailRow({
    required this.date,
    required this.action,
    required this.actor,
    required this.result,
  });

  final String date;
  final String action;
  final String actor;
  final String result;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 12),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: _border)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.history_rounded, size: 17, color: _muted),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                action,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '$date · $actor',
                style: const TextStyle(color: _muted, fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _SecurityBadge(label: result, color: _accent),
      ],
    ),
  );
}

class _SecurityEyebrow extends StatelessWidget {
  const _SecurityEyebrow(this.text);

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

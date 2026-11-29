part of '../../main.dart';

class _LoginPage extends StatefulWidget {
  const _LoginPage({this.supabase});
  final SupabaseClient? supabase;

  @override
  State<_LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<_LoginPage> {
  static const _demoUsername = 'admin';
  static const _demoEmail = 'admin@ecosort.edu';
  static const _demoPassword = 'Admin@123';
  static String? _rememberedIdentifier;

  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController(
    text: _rememberedIdentifier,
  );
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _rememberMe = _rememberedIdentifier != null;
  String? _loginError;
  bool _signingIn = false;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _continueToPreview() async {
    if (_signingIn) return;
    if (!_formKey.currentState!.validate()) {
      setState(() => _loginError = null);
      return;
    }

    final identifier = _usernameController.text.trim().toLowerCase();
    final supabase = widget.supabase;
    if (supabase != null) {
      setState(() {
        _signingIn = true;
        _loginError = null;
      });
      var signedIn = false;
      var error = 'Could not connect to Supabase. Try again.';
      try {
        final response = await supabase.auth.signInWithPassword(
          email: identifier,
          password: _passwordController.text,
        );
        signedIn = response.session != null;
        final bank = _gameObject(
          await supabase
              .rpc('ecosort_quiz_admin_bank')
              .timeout(const Duration(seconds: 15)),
        );
        if (!signedIn || bank['canEdit'] != true) {
          throw const PostgrestException(
            message: 'Admin access required',
            code: '42501',
          );
        }
      } on AuthException {
        error = 'Sign-in failed. Check your email and password.';
        if (mounted) {
          setState(() {
            _signingIn = false;
            _loginError = error;
          });
        }
        return;
      } on Exception catch (failure) {
        if (failure is PostgrestException && failure.code == '42501') {
          error = 'This account has not been granted EcoSort admin access.';
        }
        if (signedIn) {
          try {
            await supabase.auth.signOut();
          } on Exception {
            /* The login screen stays locked. */
          }
        }
        if (mounted) {
          setState(() {
            _signingIn = false;
            _loginError = error;
          });
        }
        return;
      }
    } else if ((identifier != _demoUsername && identifier != _demoEmail) ||
        _passwordController.text != _demoPassword) {
      setState(() => _loginError = 'Those demo credentials do not match.');
      return;
    }

    if (!mounted) return;
    _rememberedIdentifier = _rememberMe ? identifier : null;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => AdminDashboard(supabase: supabase),
      ),
    );
  }

  Future<void> _showPasswordRecovery() async {
    final useDemoCredentials = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Forgot Password'),
        content: const Text(
          'This console uses demo credentials. Fill them in to continue to the preview.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Fill demo credentials'),
          ),
        ],
      ),
    );
    if (!mounted || useDemoCredentials != true) return;
    _usernameController.text = _demoUsername;
    _passwordController.text = _demoPassword;
    setState(() {
      _obscurePassword = true;
      _loginError = null;
    });
    _formKey.currentState?.validate();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final compact = constraints.maxWidth < 460;
      final verticalPadding = 24.0;
      final availableHeight = constraints.maxHeight - verticalPadding * 2;

      return Scaffold(
        backgroundColor: _adminRail,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 18 : 32,
              vertical: verticalPadding,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: availableHeight > 0 ? availableHeight : 0,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 468),
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.fromLTRB(
                      compact ? 24 : 52,
                      42,
                      compact ? 24 : 52,
                      38,
                    ),
                    decoration: BoxDecoration(
                      color: _surface,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x1A24442D),
                          blurRadius: 34,
                          offset: Offset(0, 16),
                        ),
                      ],
                    ),
                    child: _loginForm(),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget _loginForm() => Form(
    key: _formKey,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          child: Image.asset(
            'assets/expedition/logo.png',
            key: const ValueKey('admin-login-logo'),
            width: 174,
            height: 79,
            fit: BoxFit.contain,
            semanticLabel: 'EcoSort',
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'EcoSort Admin',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 5),
        const Text(
          'Waste Segregation Educational Platform Console',
          textAlign: TextAlign.center,
          style: TextStyle(color: _muted, fontSize: 13),
        ),
        const SizedBox(height: 30),
        Text(
          widget.supabase == null ? 'Username or Email' : 'Admin email',
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        TextFormField(
          key: const ValueKey('login-email'),
          controller: _usernameController,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.username],
          style: const TextStyle(fontSize: 14),
          decoration: _loginInputDecoration(
            hintText: widget.supabase == null
                ? 'admin or email'
                : 'Enter your admin email',
            prefixIcon: Icons.person_outline_rounded,
          ),
          validator: (value) {
            final usernameOrEmail = value?.trim() ?? '';
            if (usernameOrEmail.isEmpty) {
              return widget.supabase == null
                  ? 'Enter your username or email.'
                  : 'Enter your admin email.';
            }
            if ((widget.supabase != null || usernameOrEmail.contains('@')) &&
                !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                    .hasMatch(usernameOrEmail)) {
              return 'Enter a valid email address.';
            }
            return null;
          },
          onChanged: (_) {
            if (_loginError != null) setState(() => _loginError = null);
          },
        ),
        const SizedBox(height: 18),
        const Text(
          'Password',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        TextFormField(
          key: const ValueKey('login-password'),
          controller: _passwordController,
          obscureText: _obscurePassword,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.password],
          style: const TextStyle(fontSize: 14),
          onFieldSubmitted: (_) => _continueToPreview(),
          decoration: _loginInputDecoration(
            hintText: 'Enter password',
            prefixIcon: Icons.lock_rounded,
            suffixIcon: IconButton(
              tooltip: _obscurePassword ? 'Show password' : 'Hide password',
              onPressed: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
              icon: Icon(
                _obscurePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 19,
              ),
            ),
          ),
          validator: (value) =>
              value == null || value.isEmpty ? 'Enter your password.' : null,
          onChanged: (_) {
            if (_loginError != null) setState(() => _loginError = null);
          },
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            SizedBox(
              width: 24,
              height: 28,
              child: Checkbox(
                value: _rememberMe,
                visualDensity: VisualDensity.compact,
                onChanged: (value) =>
                    setState(() => _rememberMe = value ?? false),
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _rememberMe = !_rememberMe),
                child: const Tooltip(
                  message:
                      'Remember your username or email for this app session.',
                  child: Text(
                    'Remember me',
                    style: TextStyle(color: _muted, fontSize: 12),
                  ),
                ),
              ),
            ),
            if (widget.supabase == null)
              Flexible(
                child: TextButton(
                  onPressed: _showPasswordRecovery,
                  style: TextButton.styleFrom(
                    foregroundColor: _adminRailSelected,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    textStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: const Text(
                    'Forgot Password',
                    textAlign: TextAlign.end,
                  ),
                ),
              ),
          ],
        ),
        if (_loginError != null) ...[
          const SizedBox(height: 8),
          Text(
            _loginError!,
            style: const TextStyle(
              color: Color(0xFFB3261E),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
        const SizedBox(height: 20),
        SizedBox(
          height: 52,
          child: FilledButton(
            key: const ValueKey('continue-to-dashboard'),
            onPressed: _signingIn ? null : _continueToPreview,
            style: FilledButton.styleFrom(
              backgroundColor: _accent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(9),
              ),
            ),
            child: _signingIn
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          'Log In',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      SizedBox(width: 9),
                      Icon(Icons.arrow_forward_rounded, size: 19),
                    ],
                  ),
          ),
        ),
        if (widget.supabase == null) ...[
          const SizedBox(height: 24),
          const Divider(height: 1, color: _border),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFB),
              border: Border.all(color: _border),
              borderRadius: BorderRadius.circular(7),
            ),
            child: Column(
              children: [
                const Text(
                  'Default Demo Credentials',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 3),
                Text.rich(
                  TextSpan(
                    style: const TextStyle(color: _muted, fontSize: 12),
                    children: [
                      const TextSpan(text: 'Username: '),
                      const TextSpan(
                        text: _demoUsername,
                        style: TextStyle(
                          color: Color(0xFF314139),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const TextSpan(text: ' · Password: '),
                      const TextSpan(
                        text: _demoPassword,
                        style: TextStyle(
                          color: Color(0xFFB3261E),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
                const Text(
                  'Email: $_demoEmail',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _muted, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Presentation preview only. Authentication is not connected.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _muted, fontSize: 12),
          ),
        ],
        const SizedBox(height: 18),
        Center(
          child: TextButton.icon(
            key: const ValueKey('login-back-to-website'),
            onPressed: () {
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              } else {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(
                    builder: (_) => PublicHomePage(
                      autoAnimate: false,
                      supabase: widget.supabase,
                    ),
                  ),
                );
              }
            },
            icon: const Icon(
              Icons.arrow_back_rounded,
              size: 16,
              color: _accent,
            ),
            label: const Text(
              'Back to EcoSort Public Website',
              style: TextStyle(
                color: _accent,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    ),
  );

  InputDecoration _loginInputDecoration({
    required String hintText,
    required IconData prefixIcon,
    Widget? suffixIcon,
  }) => InputDecoration(
    hintText: hintText,
    hintStyle: const TextStyle(color: _muted, fontSize: 14),
    prefixIcon: Icon(prefixIcon, size: 19, color: const Color(0xFF53665B)),
    suffixIcon: suffixIcon,
    filled: true,
    fillColor: Colors.white,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(7),
      borderSide: const BorderSide(color: _border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(7),
      borderSide: const BorderSide(color: _border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(7),
      borderSide: const BorderSide(color: _accent, width: 1.5),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(7),
      borderSide: const BorderSide(color: Color(0xFFB3261E)),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(7),
      borderSide: const BorderSide(color: Color(0xFFB3261E), width: 1.5),
    ),
  );
}

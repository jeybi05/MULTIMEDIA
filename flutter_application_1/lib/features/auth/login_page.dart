part of '../../main.dart';

Future<bool> _canAccessAdmin(SupabaseClient client) async {
  final bank = _gameObject(
    await client
        .rpc('ecosort_quiz_admin_bank')
        .timeout(const Duration(seconds: 15)),
  );
  return bank['canEdit'] == true;
}

class _LoginPage extends StatefulWidget {
  const _LoginPage({
    this.supabase,
    this.onSignedIn,
    this.onPublicSite,
    this.reducedMotion = false,
  });
  final SupabaseClient? supabase;
  final bool reducedMotion;
  final VoidCallback? onSignedIn, onPublicSite;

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
        if (!signedIn || !await _canAccessAdmin(supabase)) {
          throw const PostgrestException(
            message: 'Admin access required',
            code: '42501',
          );
        }
        unawaited(_recordAdminSession(supabase));
      } on Exception catch (failure) {
        if (failure is PostgrestException && failure.code == '42501') {
          error = 'This account has not been granted EcoSort admin access.';
        } else if (failure is AuthApiException &&
            (int.tryParse(failure.statusCode ?? '') ?? 500) < 500) {
          error = 'Sign-in failed. Check your email and password.';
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
    if (widget.onSignedIn case final signedIn?) {
      signedIn();
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => AdminDashboard(supabase: supabase),
      ),
    );
  }

  Future<void> _recordAdminSession(SupabaseClient client) async {
    try {
      await client
          .rpc('ecosort_admin_session')
          .timeout(const Duration(seconds: 8));
    } on Exception {
      // Authentication remains available when the audit endpoint is unavailable.
    }
  }

  Future<void> _showPreviewCredentials() async {
    final useDemoCredentials = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Preview credentials'),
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
  Widget build(BuildContext context) =>
      _LoginScene(reducedMotion: widget.reducedMotion, form: _loginForm);

  Widget _loginForm(bool compact) {
    final preview = widget.supabase == null;
    return AutofillGroup(
      onDisposeAction: AutofillContextAction.cancel,
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Image.asset(
                'assets/expedition/public/logo.webp',
                key: const ValueKey('admin-login-logo'),
                width: compact ? 202 : 260,
                height: compact ? 88 : 112,
                fit: BoxFit.contain,
                semanticLabel: 'EcoSort',
              ),
            ),
            const SizedBox(height: 9),
            Semantics(
              header: true,
              child: Text(
                'EcoSort Admin',
                textAlign: TextAlign.center,
                style: _publicType(
                  compact ? 39 : 49,
                  color: _loginForest,
                  weight: FontWeight.w900,
                  spacing: -1.8,
                  height: 1.03,
                ),
              ),
            ),
            const SizedBox(height: 7),
            Text(
              'Waste Segregation Educational Platform Console',
              textAlign: TextAlign.center,
              style: _publicType(
                compact ? 14 : 17,
                color: _loginForest,
                height: 1.2,
              ),
            ),
            SizedBox(height: compact ? 23 : 30),
            _fieldLabel(
              preview ? 'Username or Email' : 'Admin Email',
              Icons.mail_outline_rounded,
            ),
            TextFormField(
              key: const ValueKey('login-email'),
              controller: _usernameController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.username],
              readOnly: _signingIn,
              style: _publicType(16, color: _loginForest),
              decoration: _loginInputDecoration(
                hintText: preview ? 'admin or email' : 'Enter your admin email',
                prefixIcon: Icons.mail_outline_rounded,
              ),
              validator: (value) {
                final identifier = value?.trim() ?? '';
                if (identifier.isEmpty) {
                  return preview
                      ? 'Enter your username or email.'
                      : 'Enter your admin email.';
                }
                if ((!preview || identifier.contains('@')) &&
                    !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                        .hasMatch(identifier)) {
                  return 'Enter a valid email address.';
                }
                return null;
              },
              onChanged: _clearLoginError,
            ),
            SizedBox(height: compact ? 13 : 17),
            _fieldLabel('Password', Icons.lock_outline_rounded),
            TextFormField(
              key: const ValueKey('login-password'),
              controller: _passwordController,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              readOnly: _signingIn,
              style: _publicType(16, color: _loginForest),
              onFieldSubmitted: (_) => _continueToPreview(),
              decoration: _loginInputDecoration(
                hintText: 'Enter your password',
                prefixIcon: Icons.lock_outline_rounded,
                suffixIcon: IconButton(
                  tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  color: _loginGreen,
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 21,
                  ),
                ),
              ),
              validator: (value) => value == null || value.isEmpty
                  ? 'Enter your password.'
                  : null,
              onChanged: _clearLoginError,
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Tooltip(
                    message: 'Remember the email or username until this app session ends.',
                    child: CheckboxListTile(
                      key: const ValueKey('login-remember'),
                      value: _rememberMe,
                      onChanged: _signingIn
                          ? null
                          : (value) =>
                                setState(() => _rememberMe = value ?? false),
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      visualDensity: VisualDensity.compact,
                      fillColor: WidgetStateProperty.resolveWith(
                        (states) => states.contains(WidgetState.selected)
                            ? _loginGreen
                            : Colors.transparent,
                      ),
                      side: const BorderSide(color: _loginForest, width: 1.7),
                      title: Text(
                        'Remember me',
                        style: _publicType(15, color: _loginForest),
                      ),
                    ),
                  ),
                ),
                if (preview)
                  Flexible(
                    child: TextButton(
                      onPressed: _showPreviewCredentials,
                      style: TextButton.styleFrom(foregroundColor: _loginGreen),
                      child: const Text(
                        'Preview credentials',
                        textAlign: TextAlign.right,
                      ),
                    ),
                  ),
                if (!preview &&
                    const bool.fromEnvironment('ECOSORT_ADMIN_EMAIL_RECOVERY'))
                  Flexible(
                    child: TextButton(
                      onPressed: _signingIn
                          ? null
                          : () => showDialog<void>(
                              context: context,
                              barrierDismissible: false,
                              builder: (_) => _AdminRecovery(
                                client: widget.supabase!,
                                email: _usernameController.text.trim(),
                              ),
                            ),
                      child: const Text('Forgot password?'),
                    ),
                  ),
              ],
            ),
            if (_loginError case final error?)
              Semantics(
                liveRegion: true,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    error,
                    style: _publicType(14, color: const Color(0xFF9E2920)),
                  ),
                ),
              ),
            const SizedBox(height: 10),
            _loginButton(),
            if (preview) ...[
              const SizedBox(height: 10),
              Center(
                child: Text(
                  'Default Demo Credentials',
                  style: _publicType(12, weight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Presentation preview only. Authentication is not connected.',
                textAlign: TextAlign.center,
                style: _publicType(12, color: _publicMuted),
              ),
            ],
            SizedBox(height: compact ? 12 : 17),
            Row(
              spacing: 12,
              children: [
                const Expanded(child: Divider(color: _loginLine)),
                Text('or', style: _publicType(14, color: _loginForest)),
                const Expanded(child: Divider(color: _loginLine)),
              ],
            ),
            const SizedBox(height: 11),
            OutlinedButton.icon(
              key: const ValueKey('login-back-to-website'),
              onPressed: _signingIn ? null : _goToPublicSite,
              icon: const Icon(Icons.language_rounded, size: 20),
              label: const Text(
                'Back to EcoSort Public Website',
                textAlign: TextAlign.center,
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: _loginForest,
                side: const BorderSide(color: Color(0xFF74B792)),
                shape: const StadiumBorder(),
                minimumSize: const Size(0, 54),
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 11,
                ),
                textStyle: _publicType(
                  compact ? 14 : 16,
                  weight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _loginButton() => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(32),
      boxShadow: const [
        BoxShadow(
          color: Color(0x3E69A617),
          blurRadius: 15,
          offset: Offset(0, 6),
        ),
      ],
    ),
    child: FilledButton(
      key: const ValueKey('continue-to-dashboard'),
      onPressed: _signingIn ? null : _continueToPreview,
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 57),
        backgroundColor: _loginLime,
        foregroundColor: _loginForest,
        disabledBackgroundColor: const Color(0xFFD0EAB1),
        disabledForegroundColor: _loginForest,
        shape: const StadiumBorder(),
      ),
      child: _signingIn
          ? Semantics(
              liveRegion: true,
              label: 'Signing in',
              child: const SizedBox.square(
                dimension: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: _loginGreen,
                ),
              ),
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 10,
              children: [
                const Icon(Icons.login_rounded, size: 23),
                Flexible(
                  child: Text(
                    'Log In',
                    style: _publicType(22, weight: FontWeight.w800),
                  ),
                ),
                const Icon(Icons.arrow_forward_rounded, size: 23),
              ],
            ),
    ),
  );

  void _clearLoginError(String _) {
    if (_loginError != null) setState(() => _loginError = null);
  }

  void _goToPublicSite() {
    if (widget.onPublicSite case final openPublicSite?) {
      openPublicSite();
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) =>
              PublicHomePage(autoAnimate: false, supabase: widget.supabase),
        ),
      );
    }
  }

  Widget _fieldLabel(String label, IconData icon) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Row(
      spacing: 8,
      children: [
        Icon(icon, color: _loginForest, size: 19),
        Expanded(
          child: Text(
            label,
            style: _publicType(
              17,
              color: _loginForest,
              weight: FontWeight.w700,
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
  }) {
    final shape = OutlineInputBorder(borderRadius: BorderRadius.circular(13));
    return InputDecoration(
      hintText: hintText,
      hintStyle: _publicType(15, color: const Color(0xFF617A71)),
      prefixIcon: Icon(prefixIcon, size: 21, color: _loginGreen),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 15),
      border: shape,
      enabledBorder: shape.copyWith(
        borderSide: const BorderSide(color: _loginLine),
      ),
      focusedBorder: shape.copyWith(
        borderSide: const BorderSide(color: _loginGreen, width: 2),
      ),
    );
  }
}

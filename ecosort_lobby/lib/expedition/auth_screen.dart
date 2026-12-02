import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'auth_repository.dart';
import 'expedition_ui.dart';

enum AuthScreenMode { login, registration, recovery, verification }

class ExpeditionAuthScreen extends StatefulWidget {
  const ExpeditionAuthScreen({
    required this.mode,
    required this.repository,
    required this.guest,
    this.guestLabel = 'Continue as Guest',
    this.onSignedIn,
    this.initialEmail = '',
    super.key,
  });

  final AuthScreenMode mode;
  final AuthRepository repository;
  final WidgetBuilder guest;
  final String guestLabel;
  final Future<void> Function(RemoteSession)? onSignedIn;
  final String initialEmail;

  @override
  State<ExpeditionAuthScreen> createState() => _ExpeditionAuthScreenState();
}

class _ExpeditionAuthScreenState extends State<ExpeditionAuthScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _username = TextEditingController();
  late final _email = TextEditingController(text: widget.initialEmail);
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  final _status = GlobalKey();
  bool _showPassword = false, _showConfirmation = false;
  bool _remember = false, _terms = false, _submitted = false, _busy = false;
  bool _recoveryCodeSent = false, _recoveryComplete = false;
  String? _message;
  RemoteSession? _openingSession;

  bool get _register => widget.mode == AuthScreenMode.registration;
  bool get _reset => widget.mode == AuthScreenMode.recovery;
  bool get _verify => widget.mode == AuthScreenMode.verification;
  bool get _canVerify =>
      widget.repository.capabilities.contains(AuthCapability.emailVerification);

  @override
  void dispose() {
    for (final field in [
      _name,
      _username,
      _email,
      _password,
      _confirmation,
      _code,
    ]) {
      field.dispose();
    }
    super.dispose();
  }

  ExpeditionAuthScreen _another(AuthScreenMode mode) => ExpeditionAuthScreen(
    mode: mode,
    repository: widget.repository,
    guest: widget.guest,
    guestLabel: widget.guestLabel,
    onSignedIn: widget.onSignedIn,
    initialEmail: _email.text.trim(),
  );

  void _switch(AuthScreenMode mode) {
    Navigator.of(context).pushReplacement<void, void>(
      expeditionRoute(context, (_) => _another(mode)),
    );
  }

  void _showGuest() {
    FocusScope.of(context).unfocus();
    Navigator.of(context).push<void>(expeditionRoute(context, widget.guest));
  }

  Future<void> _resendCode() async {
    if (_busy || AuthValidation.email(_email.text) != null) {
      if (!_busy) setState(() => _message = 'Enter your email address first.');
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    String message;
    try {
      final email = _email.text.trim();
      final result =
          await (_reset
                  ? widget.repository.requestPasswordReset(email)
                  : widget.repository.resendSignupCode(email))
              .timeout(const Duration(seconds: 12));
      message = switch (result) {
        AuthRejected(:final failure) => _failureMessage(failure),
        AuthSuccess() when _reset => 'If this address is eligible, a new recovery code will arrive by email. Use the latest code.',
        AuthSuccess() => 'Confirmation requested. Check Inbox and Spam. If you already opened the confirmation link, try Log In.',
      };
    } on TimeoutException {
      message = _failureMessage(AuthFailure.requestTimeout);
    } on Exception {
      message = _failureMessage(AuthFailure.unexpectedFailure);
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _message = message;
      });
    }
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (_openingSession != null) return _openProfile();
    setState(() {
      _submitted = true;
      _message = null;
    });
    final valid = _form.currentState!.validate();
    if (!valid || (_register && !_terms)) return;
    FocusScope.of(context).unfocus();
    TextInput.finishAutofillContext(shouldSave: false);
    setState(() => _busy = true);
    String? message;
    try {
      final email = _email.text.trim();
      final AuthResult<Object?> result = switch (widget.mode) {
        AuthScreenMode.login =>
          await widget.repository
              .signIn((
                email: email,
                password: _password.text,
                rememberMe: _remember,
              ))
              .timeout(const Duration(seconds: 12)),
        AuthScreenMode.registration =>
          await widget.repository
              .register((
                fullName: _name.text.trim(),
                username: _username.text.trim().toLowerCase(),
                email: email,
                password: _password.text,
                termsAccepted: _terms,
              ))
              .timeout(const Duration(seconds: 12)),
        AuthScreenMode.recovery when _recoveryCodeSent =>
          await widget.repository.completePasswordReset(
            email,
            _code.text.trim(),
            _password.text,
          ),
        AuthScreenMode.recovery =>
          await widget.repository
              .requestPasswordReset(email)
              .timeout(const Duration(seconds: 12)),
        AuthScreenMode.verification =>
          await widget.repository
              .verifySignupCode(email, _code.text.trim())
              .timeout(const Duration(seconds: 12)),
      };
      if (mounted &&
          _canVerify &&
          ((_register && result is AuthSuccess) ||
              (!_verify &&
                  !_reset &&
                  result is AuthRejected &&
                  result.failure == AuthFailure.verificationRequired))) {
        _switch(AuthScreenMode.verification);
        return;
      }
      message = switch (result) {
        AuthRejected(failure: final failure) => _failureMessage(failure),
        AuthSuccess() when _reset && _recoveryCodeSent =>
          'Password updated. Log in with your new password.',
        AuthSuccess() when _reset => 'If this address is eligible, check your inbox and Spam for a recovery code.',
        AuthSuccess() when _register => 'Account request received. If you receive a confirmation email, open it before signing in.',
        AuthSuccess() =>
          'Signed in. Continue to your expedition on this device.',
      };
      if (mounted && _reset && result is AuthSuccess) {
        if (_recoveryCodeSent) {
          _recoveryComplete = true;
          _code.clear();
          _password.clear();
          _confirmation.clear();
        } else {
          _recoveryCodeSent = true;
          _submitted = false;
        }
      }
      if (!_register &&
          !_reset &&
          result is AuthSuccess<RemoteSession> &&
          mounted) {
        _openingSession = result.value;
        await _openProfile();
        return;
      }
    } on TimeoutException {
      message = _failureMessage(AuthFailure.requestTimeout);
    } catch (_) {
      message = _failureMessage(AuthFailure.unexpectedFailure);
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _message = message;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _status.currentContext;
      if (mounted && target != null) {
        unawaited(
          Scrollable.ensureVisible(
            target,
            alignment: .65,
            duration: expeditionMotion(context)
                ? const Duration(milliseconds: 240)
                : Duration.zero,
          ),
        );
      }
    });
  }

  Future<void> _openProfile() async {
    final session = _openingSession;
    if (session == null) return;
    setState(() => _busy = true);
    try {
      await widget.onSignedIn?.call(session);
      _openingSession = null;
      if (mounted) setState(() => _busy = false);
    } on StateError {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = 'Could not open your player profile. Check your connection and retry.';
      });
    }
  }

  String _failureMessage(AuthFailure failure) => switch (failure) {
    AuthFailure.serviceUnavailable when _reset => 'Password recovery is unavailable in this build. No reset email was sent.',
    AuthFailure.serviceUnavailable => 'Online accounts are unavailable in this build. You can play using a guest expedition.',
    AuthFailure.registrationDisabled => 'New registrations are currently closed. You can log in with an existing account or continue as a guest.',
    AuthFailure.confirmationEmailUnavailable => 'EcoSort’s email provider can’t deliver to this address right now. You can continue as a guest while email delivery is unavailable.',
    AuthFailure.invalidInput => 'Check your details and try again.',
    AuthFailure.invalidCredentials => 'Check your email and password.',
    AuthFailure.networkFailure =>
      'The service could not be reached. Try again.',
    AuthFailure.requestTimeout =>
      'The service took too long to respond. Try again.',
    AuthFailure.rateLimited => 'Please wait before trying again.',
    AuthFailure.verificationRequired =>
      'Email verification is required to continue.',
    AuthFailure.invalidVerificationCode when _reset => 'This recovery code is invalid or expired. Request a new code and use the latest email.',
    AuthFailure.invalidVerificationCode => 'This code or link is invalid or expired. Tap Resend confirmation and use the latest email.',
    AuthFailure.accountDisabled => 'This account cannot sign in.',
    AuthFailure.sessionExpired => 'Your session expired. Sign in again.',
    AuthFailure.conflict =>
      'The request conflicts with existing account details.',
    AuthFailure.unexpectedFailure =>
      'EcoSort could not complete the request. Try again.',
  };

  @override
  Widget build(BuildContext context) {
    final (leading, accent, subtitle, submit) = switch (widget.mode) {
      AuthScreenMode.login => (
        'Welcome ',
        'Back!',
        'Log in to continue your EcoSort journey.',
        'Log In',
      ),
      AuthScreenMode.registration => (
        'Create ',
        'Account',
        'Join EcoSort and start your eco-journey!',
        'Create Account',
      ),
      AuthScreenMode.recovery => (
        'Forgot ',
        'Password?',
        _recoveryCodeSent
            ? 'Enter the recovery code and choose a new password.'
            : 'Enter the email address for your EcoSort account.',
        _recoveryCodeSent ? 'Update Password' : 'Send Recovery Code',
      ),
      AuthScreenMode.verification => (
        'Verify ',
        'Email',
        'Use the code or copy the original confirmation link from your email. Already opened the link? Go back to Log In, even if the browser page failed to load.',
        'Verify and Sign In',
      ),
    };
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    final compact = MediaQuery.sizeOf(context).height < 700;
    const gap = SizedBox(height: 8);
    return PopScope(
      canPop: !keyboard && !_busy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && keyboard) FocusManager.instance.primaryFocus?.unfocus();
      },
      child: ExpeditionScene(
        back: _busy ? null : () => Navigator.pop(context),
        topSpace: _register
            ? (keyboard
                  ? 8
                  : compact
                  ? 12
                  : 26)
            : 2,
        children: [
          if (widget.mode == AuthScreenMode.login)
            EcoLogo(
              height: keyboard
                  ? 82
                  : compact
                  ? 142
                  : 164,
            ),
          if (_reset)
            Align(
              alignment: Alignment.center,
              child: ExplorerMascot(height: keyboard ? 68 : 136),
            ),
          if (!_register) const SizedBox(height: 7),
          ExpeditionPanel(
            children: [
              ExpeditionHeading(leading, accent, subtitle),
              const SizedBox(height: 15),
              if (!_recoveryComplete)
                AutofillGroup(
                  onDisposeAction: AutofillContextAction.cancel,
                  child: Form(
                    key: _form,
                    autovalidateMode: _submitted
                        ? AutovalidateMode.onUserInteraction
                        : AutovalidateMode.disabled,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_register) ...[
                          ExpeditionField(
                            label: 'Full Name',
                            controller: _name,
                            icon: Icons.person_outline_rounded,
                            validator: AuthValidation.fullName,
                            maxLength: 60,
                            enabled: !_busy,
                            hints: const [AutofillHints.name],
                          ),
                          gap,
                          ExpeditionField(
                            label: 'Username',
                            controller: _username,
                            icon: Icons.badge_outlined,
                            validator: AuthValidation.username,
                            maxLength: 24,
                            enabled: !_busy,
                            hints: const [AutofillHints.newUsername],
                          ),
                          gap,
                        ],
                        ExpeditionField(
                          label: 'Email Address',
                          controller: _email,
                          icon: Icons.mail_outline_rounded,
                          validator: AuthValidation.email,
                          maxLength: 254,
                          enabled: !_busy && !_recoveryCodeSent,
                          keyboard: TextInputType.emailAddress,
                          hints: const [AutofillHints.email],
                          action: _reset
                              ? TextInputAction.done
                              : TextInputAction.next,
                          onSubmitted: _reset
                              ? (_) => unawaited(_submit())
                              : null,
                        ),
                        if (_verify || _recoveryCodeSent) ...[
                          gap,
                          ExpeditionField(
                            label: _reset
                                ? 'Recovery Code'
                                : 'Code or confirmation link',
                            controller: _code,
                            icon: Icons.pin_outlined,
                            validator: _reset
                                ? AuthValidation.recoveryCode
                                : AuthValidation.signupCode,
                            maxLength: _reset ? 10 : 2048,
                            enabled: !_busy,
                            keyboard: _reset
                                ? TextInputType.number
                                : TextInputType.visiblePassword,
                            obscured: true,
                            hints: const [AutofillHints.oneTimeCode],
                            action: _reset
                                ? TextInputAction.next
                                : TextInputAction.done,
                            onSubmitted: _reset
                                ? null
                                : (_) => unawaited(_submit()),
                          ),
                        ],
                        if ((!_reset && !_verify) || _recoveryCodeSent) ...[
                          gap,
                          ExpeditionField(
                            label: _reset ? 'New Password' : 'Password',
                            controller: _password,
                            icon: Icons.lock_outline_rounded,
                            validator: _register || _reset
                                ? AuthValidation.registrationPassword
                                : AuthValidation.loginPassword,
                            maxLength: 128,
                            enabled: !_busy,
                            obscured: !_showPassword,
                            visibility: () =>
                                setState(() => _showPassword = !_showPassword),
                            hints: [
                              _register || _reset
                                  ? AutofillHints.newPassword
                                  : AutofillHints.password,
                            ],
                            action: _register || _reset
                                ? TextInputAction.next
                                : TextInputAction.done,
                            onChanged: _register
                                ? (_) => setState(() {})
                                : null,
                            onSubmitted: _register || _reset
                                ? null
                                : (_) => unawaited(_submit()),
                          ),
                        ],
                        if (_register || _recoveryCodeSent) ...[
                          gap,
                          ExpeditionField(
                            label: 'Confirm Password',
                            controller: _confirmation,
                            icon: Icons.lock_outline_rounded,
                            validator: (value) => AuthValidation.confirmation(
                              value,
                              _password.text,
                            ),
                            maxLength: 128,
                            enabled: !_busy,
                            obscured: !_showConfirmation,
                            visibility: () => setState(
                              () => _showConfirmation = !_showConfirmation,
                            ),
                            action: TextInputAction.done,
                            onSubmitted: (_) => unawaited(_submit()),
                          ),
                        ],
                        if (_register) ...[
                          const SizedBox(height: 11),
                          PasswordStrength(password: _password.text),
                          const SizedBox(height: 5),
                          _CheckLabel(
                            label: 'I agree to the development terms and privacy information.',
                            value: _terms,
                            onChanged: _busy
                                ? null
                                : (value) => setState(() => _terms = value),
                          ),
                          Wrap(
                            alignment: WrapAlignment.center,
                            children: [
                              ExpeditionLink(
                                'Terms of Service',
                                onPressed: _busy
                                    ? null
                                    : () => showExpeditionInformation(
                                        context,
                                        ExpeditionInformation.terms,
                                      ),
                              ),
                              ExpeditionLink(
                                'Privacy Policy',
                                onPressed: _busy
                                    ? null
                                    : () => showExpeditionInformation(
                                        context,
                                        ExpeditionInformation.privacy,
                                      ),
                              ),
                            ],
                          ),
                          if (_submitted && !_terms)
                            const ExpeditionNotice(
                              'Accept the terms and privacy information to continue.',
                              error: true,
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
              if (widget.mode == AuthScreenMode.login)
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _CheckLabel(
                      label: 'Remember me',
                      value: _remember,
                      onChanged: _busy
                          ? null
                          : (value) => setState(() => _remember = value),
                    ),
                    ExpeditionLink(
                      'Forgot Password?',
                      onPressed: _busy
                          ? null
                          : () => openExpeditionPage(
                              context,
                              _another(AuthScreenMode.recovery),
                            ),
                    ),
                  ],
                ),
              if (widget.mode != AuthScreenMode.login)
                const SizedBox(height: 12),
              if (!_recoveryComplete)
                ExpeditionButton(
                  _openingSession == null ? submit : 'Retry opening profile',
                  busy: _busy,
                  onPressed: _busy
                      ? null
                      : () => unawaited(
                          _openingSession == null ? _submit() : _openProfile(),
                        ),
                  icon: _register
                      ? Icons.person_add_alt_1_rounded
                      : Icons.chevron_right_rounded,
                ),
              if (_verify || (_recoveryCodeSent && !_recoveryComplete))
                ExpeditionLink(
                  _reset ? 'Resend recovery code' : 'Resend confirmation',
                  onPressed: _busy ? null : () => unawaited(_resendCode()),
                )
              else if (!_register && !_reset && _canVerify)
                ExpeditionLink(
                  'Verify email',
                  onPressed: _busy
                      ? null
                      : () => _switch(AuthScreenMode.verification),
                ),
              if (_message case final String message) ...[
                const SizedBox(height: 11),
                ExpeditionNotice(
                  message,
                  error: !_recoveryComplete,
                  key: _status,
                ),
                if (!_reset && !_verify)
                  ExpeditionLink(widget.guestLabel, onPressed: _showGuest),
              ],
              if (widget.mode == AuthScreenMode.login)
                const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (!_reset && !_verify)
                    Text(
                      _register
                          ? 'Already have an account?'
                          : 'New to EcoSort?',
                      style: const TextStyle(color: mist),
                    ),
                  ExpeditionLink(
                    _reset
                        ? 'Return to Log In'
                        : _verify
                        ? 'Back to Log In'
                        : _register
                        ? 'Log In'
                        : 'Create Account',
                    onPressed: _busy
                        ? null
                        : _reset
                        ? () => Navigator.pop(context)
                        : _verify
                        ? () => _switch(AuthScreenMode.login)
                        : () => _switch(
                            _register
                                ? AuthScreenMode.login
                                : AuthScreenMode.registration,
                          ),
                  ),
                ],
              ),
              if (!_reset && !_verify && _message == null)
                ExpeditionLink(
                  widget.guestLabel,
                  onPressed: _busy ? null : _showGuest,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CheckLabel extends StatelessWidget {
  const _CheckLabel({
    required this.label,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: InkWell(
      onTap: onChanged == null ? null : () => onChanged!(!value),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Checkbox(
            value: value,
            activeColor: lime,
            checkColor: ink,
            onChanged: onChanged == null
                ? null
                : (next) => onChanged!(next ?? false),
          ),
          Flexible(
            child: Text(
              label,
              style: const TextStyle(color: mist, fontSize: 13),
            ),
          ),
        ],
      ),
    ),
  );
}

class PasswordStrength extends StatelessWidget {
  const PasswordStrength({required this.password, super.key});
  final String password;

  @override
  Widget build(BuildContext context) {
    final rules = AuthValidation.passwordRules(password);
    final variety = rules.skip(1).where((met) => met).length;
    final score = password.isEmpty
        ? 0
        : !rules.first
        ? 1
        : (1 + variety + (password.length >= 16 ? 1 : 0)).clamp(1, 4);
    final grade = ['Enter password', 'Weak', 'Fair', 'Good', 'Strong'][score];
    const descriptions = [
      'At least 8 characters',
      'Uppercase and lowercase letters',
      'Contains a number',
      'Contains a special character',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            children: [
              const Text(
                'Password Strength',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              Text(
                grade,
                style: const TextStyle(
                  color: lime,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 5),
        SegmentedMeter(filled: score, count: 4),
        const SizedBox(height: 7),
        for (final (index, rule) in rules.indexed)
          Semantics(
            label: '${descriptions[index]}, ${rule ? 'met' : 'unmet'}',
            excludeSemantics: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  Icon(
                    rule
                        ? Icons.check_circle_outline_rounded
                        : Icons.circle_outlined,
                    size: 15,
                    color: rule ? lime : mist,
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      descriptions[index],
                      style: const TextStyle(fontSize: 11.5, color: mist),
                    ),
                  ),
                ],
              ),
            ),
          ),
        const Padding(
          padding: EdgeInsets.only(top: 4),
          child: Text(
            'Character variety is optional.',
            style: TextStyle(fontSize: 11.5, color: mist),
          ),
        ),
      ],
    );
  }
}

enum AuthFailure {
  invalidInput,
  invalidCredentials,
  serviceUnavailable,
  registrationDisabled,
  confirmationEmailUnavailable,
  networkFailure,
  requestTimeout,
  rateLimited,
  verificationRequired,
  invalidVerificationCode,
  accountDisabled,
  sessionExpired,
  conflict,
  unexpectedFailure,
}

enum AuthCapability {
  signIn,
  registration,
  passwordReset,
  emailVerification,
  guestLinking,
}

typedef SignInRequest = ({String email, String password, bool rememberMe});
typedef RegistrationRequest = ({
  String fullName,
  String username,
  String email,
  String password,
  bool termsAccepted,
});

final class RemoteSession {
  const RemoteSession(this.playerId, this.expiresAt);
  final String playerId;
  final DateTime expiresAt;
}

sealed class AuthResult<T> {
  const AuthResult();
}

final class AuthSuccess<T> extends AuthResult<T> {
  const AuthSuccess(this.value);
  final T value;
}

final class AuthRejected<T> extends AuthResult<T> {
  const AuthRejected(this.failure);
  final AuthFailure failure;
}

abstract interface class AuthRepository {
  Set<AuthCapability> get capabilities;
  Future<AuthResult<RemoteSession>> signIn(SignInRequest request);
  Future<AuthResult<void>> register(RegistrationRequest request);
  Future<AuthResult<void>> requestPasswordReset(String email);
  Future<AuthResult<void>> completePasswordReset(
    String email,
    String code,
    String password,
  );
  Future<AuthResult<RemoteSession?>> restore();
  Future<AuthResult<RemoteSession>> refresh();
  Future<AuthResult<void>> signOut();
  Future<AuthResult<void>> requestEmailVerification();
  Future<AuthResult<void>> resendSignupCode(String email);
  Future<AuthResult<RemoteSession>> verifySignupCode(String email, String code);
  Future<AuthResult<RemoteSession>> linkGuest(String localPlayerId);
}

/// Phase 17 has no remote credentials, endpoints or authenticated session.
class UnavailableAuthRepository implements AuthRepository {
  const UnavailableAuthRepository();

  @override
  Set<AuthCapability> get capabilities => const {};

  Future<AuthResult<T>> _unavailable<T>() async =>
      AuthRejected<T>(AuthFailure.serviceUnavailable);

  @override
  Future<AuthResult<RemoteSession>> signIn(SignInRequest request) =>
      _unavailable();
  @override
  Future<AuthResult<void>> register(RegistrationRequest request) =>
      _unavailable();
  @override
  Future<AuthResult<void>> requestPasswordReset(String email) => _unavailable();
  @override
  Future<AuthResult<void>> completePasswordReset(
    String email,
    String code,
    String password,
  ) => _unavailable();
  @override
  Future<AuthResult<RemoteSession?>> restore() => _unavailable();
  @override
  Future<AuthResult<RemoteSession>> refresh() => _unavailable();
  @override
  Future<AuthResult<void>> signOut() => _unavailable();
  @override
  Future<AuthResult<void>> requestEmailVerification() => _unavailable();
  @override
  Future<AuthResult<void>> resendSignupCode(String email) => _unavailable();
  @override
  Future<AuthResult<RemoteSession>> verifySignupCode(
    String email,
    String code,
  ) => _unavailable();
  @override
  Future<AuthResult<RemoteSession>> linkGuest(String localPlayerId) =>
      _unavailable();
}

abstract final class AuthValidation {
  static String? recoveryCode(String? value) =>
      RegExp(r'^\d{6,10}$').hasMatch(value?.trim() ?? '')
      ? null
      : 'Enter the numeric recovery code from your email.';

  static String? signupCode(String? value) =>
      RegExp(r'^\d{6,10}$').hasMatch(value?.trim() ?? '') ||
          (Uri.tryParse(value?.trim() ?? '')?.scheme == 'https')
      ? null
      : 'Enter the code or paste the original confirmation link.';

  static String? email(String? value) {
    final clean = value?.trim() ?? '';
    if (clean.isEmpty) return 'Enter your email address.';
    if (clean.length > 254 ||
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(clean)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  static String? fullName(String? value) {
    final clean = value?.trim() ?? '';
    if (clean.length < 2 || clean.length > 60 || _control.hasMatch(clean)) {
      return 'Enter a name with 2–60 characters.';
    }
    return null;
  }

  static final _control = RegExp(r'[\x00-\x1F\x7F]');

  static String? username(String? value) =>
      RegExp(r'^[a-zA-Z0-9_]{3,24}$').hasMatch(value?.trim() ?? '')
      ? null
      : 'Use 3–24 letters, numbers, or underscores.';

  static String? loginPassword(String? value) {
    if (value == null || value.isEmpty) return 'Enter your password.';
    return value.length <= 128 ? null : 'Use 128 characters or fewer.';
  }

  static List<bool> passwordRules(String value) => [
    value.length >= 8 && value.length <= 128,
    RegExp(r'[A-Z]').hasMatch(value) && RegExp(r'[a-z]').hasMatch(value),
    RegExp(r'[0-9]').hasMatch(value),
    RegExp(r'[^A-Za-z0-9\s]').hasMatch(value),
  ];

  static String? registrationPassword(String? value) {
    final entered = value ?? '';
    if (loginPassword(entered) case final String problem) return problem;
    if (!passwordRules(entered).first) {
      return 'Use at least 8 characters.';
    }
    return null;
  }

  static String? confirmation(String? value, String password) {
    if (value == null || value.isEmpty) return 'Confirm your password.';
    return value == password ? null : 'Passwords must match.';
  }
}

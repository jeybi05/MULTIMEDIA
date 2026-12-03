import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:supabase/supabase.dart';

import 'auth_repository.dart';
import 'player_presence.dart';

const _url = String.fromEnvironment('ECOSORT_SUPABASE_URL');
const _key = String.fromEnvironment('ECOSORT_SUPABASE_PUBLISHABLE_KEY');
SupabaseClient? mobileSupabase;
RememberedMobileSession? mobileRememberedSession;
bool get mobileSupabaseConfigured => mobileSupabase != null;

Future<void> configureMobileSupabase() async {
  var url = _url;
  var key = _key;
  if (kDebugMode && url.isEmpty && key.isEmpty) {
    try {
      final local = jsonDecode(
        await rootBundle.loadString('assets/branding/supabase.local.json'),
      );
      if (local is Map<String, dynamic>) {
        url = local['ECOSORT_SUPABASE_URL']?.toString() ?? '';
        key = local['ECOSORT_SUPABASE_PUBLISHABLE_KEY']?.toString() ?? '';
      }
    } on FlutterError {
      // Local configuration is optional for offline builds.
    } on FormatException {
      debugPrint('The local EcoSort Supabase configuration is invalid.');
    }
  }
  final endpoint = Uri.tryParse(url);
  if (endpoint?.scheme == 'https' &&
      endpoint!.host.isNotEmpty &&
      key.startsWith('sb_publishable_')) {
    mobileSupabase ??= SupabaseClient(
      url,
      key,
      authOptions: mobileAuthOptions(),
    );
    if (defaultTargetPlatform == TargetPlatform.android) {
      mobileRememberedSession ??= RememberedMobileSession(
        mobileSupabase!,
        endpoint.origin,
      );
    }
  }
}

AuthClientOptions mobileAuthOptions({bool autoRefreshToken = true}) =>
    AuthClientOptions(
      autoRefreshToken: autoRefreshToken,
      pkceAsyncStorage: _MemoryPkceStorage(),
    );

Future<void> signOutMobileAccount() async {
  final client = mobileSupabase;
  if (client == null) return;
  await mobileRememberedSession?.save(null);
  await Future.wait([
    _recordPlayerAccess(client, 'sign_out'),
    sendPlayerPresence(client, foreground: false),
  ]);
  try {
    await client.auth.signOut().timeout(const Duration(seconds: 5));
  } on TimeoutException {
    // The local session has already been removed.
  } on AuthException {
    // GoTrue removes its local session before attempting remote revocation.
  }
}

final class RememberedMobileSession {
  RememberedMobileSession(this.client, this.origin) {
    client.auth.onAuthStateChange.listen((state) {
      if (state.event == AuthChangeEvent.signedOut && _account != null) {
        unawaited(save(null).catchError((Object _) {}));
      } else if (state.event == AuthChangeEvent.tokenRefreshed &&
          state.session?.user.id == _account &&
          _account != null) {
        unawaited(save(state.session).catchError((Object _) {}));
      }
    }, onError: (Object _) {});
  }

  static const _storage = MethodChannel('ecosort/local');
  final SupabaseClient client;
  final String origin;
  String? _account;

  Future<void> save(Session? session) async {
    final value = session == null
        ? null
        : jsonEncode({'origin': origin, 'session': session.toJson()});
    _account = session?.user.id;
    await _storage.invokeMethod<void>('writeRememberedSession', value);
  }

  Future<Session?> restore() async {
    final raw = await _storage.invokeMethod<String>('readRememberedSession');
    if (raw == null) return null;
    final Object? saved;
    try {
      saved = jsonDecode(raw);
    } on FormatException {
      await save(null);
      return null;
    }
    if (saved is! Map<String, dynamic> ||
        saved['origin'] != origin ||
        saved['session'] is! Map<String, dynamic>) {
      await save(null);
      return null;
    }
    try {
      final result = await client.auth.recoverSession(
        jsonEncode(saved['session']),
      );
      await save(result.session);
      return result.session;
    } on AuthException catch (error) {
      if (const {
        'session_not_found',
        'session_expired',
        'refresh_token_not_found',
        'refresh_token_already_used',
        'user_banned',
      }.contains(error.code)) {
        await save(null);
      }
      rethrow;
    }
  }
}

Future<void> recordMobileOnboarding(String accountId, bool skipped) async {
  final client = mobileSupabase;
  if (client == null || client.auth.currentUser?.id != accountId) return;
  try {
    await client
        .rpc(
          skipped
              ? 'ecosort_player_onboarding_skipped'
              : 'ecosort_player_onboarding_completed',
        )
        .timeout(const Duration(seconds: 2));
  } on Exception {
    // Keep the locally saved guide decision usable offline.
  }
}

Future<void> _recordPlayerAccess(SupabaseClient client, String event) async {
  if (client.auth.currentSession == null) return;
  try {
    await client
        .rpc(
          'ecosort_player_access_event',
          params: {'event_name': event, 'app_source': 'Android'},
        )
        .timeout(const Duration(seconds: 2));
  } on Exception {
    // Audit delivery must not block account access when offline or on an older backend.
  }
}

class _MemoryPkceStorage implements GotrueAsyncStorage {
  final _values = <String, String>{};

  @override
  Future<String?> getItem({required String key}) async => _values[key];

  @override
  Future<void> setItem({required String key, required String value}) async {
    _values[key] = value;
  }

  @override
  Future<void> removeItem({required String key}) async {
    _values.remove(key);
  }
}

final class SupabaseAuthRepository extends UnavailableAuthRepository {
  const SupabaseAuthRepository(
    this.client, {
    this.recoveryHttpClient,
    this.rememberedSession,
  });

  final SupabaseClient client;
  final http.Client? recoveryHttpClient;
  final RememberedMobileSession? rememberedSession;

  @override
  Future<AuthResult<RemoteSession?>> restore() => _call(() async {
    final session = await rememberedSession?.restore();
    return session == null ? null : _remoteSession(session);
  });

  @override
  Set<AuthCapability> get capabilities => const {
    AuthCapability.signIn,
    AuthCapability.registration,
    AuthCapability.emailVerification,
    AuthCapability.passwordReset,
  };

  @override
  Future<AuthResult<void>> requestPasswordReset(String email) => _call(() {
    if (AuthValidation.email(email) != null) throw const FormatException();
    return _recover((auth) async {
      try {
        await auth
            .resetPasswordForEmail(email.trim())
            .timeout(const Duration(seconds: 10));
      } on AuthException catch (error) {
        if (error.code != 'user_not_found') rethrow;
      }
    });
  });

  @override
  Future<AuthResult<void>> completePasswordReset(
    String email,
    String code,
    String password,
  ) => _call(() {
    if (AuthValidation.email(email) != null ||
        AuthValidation.recoveryCode(code) != null ||
        AuthValidation.registrationPassword(password) != null) {
      throw const FormatException();
    }
    final address = email.trim();
    return _recover((auth) async {
      final verified = await auth
          .verifyOTP(type: OtpType.recovery, email: address, token: code.trim())
          .timeout(const Duration(seconds: 10));
      if (verified.session == null ||
          verified.user?.email?.toLowerCase() != address.toLowerCase()) {
        throw const AuthException(
          'Invalid recovery session',
          code: 'invalid_token',
        );
      }
      await auth
          .updateUser(UserAttributes(password: password))
          .timeout(const Duration(seconds: 10));
    });
  });

  Future<void> _recover(Future<void> Function(GoTrueClient) operation) async {
    final transport = recoveryHttpClient ?? http.Client();
    final key = client.auth.headers['apikey']!;
    // Isolate the short-lived recovery session from the app's player session.
    final auth = GoTrueClient(
      url: '${Uri.parse(client.rest.url).origin}/auth/v1',
      headers: {'apikey': key, 'Authorization': 'Bearer $key'},
      flowType: AuthFlowType.implicit,
      autoRefreshToken: false,
      httpClient: transport,
    );
    try {
      await operation(auth);
    } finally {
      try {
        if (auth.currentSession != null) {
          await auth
              .signOut(scope: SignOutScope.local)
              .timeout(const Duration(seconds: 2));
        }
      } on Exception {
        // GoTrue clears the isolated local session before remote revocation.
      } finally {
        auth.dispose();
        if (recoveryHttpClient == null) transport.close();
      }
    }
  }

  @override
  Future<AuthResult<void>> register(RegistrationRequest request) =>
      _call(() async {
        await client.auth.signUp(
          email: request.email,
          password: request.password,
          data: {'full_name': request.fullName, 'username': request.username},
        );
        // Registration and sign-in are separate, including when confirmations are disabled.
        if (client.auth.currentSession != null) await client.auth.signOut();
      });

  @override
  Future<AuthResult<RemoteSession>> signIn(SignInRequest request) =>
      _call(() async {
        final result = await client.auth.signInWithPassword(
          email: request.email,
          password: request.password,
        );
        if (result.session != null) {
          try {
            await rememberedSession?.save(
              request.rememberMe ? result.session : null,
            );
          } on PlatformException {
            await client.auth.signOut(scope: SignOutScope.local);
            rethrow;
          }
        }
        return _finishSignIn(result.session);
      });

  @override
  Future<AuthResult<void>> resendSignupCode(String email) => _call(() async {
    await client.auth.resend(type: OtpType.signup, email: email.trim());
  });

  @override
  Future<AuthResult<RemoteSession>> verifySignupCode(
    String email,
    String code,
  ) => _call(() async {
    final input = code.trim();
    final cleanEmail = email.trim();
    final AuthResponse result;
    if (RegExp(r'^\d{6,10}$').hasMatch(input)) {
      result = await client.auth.verifyOTP(
        type: OtpType.email,
        email: cleanEmail,
        token: input,
      );
    } else {
      final tokenHash = _signupLinkToken(input);
      result = await client.auth.verifyOTP(
        type: OtpType.signup,
        tokenHash: tokenHash,
      );
      if (result.session != null &&
          result.user?.email?.toLowerCase() != cleanEmail.toLowerCase()) {
        await client.auth.signOut(scope: SignOutScope.local);
        throw const AuthException(
          'Confirmation email mismatch',
          code: 'invalid_token',
        );
      }
    }
    return _finishSignIn(result.session);
  });

  String _signupLinkToken(String input) {
    final link = Uri.tryParse(input);
    final query = link?.queryParametersAll;
    final tokens = query?['token'];
    final types = query?['type'];
    if (link == null ||
        link.scheme != 'https' ||
        link.host.isEmpty ||
        link.origin != Uri.parse(client.rest.url).origin ||
        link.userInfo.isNotEmpty ||
        link.path != '/auth/v1/verify' ||
        types?.length != 1 ||
        !const {'signup', 'email'}.contains(types?.single) ||
        tokens?.length != 1 ||
        !RegExp(r'^[A-Za-z0-9_-]{32,128}$').hasMatch(tokens!.single)) {
      throw const AuthException(
        'Invalid confirmation link',
        code: 'invalid_token',
      );
    }
    // Keep verification on the configured Auth endpoint and ignore redirect_to.
    return tokens.single;
  }

  Future<RemoteSession> _finishSignIn(Session? session) async {
    if (session == null) {
      throw const AuthException(
        'Session unavailable',
        code: 'session_not_found',
      );
    }
    await _recordPlayerAccess(client, 'sign_in');
    return _remoteSession(session);
  }

  RemoteSession _remoteSession(Session session) => RemoteSession(
    session.user.id,
    DateTime.fromMillisecondsSinceEpoch(
      (session.expiresAt ?? 0) * 1000,
      isUtc: true,
    ),
  );

  Future<AuthResult<T>> _call<T>(Future<T> Function() operation) async {
    try {
      return AuthSuccess(await operation());
    } on TimeoutException {
      return const AuthRejected(AuthFailure.requestTimeout);
    } on FormatException {
      return const AuthRejected(AuthFailure.invalidInput);
    } on http.ClientException {
      return const AuthRejected(AuthFailure.networkFailure);
    } on PlatformException {
      return const AuthRejected(AuthFailure.unexpectedFailure);
    } on AuthException catch (error) {
      return AuthRejected(switch (error.code) {
        'invalid_credentials' => AuthFailure.invalidCredentials,
        'email_not_confirmed' => AuthFailure.verificationRequired,
        'otp_expired' ||
        'otp_disabled' ||
        'invalid_token' => AuthFailure.invalidVerificationCode,
        'user_banned' => AuthFailure.accountDisabled,
        'email_exists' || 'user_already_exists' => AuthFailure.conflict,
        'weak_password' ||
        'same_password' ||
        'validation_failed' ||
        'email_address_invalid' => AuthFailure.invalidInput,
        'over_email_send_rate_limit' ||
        'over_request_rate_limit' => AuthFailure.rateLimited,
        'signup_disabled' => AuthFailure.registrationDisabled,
        'email_address_not_authorized' =>
          AuthFailure.confirmationEmailUnavailable,
        _ when error is AuthRetryableFetchException =>
          AuthFailure.networkFailure,
        _ => AuthFailure.unexpectedFailure,
      });
    }
  }
}

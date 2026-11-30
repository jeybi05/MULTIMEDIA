import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:supabase/supabase.dart';

import 'auth_repository.dart';

const _url = String.fromEnvironment('ECOSORT_SUPABASE_URL');
const _key = String.fromEnvironment('ECOSORT_SUPABASE_PUBLISHABLE_KEY');
SupabaseClient? mobileSupabase;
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
  }
}

AuthClientOptions mobileAuthOptions({bool autoRefreshToken = true}) =>
    AuthClientOptions(
      autoRefreshToken: autoRefreshToken,
      pkceAsyncStorage: _MemoryPkceStorage(),
    );

Future<void> signOutMobileAccount() async {
  try {
    await mobileSupabase?.auth.signOut().timeout(const Duration(seconds: 5));
  } on TimeoutException {
    // The local session has already been removed.
  } on AuthException {
    // GoTrue removes its local session before attempting remote revocation.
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
  const SupabaseAuthRepository(this.client);

  final SupabaseClient client;

  @override
  Set<AuthCapability> get capabilities => const {
    AuthCapability.signIn,
    AuthCapability.registration,
  };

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
        final session = result.session;
        if (session == null) {
          throw const AuthException(
            'Session unavailable',
            code: 'session_not_found',
          );
        }
        return RemoteSession(
          session.user.id,
          DateTime.fromMillisecondsSinceEpoch(
            (session.expiresAt ?? 0) * 1000,
            isUtc: true,
          ),
        );
      });

  Future<AuthResult<T>> _call<T>(Future<T> Function() operation) async {
    try {
      return AuthSuccess(await operation());
    } on AuthException catch (error) {
      return AuthRejected(switch (error.code) {
        'invalid_credentials' => AuthFailure.invalidCredentials,
        'email_not_confirmed' => AuthFailure.verificationRequired,
        'user_banned' => AuthFailure.accountDisabled,
        'email_exists' || 'user_already_exists' => AuthFailure.conflict,
        'weak_password' ||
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

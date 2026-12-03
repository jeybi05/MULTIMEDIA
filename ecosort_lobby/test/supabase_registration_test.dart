import 'dart:convert';

import 'package:ecosort/expedition/auth_repository.dart';
import 'package:ecosort/expedition/supabase_auth_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase/supabase.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Remember me restores only the opted-in account and clears on sign-out',
    () async {
      const endpoint = 'https://test.example';
      const storage = MethodChannel('ecosort/local');
      String? saved;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(storage, (call) async {
        if (call.method == 'readRememberedSession') return saved;
        expect(call.method, 'writeRememberedSession');
        saved = call.arguments as String?;
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(storage, null));
      SupabaseClient createClient() {
        final client = SupabaseClient(
          endpoint,
          'sb_publishable_test',
          authOptions: mobileAuthOptions(autoRefreshToken: false),
          httpClient: MockClient((request) async {
            if (request.url.path == '/auth/v1/logout') {
              return http.Response('', 204, request: request);
            }
            final body = switch (request.url.path) {
              '/auth/v1/token' => {
                'access_token': 'fake-token',
                'refresh_token': 'fake-refresh',
                'token_type': 'bearer',
                'user': {
                  'id': 'player-id',
                  'aud': 'authenticated',
                  'created_at': '2026-12-02T00:00:00Z',
                },
              },
              '/rest/v1/rpc/ecosort_player_access_event' => null,
              _ => fail('Unexpected test request'),
            };
            return http.Response(
              jsonEncode(body),
              200,
              request: request,
              headers: {'content-type': 'application/json'},
            );
          }),
        );
        addTearDown(client.dispose);
        return client;
      }

      final client = createClient();
      final repository = SupabaseAuthRepository(
        client,
        rememberedSession: RememberedMobileSession(client, endpoint),
      );
      const email = 'player@example.test';
      const password = 'test-password';
      expect(
        await repository.signIn((
          email: email,
          password: password,
          rememberMe: true,
        )),
        isA<AuthSuccess<RemoteSession>>(),
      );
      expect(saved, isNotNull);
      expect(saved, isNot(contains(password)));

      final reopenedClient = createClient();
      final reopened = SupabaseAuthRepository(
        reopenedClient,
        rememberedSession: RememberedMobileSession(reopenedClient, endpoint),
      );
      final restored = await reopened.restore();
      expect(restored, isA<AuthSuccess<RemoteSession?>>());
      expect(reopenedClient.auth.currentUser?.id, 'player-id');

      await reopenedClient.auth.signOut();
      await pumpEventQueue();
      expect(saved, isNull);
      expect(
        await repository.signIn((
          email: email,
          password: password,
          rememberMe: false,
        )),
        isA<AuthSuccess<RemoteSession>>(),
      );
      expect(saved, isNull);
    },
  );

  test(
    'unknown recovery address gets the same result without signup',
    () async {
      const email = 'unknown@example.test';
      final paths = <String>[];
      final transport = MockClient((request) async {
        paths.add(request.url.path);
        expect(jsonDecode(request.body), containsPair('email', email));
        return http.Response(
          '{"error_code":"user_not_found","msg":"User not found"}',
          404,
          headers: {'content-type': 'application/json'},
        );
      });
      final client = SupabaseClient(
        'https://test.example',
        'sb_publishable_test',
        authOptions: mobileAuthOptions(autoRefreshToken: false),
        httpClient: MockClient(
          (_) async => fail('Unexpected shared auth request'),
        ),
      );
      addTearDown(client.dispose);
      addTearDown(transport.close);
      final repository = SupabaseAuthRepository(
        client,
        recoveryHttpClient: transport,
      );

      expect(
        await repository.requestPasswordReset(email),
        isA<AuthSuccess<void>>(),
      );
      expect(client.auth.currentSession, isNull);
      expect(paths, ['/auth/v1/recover']);
    },
  );

  test('resets a password with an isolated numeric recovery session', () async {
    const email = 'qa@example.test';
    final paths = <String>[];
    final user = {
      'id': 'recovery-player',
      'email': email,
      'aud': 'authenticated',
      'created_at': '2026-12-02T00:00:00Z',
    };
    const token = 'eyJhbGciOiJIUzI1NiJ9.eyJleHAiOjQxMDI0NDQ4MDB9.test';
    final transport = MockClient((request) async {
      final path = request.url.path;
      paths.add(path);
      expect(request.url.queryParameters['redirect_to'], isNull);
      final data = request.body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(request.body) as Map<String, dynamic>;
      final Object result;
      switch (path) {
        case '/auth/v1/recover':
          expect(data['email'], email);
          expect(data['code_challenge'], isNull);
          result = {};
        case '/auth/v1/verify':
          expect(data, containsPair('email', email));
          expect(data, containsPair('type', 'recovery'));
          if (data['token'] == '111111') {
            return http.Response(
              '{"error_code":"otp_expired","msg":"Expired code"}',
              403,
              headers: {'content-type': 'application/json'},
            );
          }
          expect(data['token'], '123456');
          result = {
            'access_token': token,
            'refresh_token': 'fixture-refresh-token',
            'token_type': 'bearer',
            'expires_in': 3600,
            'user': user,
          };
        case '/auth/v1/user':
          expect(request.method, 'PUT');
          expect(request.headers['authorization'], 'Bearer $token');
          expect(data['password'], 'FixturePassword1!');
          result = user;
        case '/auth/v1/logout':
          expect(request.url.queryParameters['scope'], 'local');
          expect(request.headers['authorization'], 'Bearer $token');
          result = {};
        default:
          fail('Unexpected auth request to $path');
      }
      return http.Response(
        jsonEncode(result),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final client = SupabaseClient(
      'https://test.example',
      'sb_publishable_test',
      authOptions: mobileAuthOptions(autoRefreshToken: false),
      httpClient: MockClient(
        (_) async => fail('Shared session must stay isolated'),
      ),
    );
    addTearDown(client.dispose);
    addTearDown(transport.close);
    final repo = SupabaseAuthRepository(client, recoveryHttpClient: transport);
    expect(await repo.requestPasswordReset(email), isA<AuthSuccess<void>>());
    expect(await repo.requestPasswordReset(email), isA<AuthSuccess<void>>());
    expect(
      await repo.completePasswordReset(email, '111111', 'FixturePassword1!'),
      isA<AuthRejected<void>>().having(
        (result) => result.failure,
        'failure',
        AuthFailure.invalidVerificationCode,
      ),
    );
    expect(
      await repo.completePasswordReset(email, '123456', 'FixturePassword1!'),
      isA<AuthSuccess<void>>(),
    );
    expect(client.auth.currentSession, isNull);
    expect(paths, [
      '/auth/v1/recover',
      '/auth/v1/recover',
      '/auth/v1/verify',
      '/auth/v1/verify',
      '/auth/v1/user',
      '/auth/v1/logout',
    ]);
  });

  test('verifies the original signup link through Supabase without following its redirect', () async {
    final token = 'a' * 56;
    final calls = <String>[];
    final client = SupabaseClient(
      'https://test.example',
      'sb_publishable_test',
      authOptions: mobileAuthOptions(autoRefreshToken: false),
      httpClient: MockClient((request) async {
        calls.add(request.url.path);
        final Object? body;
        if (request.url.path == '/auth/v1/verify') {
          expect(request.method, 'POST');
          expect(request.url.host, 'test.example');
          final payload = jsonDecode(request.body) as Map<String, dynamic>;
          expect(payload['type'], 'signup');
          expect(payload['token_hash'], token);
          expect(payload['redirect_to'], isNull);
          body = {
            'access_token': 'test-verified-session',
            'refresh_token': 'test-verified-refresh',
            'token_type': 'bearer',
            'expires_in': 3600,
            'user': {
              'id': 'player-id',
              'email': 'player@example.test',
              'aud': 'authenticated',
              'created_at': '2026-12-02T00:00:00Z',
            },
          };
        } else {
          expect(request.url.path, '/rest/v1/rpc/ecosort_player_access_event');
          body = null;
        }
        return http.Response(
          jsonEncode(body),
          200,
          request: request,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    addTearDown(client.dispose);
    final repository = SupabaseAuthRepository(client);
    const email = 'player@example.test';
    expect(
      await repository.verifySignupCode(
        email,
        'https://other.example/auth/v1/verify?type=email&token=$token',
      ),
      isA<AuthRejected<RemoteSession>>(),
    );
    expect(calls, isEmpty);
    final result = await repository.verifySignupCode(
      email,
      'https://test.example/auth/v1/verify?type=signup&token=$token&redirect_to=http%3A%2F%2Flocalhost%3A3000',
    );
    expect(
      result,
      isA<AuthSuccess<RemoteSession>>().having(
        (result) => result.value.playerId,
        'player ID',
        'player-id',
      ),
    );
    expect(calls, [
      '/auth/v1/verify',
      '/rest/v1/rpc/ecosort_player_access_event',
    ]);
  });

  test(
    'resends a signup code and verifies it without a browser redirect',
    () async {
      final paths = <String>[];
      final client = SupabaseClient(
        'https://test.example',
        'sb_publishable_test',
        authOptions: mobileAuthOptions(autoRefreshToken: false),
        httpClient: MockClient((request) async {
          final path = request.url.path;
          paths.add(path);
          if (path == '/auth/v1/resend' || path == '/auth/v1/verify') {
            final data = jsonDecode(request.body) as Map<String, dynamic>;
            expect(data['email'], 'player@example.test');
            expect(request.url.queryParameters['redirect_to'], isNull);
            if (path == '/auth/v1/resend') {
              expect(data['type'], 'signup');
            } else {
              expect(data['type'], 'email');
              expect(data['token'], '123456');
              return http.Response(
                '{"error_code":"otp_expired","msg":"Expired code"}',
                403,
                headers: {'content-type': 'application/json'},
              );
            }
          }
          return http.Response(
            '{}',
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      addTearDown(client.dispose);
      final repository = SupabaseAuthRepository(client);
      expect(
        await repository.resendSignupCode('player@example.test'),
        isA<AuthSuccess<void>>(),
      );
      final result = await repository.verifySignupCode(
        'player@example.test',
        '123456',
      );
      expect(
        result,
        isA<AuthRejected<RemoteSession>>().having(
          (value) => value.failure,
          'failure',
          AuthFailure.invalidVerificationCode,
        ),
      );
      expect(client.auth.currentSession, isNull);
      expect(paths, ['/auth/v1/resend', '/auth/v1/verify']);
    },
  );

  test('Android submits access events using the signed-in session', () async {
    final events = <String>[];
    final client = SupabaseClient(
      'https://test.example',
      'sb_publishable_test',
      authOptions: mobileAuthOptions(autoRefreshToken: false),
      httpClient: MockClient((request) async {
        final Object? body;
        switch (request.url.path) {
          case '/auth/v1/token':
            body = {
              'access_token': 'test-player-session',
              'refresh_token': 'test-player-refresh',
              'token_type': 'bearer',
              'expires_in': 3600,
              'user': {
                'id': 'player-id',
                'aud': 'authenticated',
                'created_at': '2026-12-02T00:00:00Z',
              },
            };
          case '/rest/v1/rpc/ecosort_player_access_event':
            expect(
              request.headers['authorization'],
              'Bearer test-player-session',
            );
            final args = jsonDecode(request.body) as Map<String, Object?>;
            expect(args['app_source'], 'Android');
            events.add(args['event_name'] as String);
            body = null;
          case '/rest/v1/rpc/ecosort_player_presence':
            expect(
              request.headers['authorization'],
              'Bearer test-player-session',
            );
            expect(jsonDecode(request.body), {'foreground': false});
            events.add('clear_presence');
            body = null;
          case '/auth/v1/logout':
            events.add('logout');
            return http.Response('', 204, request: request);
          default:
            throw StateError('Unexpected auth request');
        }
        return http.Response(
          jsonEncode(body),
          200,
          request: request,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    final previous = mobileSupabase;
    mobileSupabase = client;
    addTearDown(() async {
      mobileSupabase = previous;
      await client.dispose();
    });
    final result = await SupabaseAuthRepository(client).signIn((
      email: 'player@example.test',
      password: 'test-password',
      rememberMe: false,
    ));
    expect(result, isA<AuthSuccess<RemoteSession>>());
    await signOutMobileAccount();
    expect(events.first, 'sign_in');
    expect(events.last, 'logout');
    expect(
      events.sublist(1, events.length - 1),
      unorderedEquals(['sign_out', 'clear_presence']),
    );
  });

  test('registration sends player details to Supabase Auth', () async {
    final client = SupabaseClient(
      'https://test.example',
      'sb_publishable_test',
      authOptions: mobileAuthOptions(autoRefreshToken: false),
      httpClient: MockClient((request) async {
        expect(request.url.path, '/auth/v1/signup');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['email'], 'player@example.test');
        expect(body['data'], {
          'full_name': 'Test Player',
          'username': 'test_player',
        });
        return http.Response(
          '{"id":"player-id","created_at":"2026-11-29T00:00:00Z"}',
          200,
          request: request,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    addTearDown(client.dispose);
    final auth = SupabaseAuthRepository(client);
    final result = await auth.register((
      fullName: 'Test Player',
      username: 'test_player',
      email: 'player@example.test',
      password: 'test-password',
      termsAccepted: true,
    ));
    expect(result, isA<AuthSuccess<void>>());
    expect(client.auth.currentSession, isNull);
  });

  test(
    'signup email restrictions are distinct from an unconfigured build',
    () async {
      final client = SupabaseClient(
        'https://test.example',
        'sb_publishable_test',
        authOptions: mobileAuthOptions(autoRefreshToken: false),
        httpClient: MockClient(
          (request) async => http.Response(
            '{"error_code":"email_address_not_authorized","msg":"Email address not authorized"}',
            403,
            request: request,
            headers: {'content-type': 'application/json'},
          ),
        ),
      );
      addTearDown(client.dispose);
      final result = await SupabaseAuthRepository(client).register((
        fullName: 'Test Player',
        username: 'test_player',
        email: 'player@example.test',
        password: 'test-password',
        termsAccepted: true,
      ));
      expect(
        result,
        isA<AuthRejected<void>>().having(
          (result) => result.failure,
          'failure',
          AuthFailure.confirmationEmailUnavailable,
        ),
      );
    },
  );
}

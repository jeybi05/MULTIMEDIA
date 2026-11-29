import 'dart:convert';

import 'package:ecosort/expedition/auth_repository.dart';
import 'package:ecosort/expedition/supabase_auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase/supabase.dart';

void main() {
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

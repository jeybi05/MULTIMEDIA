import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_application_1/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  for (final allowed in [true, false]) {
    testWidgets(
      'a restored tab session requires verified admin access ($allowed)',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 1000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var checks = 0;
        final client = (await tester.runAsync(
          () async => SupabaseClient(
            'https://auth.example.test',
            'sb_publishable_test',
            authOptions: const AuthClientOptions(autoRefreshToken: false),
            httpClient: MockClient((request) async {
              final isAccessCheck = request.url.path.endsWith(
                '/ecosort_quiz_admin_bank',
              );
              if (isAccessCheck) checks++;
              return http.Response(
                jsonEncode(isAccessCheck ? {'canEdit': allowed} : {}),
                200,
                request: request,
                headers: {'content-type': 'application/json'},
              );
            }),
          ),
        ))!;
        addTearDown(client.dispose);
        final expiry = DateTime.now().add(const Duration(hours: 1));
        final claims = base64Url
            .encode(
              utf8.encode(
                jsonEncode({'exp': expiry.millisecondsSinceEpoch ~/ 1000}),
              ),
            )
            .replaceAll('=', '');
        await client.auth.recoverSession(
          jsonEncode({
            'access_token': 'eyJhbGciOiJIUzI1NiJ9.$claims.fixture',
            'refresh_token': 'mock-refresh-token',
            'token_type': 'bearer',
            'user': {'id': 'qa-admin', 'created_at': '2026-11-30T00:00:00Z'},
          }),
        );
        await tester.pumpWidget(
          MyApp(supabase: client, startAtAdmin: true, autoAnimate: false),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(checks, 1);
        expect(
          find.byType(AdminDashboard),
          allowed ? findsOneWidget : findsNothing,
        );
        if (allowed) {
          await tester.runAsync(
            () => client.auth.signOut().timeout(const Duration(seconds: 3)),
          );
          for (var frame = 0; frame < 6; frame++) {
            await tester.pump(const Duration(milliseconds: 200));
          }
          expect(find.byType(AdminDashboard), findsNothing);
        }
        expect(find.byType(TextFormField), findsAtLeastNWidgets(2));
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}

import 'dart:convert';

import 'package:ecosort/home/mobile_announcements.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase/supabase.dart';

void main() {
  testWidgets(
    'lobby filters expired notices and retains valid content offline',
    (tester) async {
      var offline = false;
      var requests = 0;
      final client = (await tester.runAsync(
        () async => SupabaseClient(
          'https://test.example',
          'sb_publishable_test',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
          httpClient: MockClient((request) async {
            expect(request.url.path, '/rest/v1/rpc/ecosort_content_read');
            expect(jsonDecode(request.body), {'channel': 'mobile'});
            requests++;
            if (offline) {
              return http.Response(
                '{"message":"Offline"}',
                503,
                request: request,
                headers: {'content-type': 'application/json'},
              );
            }
            return http.Response(
              jsonEncode({
                'serverTime': '2026-12-01T12:00:00Z',
                'announcements': [
                  {
                    'id': 'active',
                    'title': 'Reef cleanup',
                    'message': 'Meet at the sorting station.',
                    'expiresAt': '2026-12-01T12:10:00Z',
                  },
                  {
                    'id': 'expired',
                    'title': 'Expired workshop',
                    'message': 'Closed.',
                    'expiresAt': '2026-12-01T11:59:00Z',
                  },
                ],
              }),
              200,
              request: request,
              headers: {'content-type': 'application/json'},
            );
          }),
        ),
      ))!;
      addTearDown(client.dispose);

      Future<void> showHome(bool active) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: MobileAnnouncements(client: client, active: active),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await showHome(true);
      expect(requests, 1);
      expect(find.text('Reef cleanup'), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      await tester.tap(find.text('Reef cleanup'));
      await tester.pumpAndSettle();
      expect(find.text('Outpost Notices'), findsOneWidget);
      expect(find.text('Expired workshop'), findsNothing);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      offline = true;
      await showHome(false);
      await showHome(true);
      expect(requests, 2);
      expect(find.text('Reef cleanup'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_application_1/main.dart' show AdminNotificationButton;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  testWidgets('bell polls the admin inbox and clears the badge after reading', (
    tester,
  ) async {
    var newNotice = false;
    var read = false;
    var openedAudit = false;
    var clearFails = true;
    final client = (await tester.runAsync(
      () async => SupabaseClient(
        'https://notifications.example.test',
        'sb_publishable_test',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient((request) async {
          final params = jsonDecode(request.body) as Map;
          expect(params['inbox'], 'admin');
          final markRead = request.url.path.endsWith(
            '/ecosort_notification_read',
          );
          if (request.url.path.endsWith('/ecosort_notifications_clear')) {
            if (clearFails) {
              return http.Response(
                '{"message":"Unavailable","code":"42501"}',
                403,
                request: request,
                headers: {'content-type': 'application/json'},
              );
            }
            newNotice = false;
          }
          if (markRead) {
            expect(params['notice_id'], 'qa-event');
            read = true;
          }
          return http.Response(
            markRead
                ? ''
                : jsonEncode([
                    if (newNotice)
                      {
                        'id': 'qa-event',
                        'is_read': read,
                        'title': 'Player purchase',
                        'body': 'QA purchase',
                        'created_at': '2026-12-02T00:00:00Z',
                      },
                  ]),
            markRead ? 204 : 200,
            request: request,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    ))!;
    addTearDown(client.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AdminNotificationButton(
            client: client,
            openAudit: () => openedAudit = true,
            showLabel: true,
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byIcon(Icons.notifications_none_rounded), findsOneWidget);
    expect(find.text('New notifications'), findsNothing);

    newNotice = true;
    await tester.pump(const Duration(seconds: 30));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.notifications_active_rounded), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('New notifications'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.notifications_active_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear all'));
    await tester.pumpAndSettle();
    expect(
      find.text('Could not clear notifications. Try again.'),
      findsOneWidget,
    );
    expect(find.text('Player purchase'), findsOneWidget);
    clearFails = false;
    await tester.tap(find.text('Clear all'));
    await tester.pumpAndSettle();
    expect(find.text('No recent notifications.'), findsOneWidget);
    expect(find.text('New notifications'), findsNothing);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    newNotice = true;
    await tester.pump(const Duration(seconds: 30));
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.notifications_active_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Player purchase'));
    await tester.pumpAndSettle();
    expect(openedAudit, isTrue);
    expect(find.text('New notifications'), findsNothing);
    expect(find.byIcon(Icons.notifications_none_rounded), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

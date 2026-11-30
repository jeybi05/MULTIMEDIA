import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_application_1/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  testWidgets('App Versions reads the release and opens Downloads', (
    tester,
  ) async {
    setViewport(tester);
    final client = (await tester.runAsync(
      () async => makeClient((request) {
        if (request.url.path.endsWith('/ecosort_operations_admin')) {
          return {
            'settings': {'minimum_android_version': '1.0.0'},
            'release': {'version': '2.1.0', 'notes': 'New island mission.'},
          };
        }
        return {};
      }),
    ))!;
    addTearDown(client.dispose);
    await tester.pumpWidget(
      MaterialApp(home: AdminDashboard(supabase: client)),
    );
    await tester.pumpAndSettle();

    final settings = find.text('System Settings');
    await tester.ensureVisible(settings);
    await tester.tap(settings);
    await tester.pumpAndSettle();
    expect(find.text('Support'), findsOneWidget);
    await tester.tap(find.text('App Versions'));
    await tester.pumpAndSettle();
    expect(find.text('Version 2.1.0'), findsOneWidget);
    expect(find.text('New island mission.'), findsOneWidget);
    expect(find.text('1.0.0 (advisory)'), findsOneWidget);

    await tester.tap(find.text('Manage Downloads'));
    await tester.pumpAndSettle();
    expect(find.text('Content Management'), findsWidgets);
    expect(find.text('Downloads'), findsWidgets);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'website shows published content and launches only the approved release',
    (tester) async {
      setViewport(tester);
      final urls = <String>[];
      const launcher = MethodChannel('plugins.flutter.io/url_launcher');
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(launcher, (call) async {
        urls.add(call.arguments['url'] as String);
        return true;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(launcher, null));
      const url = 'https://releases.example.test/ecosort.apk';
      var releasePublished = false;
      final client = (await tester.runAsync(
        () async => makeClient((request) {
          if (request.url.path.endsWith('/ecosort_content_read')) {
            expect(jsonDecode(request.body), {'channel': 'website'});
            return {
              'serverTime': '2026-12-01T12:00:00Z',
              'website': {'intro': 'Learn at the reef station.'},
              'announcements': [
                {
                  'id': 'active',
                  'title': 'Reef cleanup',
                  'message': 'Join the education station.',
                },
                {
                  'id': 'expired',
                  'title': 'Expired notice',
                  'message': 'Closed',
                  'expiresAt': '2026-12-01T11:00:00Z',
                },
              ],
              'download': releasePublished
                  ? {
                      'url': url,
                      'version': '2.1.0',
                      'notes': 'New island mission.',
                      'sha256': 'c' * 64,
                    }
                  : null,
            };
          }
          return {};
        }),
      ))!;
      addTearDown(client.dispose);
      await tester.pumpWidget(
        MaterialApp(home: PublicHomePage(supabase: client, autoAnimate: false)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Learn at the reef station.'), findsOneWidget);
      expect(find.text('Reef cleanup'), findsOneWidget);
      expect(find.text('Expired notice'), findsNothing);
      final download = find.byKey(const ValueKey('hero-download-button'));
      await tester.ensureVisible(download);
      await tester.tap(download);
      await tester.pumpAndSettle();
      expect(
        find.text('An official Android release is not available yet.'),
        findsOneWidget,
      );
      expect(find.text('Download Android APK'), findsNothing);
      await tester.tap(find.widgetWithText(TextButton, 'Close'));
      await tester.pumpAndSettle();

      releasePublished = true;
      await tester.tap(download);
      await tester.pumpAndSettle();
      expect(find.text('Android version 2.1.0'), findsOneWidget);
      expect(find.text('New island mission.'), findsOneWidget);
      await tester.tap(find.text('Download Android APK'));
      await tester.pumpAndSettle();
      expect(urls, [url]);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'dashboard announcement action creates a preview and saves a draft',
    (tester) async {
      setViewport(tester);
      Map<String, Object?>? saved;
      final client = (await tester.runAsync(
        () async => makeClient((request) {
          if (request.url.path.endsWith('/ecosort_content_admin')) {
            return {
              'entries': [
                if (saved != null)
                  {
                    'id': 'draft-id',
                    'kind': 'announcement',
                    'revision': 1,
                    if (saved!['operation'] == 'publish')
                      'published': saved!['payload']
                    else
                      'draft': saved!['payload'],
                  },
              ],
              'media': [],
              'activity': [],
            };
          }
          if (request.url.path.endsWith('/ecosort_content_save')) {
            saved = jsonDecode(request.body) as Map<String, Object?>;
            return {'id': 'draft-id'};
          }
          if (request.url.path.endsWith('/ecosort_admin_dashboard')) {
            return {'summary': {}, 'charts': {}, 'activity': {}};
          }
          return {};
        }),
      ))!;
      addTearDown(client.dispose);
      await tester.pumpWidget(
        MaterialApp(home: AdminDashboard(supabase: client)),
      );
      await tester.pumpAndSettle();
      final action = find.text('Publish Announcement');
      await tester.ensureVisible(action);
      await tester.tap(action);
      await tester.pumpAndSettle();
      await tester.tap(find.text('New Announcement'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Title'),
        'Reef cleanup test',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Message'),
        'Gather at the outpost.',
      );
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(TextButton, 'Preview'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Content Preview'), findsOneWidget);
      expect(find.text('Gather at the outpost.'), findsWidgets);
      await tester.tap(find.widgetWithText(TextButton, 'Close').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save Draft'));
      await tester.pumpAndSettle();
      expect(saved?['operation'], 'draft');
      expect((saved?['payload'] as Map?)?['title'], 'Reef cleanup test');
      expect(find.text('Reef cleanup test'), findsOneWidget);
      expect(find.textContaining('Draft ·'), findsOneWidget);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Edit'));
      await tester.pumpAndSettle();
      final expiration = find.byKey(const ValueKey('announcement-expiration'));
      await tester.ensureVisible(expiration);
      await tester.tap(expiration);
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'OK').last);
      await tester.pumpAndSettle();
      expect(find.byType(TimePickerDialog), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'OK').last);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Publish'));
      await tester.pumpAndSettle();
      expect(saved?['operation'], 'publish');
      expect(saved?['expected_revision'], 1);
      final payload = saved?['payload'] as Map;
      final philippineToday = DateTime.now().toUtc().add(
        const Duration(hours: 8),
      );
      expect(payload['startsAt'], isNull);
      expect(
        payload['expiresAt'],
        DateTime.utc(
          philippineToday.year,
          philippineToday.month,
          philippineToday.day,
          15,
          59,
        ).toIso8601String(),
      );
      expect(find.textContaining('Published'), findsWidgets);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}

void setViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(1280, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

SupabaseClient makeClient(
  Map<String, Object?> Function(http.Request) respond,
) => SupabaseClient(
  'https://test.example',
  'sb_publishable_test',
  authOptions: const AuthClientOptions(autoRefreshToken: false),
  httpClient: MockClient(
    (request) async => http.Response(
      jsonEncode(respond(request)),
      200,
      headers: {'content-type': 'application/json'},
      request: request,
    ),
  ),
);

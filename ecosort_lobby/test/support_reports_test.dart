import 'dart:convert';

import 'package:ecosort/data/local_sorting_progress.dart';
import 'package:ecosort/expedition/supabase_auth_repository.dart';
import 'package:ecosort/home/player_notifications_screen.dart';
import 'package:ecosort/settings/data/local_settings_repository.dart';
import 'package:ecosort/settings/models/settings_defaults.dart';
import 'package:ecosort/settings/outpost_control_center_flow.dart';
import 'package:ecosort/theme/game_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase/supabase.dart';

void main() {
  const player = '70000000-0000-4000-8000-000000000001';
  const reference = '70000000-0000-4000-8000-000000000002';

  void screenSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  SupabaseClient supportClient(
    Object? Function(http.Request) submit, {
    int Function()? status,
  }) => SupabaseClient(
    'https://test.example',
    'sb_publishable_test',
    authOptions: mobileAuthOptions(autoRefreshToken: false),
    httpClient: MockClient((request) async {
      final Object? response;
      final int code;
      if (request.url.path == '/auth/v1/token') {
        response = {
          'access_token': 'test-support-session',
          'refresh_token': 'test-support-refresh',
          'token_type': 'bearer',
          'expires_in': 3600,
          'user': {
            'id': player,
            'aud': 'authenticated',
            'created_at': '2026-12-02T00:00:00Z',
          },
        };
        code = 200;
      } else if (request.url.path.startsWith('/rest/v1/rpc/')) {
        response = submit(request);
        code = status?.call() ?? 200;
      } else {
        throw StateError('Unexpected test request.');
      }
      return http.Response(
        jsonEncode(response),
        code,
        headers: {'content-type': 'application/json'},
        request: request,
      );
    }),
  );

  Future<void> openHelp(WidgetTester tester, {String? playerId}) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: GameTheme.data,
        home: OutpostControlCenterFlow(
          storage: InMemorySettingsStorage(),
          initialSettings: SettingsDefaults.initial,
          progress: LocalSortingProgress(
            const AndroidSortingProgressStorage('support-test'),
            ecoPlayer: playerId,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final help = find.text('Help & Support');
    await tester.scrollUntilVisible(help, 250);
    await tester.tap(help);
    await tester.pumpAndSettle();
    expect(find.text('Send Feedback'), findsOneWidget);
    expect(find.text('Report a Bug'), findsOneWidget);
  }

  Future<void> press(WidgetTester tester, String text) async {
    final button = find.text(text);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Android notification bell tracks unread counts and clearing the inbox',
    (tester) async {
      screenSize(tester);
      Map<String, Object?>? marked;
      var notices = <Map<String, Object?>>[
        {
          'id': 'notice:1',
          'title': 'Training update',
          'body': 'Practice is ready.',
          'is_read': false,
        },
      ];
      final client = (await tester.runAsync(() async {
        final client = supportClient((request) {
          final params = jsonDecode(request.body) as Map<String, Object?>;
          expect(params['inbox'], 'player');
          switch (request.url.path.split('/').last) {
            case 'ecosort_notifications':
              return notices;
            case 'ecosort_notification_read':
              marked = params;
              notices.single['is_read'] = true;
              return null;
            case 'ecosort_notifications_clear':
              notices = [];
              return notices;
            default:
              throw StateError('Unexpected notification request');
          }
        });
        await client.auth.signInWithPassword(
          email: 'player@example.test',
          password: 'test-password',
        );
        return client;
      }))!;
      addTearDown(client.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: GameTheme.data,
          home: Scaffold(
            body: PlayerNotificationButton(client: client, playerId: player),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('1'), findsOneWidget);
      await tester.tap(find.byTooltip('1 unread notification'));
      await tester.pumpAndSettle();
      await press(tester, 'Training update');
      expect(marked, {'inbox': 'player', 'notice_id': 'notice:1'});
      expect(find.byType(SelectableText), findsOneWidget);
      await press(tester, 'Close');
      expect(find.byIcon(Icons.notifications_none), findsOneWidget);
      await press(tester, 'Clear all');
      expect(find.text('No recent notifications.'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byTooltip('Notifications'), findsOneWidget);
      notices = [
        {
          'id': 'notice:2',
          'title': 'New training update',
          'body': 'A new session is ready.',
          'is_read': false,
        },
      ];
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(seconds: 30));
      await tester.pumpAndSettle();
      expect(find.byTooltip('1 unread notification'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('Android bug report retries with the same request key', (
    tester,
  ) async {
    screenSize(tester);
    final submissions = <Map<String, Object?>>[];
    final client = (await tester.runAsync(() async {
      final client = supportClient((request) {
        expect(request.headers['authorization'], 'Bearer test-support-session');
        submissions.add(jsonDecode(request.body) as Map<String, Object?>);
        return submissions.length == 1
            ? {'code': 'XX000', 'message': 'Response unavailable'}
            : reference;
      }, status: () => submissions.length == 1 ? 500 : 200);
      await client.auth.signInWithPassword(
        email: 'support-player@example.test',
        password: 'test-password',
      );
      return client;
    }))!;
    final previous = mobileSupabase;
    mobileSupabase = client;
    addTearDown(() async {
      mobileSupabase = previous;
      await client.dispose();
    });
    await openHelp(tester, playerId: player);
    await press(tester, 'Report a Bug');
    await press(tester, 'Send report');
    expect(submissions, isEmpty);
    expect(find.text('Enter 5–100 characters.'), findsOneWidget);

    for (final (key, value) in const [
      ('support-subject', ' Maze touch controls freeze '),
      ('support-details', '  Touch stopped working after resuming the maze.  '),
    ]) {
      final field = find.byKey(ValueKey(key));
      await tester.ensureVisible(field);
      await tester.enterText(field, value);
    }
    final game = find.byKey(const ValueKey('support-game'));
    await tester.ensureVisible(game);
    await tester.tap(game);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Living Maze').last);
    await tester.pumpAndSettle();
    await press(tester, 'Send report');
    expect(submissions, hasLength(1));
    expect(find.textContaining('Could not confirm delivery.'), findsOneWidget);
    expect(
      tester
          .widget<TextFormField>(find.byKey(const ValueKey('support-subject')))
          .enabled,
      isFalse,
    );
    await press(tester, 'Retry submission');

    expect(submissions, hasLength(2));
    expect(submissions.last, submissions.first);
    expect(submissions.last, {
      'expected_player': player,
      'request_key': matches(RegExp(r'^[a-f0-9-]{36}$')),
      'report_kind': 'bug',
      'subject': 'Maze touch controls freeze',
      'description': 'Touch stopped working after resuming the maze.',
      'game_mode': 'maze',
      'version_label': null,
    });
    expect(find.text('Report sent'), findsOneWidget);
    expect(find.text(reference), findsOneWidget);
    await press(tester, 'Done');
    final helpList = find.byKey(const ValueKey('help-support-list'));
    expect(helpList, findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Send Feedback'),
      -180,
      scrollable: find.descendant(
        of: helpList,
        matching: find.byType(Scrollable),
      ),
    );

    await press(tester, 'Send Feedback');
    await tester.enterText(
      find.byKey(const ValueKey('support-subject')),
      'Add an optional hint',
    );
    await tester.enterText(
      find.byKey(const ValueKey('support-details')),
      'An optional specimen hint would help new players.',
    );
    await press(tester, 'Send report');
    expect(submissions, hasLength(3));
    expect(submissions.last, containsPair('report_kind', 'feedback'));
    expect(submissions.last, containsPair('game_mode', null));
    expect(
      submissions.last['request_key'],
      isNot(submissions.first['request_key']),
    );
    expect(find.text('Report sent'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Android player opens their report and replies to support', (
    tester,
  ) async {
    screenSize(tester);
    String? reply;
    final client = (await tester.runAsync(() async {
      final client = supportClient((request) {
        expect(request.headers['authorization'], 'Bearer test-support-session');
        final args = jsonDecode(request.body) as Map;
        const report = {
          'id': reference,
          'kind': 'feedback',
          'title': 'More training hints',
          'status': 'reviewing',
          'details': 'Please add more training hints.',
        };
        return switch (request.url.path.split('/').last) {
          'ecosort_support_my_reports' => {
            'rows': [report],
            'hasMore': false,
          },
          'ecosort_support_thread' => {
            'report': report,
            'messages': [
              {
                'id': 1,
                'sender': 'support',
                'body': 'Which level needs a hint?',
              },
              if (reply != null) {'id': 2, 'sender': 'player', 'body': reply},
            ],
          },
          'ecosort_support_reply' => (() {
            expect(args['report_id'], reference);
            expect(args['request_key'], matches(RegExp(r'^[a-f0-9-]{36}$')));
            reply = args['message'] as String;
            return 2;
          })(),
          _ => throw StateError('Unexpected conversation request.'),
        };
      });
      await client.auth.signInWithPassword(
        email: 'support-player@example.test',
        password: 'test-password',
      );
      return client;
    }))!;
    final previous = mobileSupabase;
    mobileSupabase = client;
    addTearDown(() async {
      mobileSupabase = previous;
      await client.dispose();
    });
    await openHelp(tester, playerId: player);
    await tester.scrollUntilVisible(
      find.text('Support Conversations'),
      160,
      scrollable: find.descendant(
        of: find.byKey(const ValueKey('help-support-list')),
        matching: find.byType(Scrollable),
      ),
    );
    await press(tester, 'Support Conversations');
    await press(tester, 'More training hints');
    expect(find.text('Which level needs a hint?'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Reply to EcoSort Support'),
      'The second maze level.',
    );
    await tester.tap(find.byTooltip('Send reply'));
    await tester.pumpAndSettle();
    expect(reply, 'The second maze level.');
    expect(find.text('The second maze level.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Android support keeps the guest flow signed out', (
    tester,
  ) async {
    screenSize(tester);
    final previous = mobileSupabase;
    final client = (await tester.runAsync(
      () async => supportClient(
        (_) => throw StateError('A guest must not submit a report.'),
      ),
    ))!;
    mobileSupabase = client;
    addTearDown(() async {
      mobileSupabase = previous;
      await client.dispose();
    });
    await openHelp(tester);
    await press(tester, 'Send Feedback');
    expect(
      find.text(
        'Sign in to your EcoSort player account in the app to send a report.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('support-subject')), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

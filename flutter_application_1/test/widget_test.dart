import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:flutter_application_1/main.dart';

void main() {
  testWidgets(
    'Supabase login checks the admin grant and reads the live quiz bank',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var adminGranted = false;
      var bankRequests = 0;
      String? publishedGuidance;
      const player = {
        'id': 'c536668f-e211-42a4-963a-2672eaeb6061',
        'fullName': 'Supabase Player',
        'username': 'pilot',
        'email': 'player@example.test',
        'status': 'active',
        'quizAttempts': 1,
      };
      final client = (await tester.runAsync(
        () async => SupabaseClient(
          'https://test.example',
          'sb_publishable_test',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
          httpClient: MockClient((request) async {
            final data = switch (request.url.path) {
              '/auth/v1/token' => {
                'access_token': 'mock-access-token',
                'token_type': 'bearer',
                'refresh_token': 'mock-refresh-token',
                'user': {
                  'id': 'test-user',
                  'created_at': '2026-11-29T00:00:00Z',
                },
              },
              '/rest/v1/rpc/ecosort_quiz_admin_bank' =>
                adminGranted
                    ? {
                        'canEdit': true,
                        'questions': {
                          'claim-test': {
                            'id': 'claim-test',
                            'kind': 'truth',
                            'topic': 'sorting',
                            'status': 'Published',
                            'version': 1,
                            'prompt': 'A live Supabase question.',
                          },
                        },
                      }
                    : {
                        'code': '42501',
                        'message': 'Administrator access required',
                      },
              '/rest/v1/rpc/ecosort_players_admin_roster' => {
                'players': [player],
                'canExport': true,
              },
              '/rest/v1/rpc/ecosort_admin_dashboard' => {
                'summary': {
                  'totalRegisteredPlayers': 1,
                  'onlineQuizAttempts': 2,
                },
                'charts': <String, Object?>{},
                'activity': {
                  'registrations': [
                    {
                      'title': 'Dashboard player registration',
                      'occurredAt': '2026-11-29T00:00:00Z',
                    },
                  ],
                },
              },
              '/rest/v1/rpc/ecosort_archive_content' => {
                'specimens': {
                  if (publishedGuidance != null)
                    'banana': {'guidance': publishedGuidance, 'revision': 1},
                },
                'classifications': {
                  'biodegradable': {
                    'guidance': 'Use the community compost bin.',
                  },
                },
                'articles': {},
              },
              '/rest/v1/rpc/ecosort_archive_admin_analytics' => {
                'players': 1,
                'masteredPlayers': 1,
                'specimens': [
                  {
                    'id': 'banana',
                    'players': 1,
                    'attempts': 5,
                    'correct': 4,
                    'masteredPlayers': 1,
                    'lastSeen': '2026-11-29T12:00:00Z',
                  },
                ],
              },
              '/rest/v1/rpc/ecosort_archive_publish_content' => null,
              '/rest/v1/rpc/ecosort_players_admin_profile' => {
                'player': player,
                'sections': {
                  'performance': [
                    {
                      'title': 'Online quiz pilot',
                      'fields': {'Accuracy': '100.0%'},
                    },
                  ],
                },
              },
              _ => <String, Object?>{},
            };
            if (request.url.path.endsWith('/ecosort_quiz_admin_bank')) {
              expect(
                request.headers['authorization'],
                'Bearer mock-access-token',
              );
              bankRequests++;
            }
            if (request.url.path.endsWith('/ecosort_players_admin_profile')) {
              expect(jsonDecode(request.body), {'player_id': player['id']});
            }
            if (request.url.path.endsWith('/ecosort_admin_dashboard')) {
              expect(
                request.headers['authorization'],
                'Bearer mock-access-token',
              );
              final range = jsonDecode(request.body) as Map<String, dynamic>;
              final today = DateTime.now().toUtc();
              expect(
                range['to_date'],
                today.toIso8601String().split('T').first,
              );
            }
            if (request.url.path.endsWith('/ecosort_archive_publish_content')) {
              final params = jsonDecode(request.body) as Map<String, dynamic>;
              expect(params['entry_id'], 'banana');
              expect(params['entry_kind'], 'specimen');
              expect(params['expected_revision'], isNull);
              final content = params['entry_content'] as Map<String, dynamic>;
              expect(content['safety'], 'Keep the container covered.');
              publishedGuidance = content['guidance'] as String;
              return http.Response(
                '1',
                200,
                request: request,
                headers: {'content-type': 'application/json'},
              );
            }
            return http.Response(
              jsonEncode(data),
              data?['code'] == '42501' ? 403 : 200,
              headers: {'content-type': 'application/json'},
              request: request,
            );
          }),
        ),
      ))!;
      addTearDown(client.dispose);
      await tester.pumpWidget(MyApp(startAtAdmin: true, supabase: client));
      expect(find.text('Default Demo Credentials'), findsNothing);
      await tester.enterText(
        find.byKey(const ValueKey('login-email')),
        'admin@example.test',
      );
      await tester.enterText(
        find.byKey(const ValueKey('login-password')),
        'test-password',
      );
      final submit = find.byKey(const ValueKey('continue-to-dashboard'));
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(
        find.text('This account has not been granted EcoSort admin access.'),
        findsOneWidget,
      );
      expect(client.auth.currentSession, isNull);
      adminGranted = true;
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.text('Dashboard player registration'), findsOneWidget);
      await _openAdminModule(tester, 'dashboard', section: 'Recent Activities');
      expect(find.text('Dashboard player registration'), findsOneWidget);
      await _openAdminModule(tester, 'quiz');
      expect(find.text('A live Supabase question.'), findsOneWidget);
      expect(bankRequests, greaterThanOrEqualTo(3));
      await _openAdminModule(tester, 'players');
      expect(find.text('Supabase Player'), findsOneWidget);
      expect(find.text('QUIZ ATTEMPTS'), findsOneWidget);
      expect(find.text('Lucas Martin'), findsNothing);
      await tester.tap(find.text('Supabase Player'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Performance'));
      await tester.pumpAndSettle();
      expect(find.text('Online quiz pilot'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await _openAdminModule(tester, 'archive');
      final edit = find.byTooltip('Edit educational content for Banana peel');
      await tester.ensureVisible(edit);
      await tester.tap(edit);
      await tester.pumpAndSettle();
      const guidance = 'Use the designated compost container.';
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Disposal instructions'),
        guidance,
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Safety reminders'),
        'Keep the container covered.',
      );
      await tester.tap(find.text('Publish to Eco Archive'));
      await tester.pumpAndSettle();
      expect(publishedGuidance, guidance);
      expect(find.text('Eco Archive content published.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await _openAdminModule(tester, 'archive', section: 'Quick Reference');
      expect(find.text('Use the community compost bin.'), findsOneWidget);
      await _openAdminModule(tester, 'archive', section: 'Discovery Analytics');
      expect(find.text('1 player discovered 1 specimen'), findsOneWidget);
      await _openAdminModule(tester, 'archive', section: 'Mastery Analytics');
      expect(find.textContaining('80.0% accuracy · 4 correct'), findsOneWidget);
      await tester.tap(find.byTooltip('Sign out'));
      await tester.pumpAndSettle();
      expect(client.auth.currentSession, isNull);
      expect(find.text('Admin email'), findsOneWidget);
    },
  );

  testWidgets('login preview validates form and returns on sign out', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp(startAtAdmin: true));
    expect(find.text('EcoSort Admin'), findsOneWidget);
    expect(find.byKey(const ValueKey('admin-login-logo')), findsOneWidget);
    expect(find.text('Log In'), findsOneWidget);
    expect(find.text('Default Demo Credentials'), findsOneWidget);
    expect(find.textContaining('Presentation preview only.'), findsOneWidget);
    await tester.tap(find.byTooltip('Show password'));
    await tester.pumpAndSettle();
    final passwordField = find.descendant(
      of: find.byKey(const ValueKey('login-password')),
      matching: find.byType(EditableText),
    );
    final identifierField = find.descendant(
      of: find.byKey(const ValueKey('login-email')),
      matching: find.byType(EditableText),
    );
    expect(tester.widget<EditableText>(passwordField).obscureText, isFalse);
    await tester.tap(find.byTooltip('Hide password'));
    await tester.pumpAndSettle();
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
    await tester.tap(find.text('Remember me'));
    await tester.pumpAndSettle();
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);

    await tester.tap(find.byKey(const ValueKey('continue-to-dashboard')));
    await tester.pumpAndSettle();
    expect(find.text('Enter your username or email.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('login-email')), 'admin@');
    await tester.tap(find.byKey(const ValueKey('continue-to-dashboard')));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address.'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('login-email')), 'admin');
    await tester.enterText(
      find.byKey(const ValueKey('login-password')),
      'incorrect',
    );
    await tester.tap(find.byKey(const ValueKey('continue-to-dashboard')));
    await tester.pumpAndSettle();
    expect(find.text('Those demo credentials do not match.'), findsOneWidget);

    await tester.tap(find.text('Forgot Password'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fill demo credentials'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<EditableText>(identifierField).controller.text,
      'admin',
    );
    expect(tester.widget<EditableText>(passwordField).obscureText, isTrue);
    await tester.enterText(
      find.byKey(const ValueKey('login-email')),
      'admin@ecosort.edu',
    );
    await tester.tap(find.byKey(const ValueKey('continue-to-dashboard')));
    await tester.pumpAndSettle();
    expect(find.text('Keep the learning loop moving.'), findsOneWidget);

    await tester.tap(find.byTooltip('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('EcoSort Admin'), findsOneWidget);
    expect(
      tester.widget<EditableText>(identifierField).controller.text,
      'admin@ecosort.edu',
    );
    expect(tester.widget<EditableText>(passwordField).controller.text, isEmpty);
    await tester.tap(find.text('Remember me'));
    await tester.enterText(
      find.byKey(const ValueKey('login-password')),
      'Admin@123',
    );
    await tester.tap(find.byKey(const ValueKey('continue-to-dashboard')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Sign out'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<EditableText>(identifierField).controller.text,
      isEmpty,
    );
  });

  testWidgets('login page fits around the responsive breakpoint', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final viewport in [
      const Size(320, 720),
      const Size(512, 720),
      const Size(960, 720),
      const Size(1100, 720),
    ]) {
      tester.view.physicalSize = viewport;
      await tester.pumpWidget(const MyApp(startAtAdmin: true));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
    'unconnected dashboard shows the summary and quick actions without sample records',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await _pumpAdminDashboard(tester);

      expect(find.byKey(const ValueKey('admin-logo')), findsOneWidget);
      expect(find.text('Keep the learning loop moving.'), findsOneWidget);
      expect(
        find.text('Connect a dashboard backend to see records here.'),
        findsOneWidget,
      );
      for (final label in [
        'Total Registered Players',
        'Active Players',
        'New Players',
        'Total Game Sessions',
        'Completed Games',
        'Average Accuracy',
        'Total XP Awarded',
        'Total EcoCoins Issued',
        'Total EcoCoins Spent',
        'Active Game Modes',
        'Published Levels',
        'Active Daily Challenges',
      ]) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text('—'), findsNWidgets(12));
      expect(
        find.text('Player Registration Trends data is unavailable.'),
        findsOneWidget,
      );
      expect(
        find.text('Recent Registrations data is unavailable.'),
        findsOneWidget,
      );
      expect(find.text('Amara Santos'), findsNothing);
      for (final action in [
        'Add Waste Item',
        'Create Quiz Question',
        'Configure Level',
        'Add Shop Item',
        'Create Daily Challenge',
        'Publish Announcement',
        'Generate Report',
      ]) {
        expect(find.text(action), findsOneWidget);
      }

      await tester.tap(find.text('View Reports'));
      await tester.pumpAndSettle();
      expect(find.text('Reports and Analytics'), findsWidgets);

      await _openAdminModule(tester, 'dashboard');
      await tester.tap(find.text('Add Waste Item'));
      await tester.pumpAndSettle();
      expect(
        find.widgetWithText(AlertDialog, 'Add Waste Item'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'dashboard filters backend records and distinguishes empty data from connection errors',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final requests = <Uri>[];
      final client = MockClient((request) async {
        requests.add(request.url);
        if (requests.length == 3) return http.Response('', 503);
        final firstLoad = requests.length == 1;
        return http.Response(
          jsonEncode({
            'summary': {
              'totalRegisteredPlayers': 27,
              'newPlayers': firstLoad ? 3 : 0,
            },
            'charts': {
              'registrations': firstLoad
                  ? [
                      {'label': 'Monday', 'value': 1},
                      {'label': 'Tuesday', 'value': 2},
                    ]
                  : [],
              'ecoCoins': [
                {'label': 'Nov 29', 'value': 12, 'comparison': 4},
              ],
            },
            'activity': {
              'registrations': firstLoad
                  ? [
                      {
                        'title': 'Player account created',
                        'detail': 'Registration confirmed',
                        'occurredAt': '2026-11-29T09:00:00+08:00',
                      },
                    ]
                  : [],
            },
          }),
          200,
        );
      });
      addTearDown(client.close);
      await tester.pumpWidget(
        MaterialApp(
          home: AdminDashboard(
            dashboardApiUrl: 'https://dashboard.example.com/summary',
            dashboardClient: client,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(requests, hasLength(1));
      expect(
        requests.first.queryParameters['from'],
        isNot(requests.first.queryParameters['to']),
      );
      expect(find.text('27'), findsOneWidget);
      expect(find.text('Monday · 1'), findsOneWidget);
      expect(find.text('Player account created'), findsOneWidget);

      await tester.ensureVisible(find.text('Tuesday'));
      await tester.tap(find.text('Tuesday'));
      await tester.pumpAndSettle();
      expect(find.text('Tuesday · 2'), findsOneWidget);

      final charts = find.byKey(const ValueKey('dashboard-chart'));
      await tester.ensureVisible(charts);
      await tester.tap(charts);
      await tester.pumpAndSettle();
      await tester.tap(find.text('EcoCoins Earned vs. Spent').last);
      await tester.pumpAndSettle();
      expect(find.text('Nov 29 · Earned 12 · Spent 4'), findsOneWidget);
      await tester.tap(charts);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Player Registration Trends').last);
      await tester.pumpAndSettle();

      final period = find.byKey(const ValueKey('dashboard-period'));
      await tester.ensureVisible(period);
      await tester.tap(period);
      await tester.pumpAndSettle();
      for (final option in [
        'Today',
        'Yesterday',
        'Last 7 Days',
        'Last 30 Days',
        'This Month',
        'Custom Date Range',
      ]) {
        expect(find.text(option), findsWidgets);
      }
      await tester.tap(find.text('Today').last);
      await tester.pumpAndSettle();
      expect(requests, hasLength(2));
      expect(
        requests.last.queryParameters['from'],
        requests.last.queryParameters['to'],
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('dashboard-summary-newPlayers')),
          matching: find.text('0'),
        ),
        findsOneWidget,
      );
      expect(
        find.text('No records for player registration trends in this period.'),
        findsOneWidget,
      );
      expect(
        find.text('No player registrations in this period.'),
        findsOneWidget,
      );
      expect(find.text('Player account created'), findsNothing);

      await tester.tap(find.text('Refresh data'));
      await tester.pumpAndSettle();
      expect(requests, hasLength(3));
      expect(
        find.textContaining('Dashboard records could not be loaded.'),
        findsOneWidget,
      );
      expect(find.text('—'), findsNWidgets(12));
    },
  );

  testWidgets(
    'official game modes use mobile level defaults and allow per-level edits',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await _pumpAdminDashboard(tester);
      await _openAdminModule(tester, 'games');
      expect(find.text('Official games'), findsOneWidget);
      expect(find.text('20 bundled campaign levels'), findsNWidgets(3));
      expect(find.text('Waste Match'), findsNothing);

      await _openAdminModule(tester, 'games', section: 'Waste Catcher');
      final banner = find.byKey(const ValueKey('managed-game-banner'));
      expect(tester.getSize(banner).aspectRatio, closeTo(2, .01));
      expect(find.text('Edit game information').hitTestable(), findsOneWidget);
      expect(find.text('20 published levels'), findsOneWidget);
      expect(find.text('+100'), findsOneWidget);
      expect(find.text('−25'), findsOneWidget);
      expect(find.text('−15'), findsOneWidget);
      expect(find.text('60s'), findsOneWidget);
      final levelSettings = find.byKey(const ValueKey('edit-managed-level'));
      await tester.ensureVisible(levelSettings);
      await tester.tap(levelSettings);
      await tester.pumpAndSettle();
      final timer = find.byKey(const ValueKey('mode-rule-Timer (seconds)'));
      await tester.ensureVisible(timer);
      await tester.enterText(timer, '70');
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(find.text('70s'), findsOneWidget);
      await tester.ensureVisible(find.text('Disable Mode'));
      await tester.tap(find.text('Disable Mode'));
      await tester.pumpAndSettle();
      expect(find.text('Disabled'), findsOneWidget);
      expect(find.text('Enable Mode'), findsOneWidget);
      expect(find.text('Session statistics are unavailable.'), findsOneWidget);

      await _openAdminModule(tester, 'games', section: 'Maze Waste Sorting');
      expect(find.text('20 published levels'), findsOneWidget);
      expect(find.text('First Garden Path'), findsOneWidget);
      expect(find.text('Tested maze template'), findsOneWidget);

      await _openAdminModule(tester, 'games', section: 'Eco Quiz');
      expect(find.text('20 published levels'), findsOneWidget);
      expect(find.text('Untimed'), findsOneWidget);
      expect(
        find.text(
          'Waste identification, Material recognition, True or false, Field scenario, Matching, Sequence',
        ),
        findsOneWidget,
      );
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      expect(tester.getSize(banner).aspectRatio, closeTo(2, .01));
      final jumpToRules = find.byKey(const ValueKey('game-jump-levels'));
      await tester.ensureVisible(jumpToRules);
      await tester.tap(jumpToRules);
      await tester.pumpAndSettle();
      expect(find.text('Level configuration').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('game service supplies statistics and saves authorized changes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final patches = <Object?>[];
    final client = MockClient((request) async {
      if (request.method == 'PATCH') {
        expect(request.url.path, '/api/games/maze');
        patches.add(jsonDecode(request.body));
        return http.Response('', 204);
      }
      expect(request.method, 'GET');
      if (request.url.path != '/api/games/maze') {
        expect([
          '/api/games/catcher',
          '/api/games/quiz',
        ], contains(request.url.path));
        return http.Response('{}', 200);
      }
      return http.Response(
        jsonEncode({
          'canEdit': true,
          'general': {'available': patches.isEmpty, 'title': 'Published Maze'},
          'statistics': {
            'totalAttempts': 37,
            'averageDurationSeconds': 42,
            'popularLevels': [
              {'label': 'First Garden Path', 'count': 12},
            ],
            'commonMistakes': [],
            'recentActivity': [],
          },
        }),
        200,
      );
    });
    addTearDown(client.close);
    await tester.pumpWidget(
      MaterialApp(
        home: AdminDashboard(
          gamesApiUrl: 'https://games.example.com/api/games',
          gamesClient: client,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _openAdminModule(tester, 'games', section: 'Maze Waste Sorting');
    expect(find.text('Published Maze'), findsOneWidget);
    expect(find.text('37'), findsOneWidget);
    expect(find.text('42 s'), findsOneWidget);
    expect(find.text('First Garden Path · 12'), findsOneWidget);
    expect(find.text('No records yet.'), findsNWidgets(2));

    await tester.ensureVisible(find.text('Disable Mode'));
    await tester.tap(find.text('Disable Mode'));
    await tester.pumpAndSettle();
    expect(patches, [
      {
        'general': {'available': false},
      },
    ]);
    expect(find.text('Disabled'), findsOneWidget);
    await _openAdminModule(tester, 'games');
    expect(find.text('Published Maze'), findsOneWidget);
  });

  testWidgets(
    'campaign lists the 60 levels and publishes a validated draft on the same ID',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await _pumpAdminDashboard(tester);
      await _openAdminModule(tester, 'levels');
      expect(
        find.text('12 stages · 60 levels · 180 maximum stars'),
        findsOneWidget,
      );
      expect(find.text('Add New Level'), findsNothing);
      final search = find.byKey(const ValueKey('level-search'));
      await tester.enterText(search, 'wc-sorting-basics');
      await tester.pumpAndSettle();
      expect(find.text('Sorting Basics'), findsOneWidget);
      expect(find.text('Recycling Rush'), findsNothing);

      final open = find.byKey(
        const ValueKey('campaign-open-wc-sorting-basics'),
      );
      await tester.tap(open);
      await tester.pumpAndSettle();
      for (final tab in [
        'General Information',
        'Gameplay Content',
        'Gameplay Rules',
        'Progression',
        'Publication',
      ]) {
        expect(
          find.descendant(
            of: find.byType(ChoiceChip),
            matching: find.text(tab),
          ),
          findsOneWidget,
        );
      }
      final title = find.byKey(const ValueKey('campaign-field-title'));
      await tester.enterText(title, '');
      await tester.tap(find.text('Publish'));
      await tester.pumpAndSettle();
      expect(find.text('Publication blocked'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      await tester.enterText(title, 'Sorting Basics Revised');
      await tester.tap(find.text('Save draft'));
      await tester.pumpAndSettle();
      expect(find.text('Published · Draft'), findsOneWidget);
      expect(find.text('v1'), findsOneWidget);

      await tester.tap(open);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Publish'));
      await tester.pumpAndSettle();
      expect(find.text('Sorting Basics Revised'), findsOneWidget);
      expect(find.text('v2'), findsOneWidget);
      expect(find.text('Published · Draft'), findsNothing);
      final actions = find.byKey(
        const ValueKey('campaign-actions-wc-sorting-basics'),
      );
      await tester.tap(actions);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Version history'));
      await tester.pumpAndSettle();
      expect(find.text('Version 1 · Published'), findsOneWidget);
      expect(find.text('Version 2 · Published'), findsOneWidget);
    },
  );

  testWidgets(
    'campaign stages and unlock requirements use the mobile catalog',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await _pumpAdminDashboard(tester);
      await _openAdminModule(tester, 'levels', section: 'Stages');
      expect(find.text('Depot Training'), findsOneWidget);
      expect(find.text('Garden Foundations'), findsOneWidget);
      expect(find.text('Research Foundations'), findsOneWidget);
      expect(find.text('Edit stage'), findsNWidgets(12));
      await _openAdminModule(tester, 'levels', section: 'Unlock Requirements');
      expect(find.text('Depot Training'), findsOneWidget);
      expect(find.text('Garden Foundations'), findsOneWidget);
      expect(
        find.textContaining('Complete Eco Sorting Master'),
        findsOneWidget,
      );
    },
  );

  testWidgets('remaining admin modules show their domain summaries', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpAdminDashboard(tester);

    final modules = [
      ('levels', null, 'Campaign management'),
      ('waste', null, 'Centralized waste library'),
      ('waste', 'Categories', 'Official waste categories'),
      ('quiz', null, 'Eco Quiz question bank'),
      ('leaderboards', null, 'Celebrate steady learning progress.'),
      ('reports', null, 'Total Game Sessions'),
      ('configuration', null, 'General Application Identity'),
      ('security', null, 'Profile Details'),
    ];

    for (final (module, section, summary) in modules) {
      await _openAdminModule(tester, module, section: section);
      expect(find.text(summary), findsOneWidget);
    }
  });

  testWidgets('admin sidebar lists every workspace and navigates on a phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _pumpAdminDashboard(tester);
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();

    final sidebar = find.byKey(const ValueKey('admin-sidebar-scroll'));
    for (final label in [
      'Dashboard',
      'Player Management',
      'Game Management',
      'Level Management',
      'Waste Library',
      'Eco Quiz Management',
      'Eco Archive',
      'Player Progression',
      'Eco Shop',
      'Economy Management',
      'Collection Management',
      'Daily Challenges',
      'Hall of Honors',
      'Leaderboards',
      'Reports and Analytics',
      'Announcements',
      'Website Management',
      'Support Center',
      'Media Library',
      'System Configuration',
      'Security',
      'My Account',
    ]) {
      expect(
        find.descendant(of: sidebar, matching: find.text(label)),
        findsOneWidget,
      );
    }

    await _openAdminModule(tester, 'dailyChallenges');
    final scheduling = find.byKey(
      const ValueKey('admin-quick-section-Scheduling'),
    );
    await tester.tap(scheduling);
    await tester.pumpAndSettle();
    expect(tester.widget<ChoiceChip>(scheduling).selected, isTrue);
    expect(
      find.text('Management tools for this workspace are pending.'),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await _openAdminModule(tester, 'waste');
    expect(
      find.byKey(const ValueKey('admin-quick-section-Waste Items')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('admin-quick-section-Categories')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('admin-quick-section-Material Types')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('admin-quick-section-Game Bins')),
      findsNothing,
    );
    final editBanana = find.byTooltip('Edit Banana peel');
    await tester.ensureVisible(editBanana);
    await tester.tap(editBanana);
    await tester.pumpAndSettle();
    expect(find.text('Edit Banana peel'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('game configuration edits the local preview settings', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpAdminDashboard(tester);
    await _openAdminModule(tester, 'configuration');
    await tester.pumpAndSettle();

    expect(find.text('Set the conditions for good learning.'), findsOneWidget);
    expect(find.text('General Application Identity'), findsOneWidget);
    expect(find.text('Scoring & Reward Multipliers'), findsOneWidget);
    expect(find.text('Sensory & Audio Defaults'), findsOneWidget);

    await tester.ensureVisible(find.text('Save All Game Settings'));
    await tester.tap(find.text('Save All Game Settings'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Connect a backend to persist or sync'),
      findsOneWidget,
    );
  });

  testWidgets('security profile validates password and opens audit trail', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpAdminDashboard(tester);

    await _openAdminModule(tester, 'security');
    await tester.pumpAndSettle();

    expect(find.text('Administrator Profile & Security'), findsOneWidget);
    expect(find.text('Update Security Password'), findsOneWidget);
    await tester.tap(find.text('View Audit Trail'));
    await tester.pumpAndSettle();
    expect(find.text('Successful administrator sign-in'), findsOneWidget);
    expect(find.textContaining('Sample audit events'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Change Password'));
    await tester.tap(find.text('Change Password'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your current password.'), findsOneWidget);
  });

  testWidgets('leaderboard filters rankings and opens player profiles', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpAdminDashboard(tester);
    await _openAdminModule(tester, 'leaderboards');
    await tester.pumpAndSettle();
    expect(find.text('Amara Santos'), findsWidgets);
    expect(find.text('TOP PERFORMING LEARNERS · ALL'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('leaderboard-mode-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eco Quiz').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply Filters'));
    await tester.pumpAndSettle();

    expect(find.text('Amara Santos'), findsNothing);
    expect(find.text('Olivia Kim'), findsWidgets);
    expect(find.text('Ethan Brooks'), findsWidgets);
    await tester.ensureVisible(find.text('Profile').first);
    await tester.tap(find.text('Profile').first);
    await tester.pumpAndSettle();
    expect(find.text('Best score'), findsOneWidget);
  });

  testWidgets('page export button exports the selected report', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => null,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await _pumpAdminDashboard(tester);
    await _openAdminModule(tester, 'reports');
    await tester.pumpAndSettle();
    expect(find.text('Understand how players are learning.'), findsOneWidget);
    expect(find.text('Export'), findsOneWidget);
    await tester.ensureVisible(find.text('Export'));
    await tester.tap(find.text('Export'));
    await tester.pumpAndSettle();
    expect(find.text('Analytics CSV copied to clipboard.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await _openAdminModule(tester, 'leaderboards');
    await tester.pumpAndSettle();
    expect(find.text('Celebrate steady learning progress.'), findsOneWidget);
    await tester.tap(find.text('Export'));
    await tester.pumpAndSettle();
    expect(find.text('Leaderboard CSV copied to clipboard.'), findsOneWidget);
  });

  testWidgets(
    'analytics shows game and content reports with guidance shortcut',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await _pumpAdminDashboard(tester);
      await _openAdminModule(tester, 'reports');
      await tester.pumpAndSettle();

      expect(find.text('Game Mode Performance'), findsOneWidget);
      expect(find.text('Category Coverage'), findsOneWidget);
      expect(find.text('Frequently Missed Items'), findsOneWidget);
      expect(find.text('Used tissue'), findsOneWidget);

      await tester.ensureVisible(find.text('Print'));
      await tester.tap(find.text('Print'));
      await tester.pumpAndSettle();
      expect(
        find.text('Use your browser’s Print command to print this report.'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Review guidance').first);
      await tester.tap(find.text('Review guidance').first);
      await tester.pumpAndSettle();
      expect(find.text('Used tissue'), findsOneWidget);
    },
  );

  testWidgets('waste item catalog filters by item details', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpAdminDashboard(tester);
    await _openAdminModule(tester, 'waste');
    await tester.pumpAndSettle();
    expect(find.text('Banana peel'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('waste-item-search')),
      'fluorescent',
    );
    await tester.tap(find.text('Filter'));
    await tester.pumpAndSettle();

    expect(find.text('Used fluorescent tube'), findsOneWidget);
    expect(find.text('Banana peel'), findsNothing);
  });

  testWidgets('category shortcut filters the waste item catalog', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpAdminDashboard(tester);
    await _openAdminModule(tester, 'waste', section: 'Categories');
    await tester.pumpAndSettle();
    expect(find.text('Category Classification Reference'), findsOneWidget);

    await tester.tap(find.text('View items').first);
    await tester.pumpAndSettle();
    expect(find.text('Dry leaf'), findsOneWidget);
    expect(find.text('Banana peel'), findsOneWidget);
    expect(find.text('Non-recyclable snack wrapper'), findsNothing);
  });

  testWidgets(
    'waste drafts validate Maze mappings and publish a stable level assignment',
    (tester) async {
      tester.view.physicalSize = const Size(1750, 1050);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await _pumpAdminDashboard(tester);
      await _openAdminModule(tester, 'waste');
      expect(find.text('40 specimens · 40 published'), findsOneWidget);
      await tester.tap(find.text('Add Waste Item'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('waste-item-name')),
        'Test sorting specimen',
      );
      await tester.tap(find.text('Education'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('waste-item-description')),
        'A practice specimen.',
      );
      await tester.enterText(
        find.byKey(const ValueKey('waste-item-guidance')),
        'Use the designated collection stream.',
      );
      await tester.tap(find.text('Games and visibility'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Available in Maze Waste Sorting'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save item'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('waste-item-search')),
        'test-sorting-specimen',
      );
      await tester.tap(find.text('Filter'));
      await tester.pumpAndSettle();
      expect(find.text('Test sorting specimen'), findsOneWidget);
      expect(find.text('Draft'), findsOneWidget);
      await tester.tap(find.byTooltip('Actions for Test sorting specimen'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Publish'));
      await tester.pumpAndSettle();
      final id = find.byKey(const ValueKey('waste-item-id'));
      expect(
        tester.widget<TextFormField>(id).initialValue,
        'test-sorting-specimen',
      );
      await tester.tap(find.text('Publish item'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Choose a Maze destination that matches the material and category.',
        ),
        findsOneWidget,
      );

      await tester.enterText(
        find.widgetWithText(TextField, 'Item image URL or bundled asset path'),
        'assets/expedition/games/waste/banana.webp',
      );
      await tester.tap(find.text('Games and visibility'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Available in Maze Waste Sorting'));
      final assignments = find.text('Assign levels · Waste Catcher');
      await tester.ensureVisible(assignments);
      await tester.tap(assignments);
      await tester.pumpAndSettle();
      final firstLevel = find.text('1. Sorting Basics');
      await tester.ensureVisible(firstLevel);
      await tester.tap(firstLevel);
      await tester.tap(find.text('Publish item'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Test sorting specimen'));
      await tester.pumpAndSettle();
      expect(
        find.text('Waste Catcher · Sorting Basics · Published'),
        findsOneWidget,
      );
    },
  );

  testWidgets('quiz bank filters and adds a question', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpAdminDashboard(tester);
    await _openAdminModule(tester, 'quiz');
    await tester.pumpAndSettle();
    expect(find.text('Eco Quiz question bank'), findsOneWidget);
    expect(
      find.text('126 questions · 126 published · 6 formats'),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const ValueKey('quiz-search')),
      'claim-lamp',
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Broken fluorescent lamps'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('quiz-search')), '');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Question').first);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('quiz-question-prompt')),
      'Clean glass jars can be recyclable.',
    );
    await tester.enterText(
      find.byKey(const ValueKey('quiz-question-explanation')),
      'Clean glass belongs in the recyclable stream.',
    );
    await tester.tap(find.text('Answer key'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Correct answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('True').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save question'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('quiz-search')),
      'clean-glass-jars-can-be-recyclable',
    );
    await tester.pumpAndSettle();
    expect(find.text('Clean glass jars can be recyclable.'), findsOneWidget);
    await tester.tap(find.text('Clean glass jars can be recyclable.'));
    await tester.pumpAndSettle();
    expect(find.text('True'), findsOneWidget);
    expect(find.text('False'), findsOneWidget);
  });

  testWidgets(
    'question editor exposes the answer controls for all six formats',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await _pumpAdminDashboard(tester);
      await _openAdminModule(tester, 'quiz');
      await tester.tap(find.text('Add Question'));
      await tester.pumpAndSettle();

      for (final (format, control) in [
        ('Visual Identification', 'Add choice'),
        ('Material Classification', 'Waste specimen'),
        ('True or False', 'Correct answer'),
        ('Scenario-Based', 'Add response'),
        ('Matching', 'Add match'),
        ('Sequencing', 'Add step'),
      ]) {
        await tester.tap(find.byKey(const ValueKey('quiz-question-format')));
        await tester.pumpAndSettle();
        await tester.tap(find.text(format).last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Answer key'));
        await tester.pumpAndSettle();
        expect(find.text(control), findsOneWidget);
        await tester.tap(find.text('Question'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await _openAdminModule(tester, 'quiz', section: 'Level Assignments');
      expect(find.text('Quiz level assignments'), findsOneWidget);
      expect(find.textContaining('eligible published questions'), findsWidgets);
    },
  );

  testWidgets(
    'player roster sorts, filters, paginates, and opens the demo profile',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await _pumpAdminDashboard(tester);
      await _openAdminModule(tester, 'players');

      expect(find.text('Player roster'), findsOneWidget);
      expect(find.byTooltip('View Lucas Martin').hitTestable(), findsOneWidget);
      for (final heading in [
        'PLAYER ID',
        'AVATAR',
        'FULL NAME',
        'USERNAME',
        'EMAIL',
        'PLAYER LEVEL',
        'XP',
        'STARS',
        'ECOCOINS',
        'GAMES PLAYED',
        'LAST ACTIVE',
        'ACCOUNT STATUS',
        'ACTIONS',
      ]) {
        expect(find.text(heading), findsOneWidget);
      }
      expect(find.text('Lucas Martin'), findsOneWidget);
      expect(find.text('Amara Santos'), findsNothing);
      await tester.ensureVisible(find.byTooltip('Next player page'));
      await tester.tap(find.byTooltip('Next player page'));
      await tester.pumpAndSettle();
      expect(find.text('Amara Santos'), findsOneWidget);
      expect(find.text('Page 2 of 2'), findsOneWidget);

      await tester.ensureVisible(find.text('FULL NAME'));
      await tester.tap(find.text('FULL NAME'));
      await tester.pumpAndSettle();
      expect(find.text('Page 1 of 2'), findsOneWidget);
      expect(find.text('Amara Santos'), findsOneWidget);

      await tester.ensureVisible(find.byKey(const ValueKey('player-search')));
      await tester.enterText(
        find.byKey(const ValueKey('player-search')),
        'ES-1047',
      );
      await tester.tap(find.text('Filter'));
      await tester.pumpAndSettle();
      expect(find.text('Liam Chen'), findsOneWidget);
      expect(find.text('Lucas Martin'), findsNothing);

      await tester.tap(find.text('Liam Chen'));
      await tester.pumpAndSettle();
      expect(find.text('Player Profile'), findsOneWidget);
      expect(find.text('liam@example.com'), findsOneWidget);
      for (final tab in [
        'overview',
        'progression',
        'gameHistory',
        'performance',
        'wallet',
        'collection',
        'equipment',
        'achievements',
        'dailyChallenges',
        'ecoArchive',
        'accountActivity',
      ]) {
        expect(find.byKey(ValueKey('player-tab-$tab')), findsOneWidget);
      }
      await tester.tap(find.byKey(const ValueKey('player-tab-gameHistory')));
      await tester.pumpAndSettle();
      expect(find.text('1,985'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const ValueKey('player-search')), '');
      await tester.tap(find.byKey(const ValueKey('player-status-filter')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Deactivated').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Filter'));
      await tester.pumpAndSettle();
      expect(find.text('Lucas Martin'), findsOneWidget);
      expect(find.text('Maya Patel'), findsOneWidget);
      expect(find.text('Olivia Kim'), findsNothing);

      final manage = find.byTooltip('Manage Lucas Martin');
      await tester.ensureVisible(manage);
      await tester.tap(manage);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reactivate Account'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(find.text('This field is required.'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('player-form-reason')),
        'Demo reactivation test',
      );
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(find.text('Demo player updated.'), findsOneWidget);
      expect(find.text('Active'), findsWidgets);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Lucas Martin'), findsNothing);
      expect(find.text('Maya Patel'), findsOneWidget);

      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      expect(find.text('Full table'), findsOneWidget);
      final mobileView = find.byTooltip('View Maya Patel');
      await tester.ensureVisible(mobileView);
      expect(mobileView.hitTestable(), findsOneWidget);
      await tester.tap(mobileView);
      await tester.pumpAndSettle();
      final selector = find.byKey(const ValueKey('player-profile-section'));
      await tester.ensureVisible(selector);
      await tester.tap(selector);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Game History').last);
      await tester.pumpAndSettle();
      expect(find.text('No records in this section.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'player service permissions gate exports and documented corrections',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      const player = {
        'id': 'P-123',
        'fullName': 'Test Explorer',
        'username': 'test-explorer',
        'email': 'test@example.com',
        'status': 'active',
        'level': 4,
        'xp': 120,
        'ecoCoins': 55,
        'permissions': ['reviewSessions', 'requestCorrection'],
      };
      final actions = <Object?>[];
      final client = MockClient((request) async {
        if (request.method == 'POST') {
          expect(request.url.path, '/api/players/P-123/actions');
          actions.add(jsonDecode(request.body));
          return http.Response('', 202);
        }
        expect(request.method, 'GET');
        final payload = request.url.path == '/api/players'
            ? {
                'players': [player],
                'canExport': false,
              }
            : {
                'player': player,
                'sections': {
                  'gameHistory': [
                    {
                      'title': 'Flagged session',
                      'fields': {'Score': 7},
                      'flagged': true,
                    },
                    {
                      'title': 'Ordinary session',
                      'fields': {'Score': 8},
                    },
                  ],
                  'wallet': [],
                },
              };
        return http.Response(jsonEncode(payload), 200);
      });
      addTearDown(client.close);
      await tester.pumpWidget(
        MaterialApp(
          home: AdminDashboard(
            playersApiUrl: 'https://players.example.com/api/players',
            playersClient: client,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _openAdminModule(tester, 'players');
      expect(find.text('Lucas Martin'), findsNothing);
      final export = find.ancestor(
        of: find.text('Export CSV'),
        matching: find.byWidgetPredicate((widget) => widget is OutlinedButton),
      );
      expect(tester.widget<OutlinedButton>(export).onPressed, isNull);

      await tester.tap(find.text('Test Explorer'));
      await tester.pumpAndSettle();
      final edit = find.byKey(const ValueKey('player-action-editProfile'));
      expect(tester.widget<OutlinedButton>(edit).onPressed, isNull);
      await tester.tap(
        find.byKey(const ValueKey('player-action-reviewSessions')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Suspicious Sessions'), findsOneWidget);
      expect(find.text('Flagged session'), findsOneWidget);
      expect(find.text('Ordinary session'), findsNothing);

      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final correction = find.byKey(
        const ValueKey('player-action-requestCorrection'),
      );
      await tester.ensureVisible(correction);
      await tester.tap(correction);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('player-form-reference')),
        'TICKET-123',
      );
      await tester.enterText(
        find.byKey(const ValueKey('player-form-reason')),
        'Verify the recorded match.',
      );
      await tester.tap(find.text('Submit request'));
      await tester.pumpAndSettle();
      expect(actions, [
        {
          'action': 'requestCorrection',
          'area': 'Scores',
          'reference': 'TICKET-123',
          'reason': 'Verify the recorded match.',
        },
      ]);
      expect(
        find.text('Correction request submitted for review.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'landing page hero section renders mascot, headline, ctas, and environment',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MyApp(autoAnimate: false));
      await tester.pumpAndSettle();

      // Official EcoSort logo and brand text
      expect(find.byKey(const ValueKey('public-header-logo')), findsOneWidget);

      // Mascot presence
      expect(
        find.textContaining('Captain Shelly • Official Island Mascot'),
        findsOneWidget,
      );

      // Headline and Intro
      expect(find.text('THE ECO ADVENTURE STARTS HERE'), findsOneWidget);
      expect(find.text('Explore. Learn. Protect.'), findsOneWidget);
      expect(
        find.text(
          'Master waste segregation through an exciting educational gaming adventure.',
        ),
        findsOneWidget,
      );

      // Action buttons
      expect(
        find.byKey(const ValueKey('hero-download-button')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('hero-explore-games-button')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('hero-trailer-card')), findsOneWidget);

      // The illustrated mascot still introduces itself on tap.
      await tester.tap(
        find.textContaining('Captain Shelly • Official Island Mascot'),
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('I am Shelly, your island field guide'),
        findsOneWidget,
      );

      // The portrait layout keeps the primary action visible on a phone.
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('hero-download-button')).hitTestable(),
        findsOneWidget,
      );

      final backToTop = find.text('Back to Top');
      await tester.ensureVisible(backToTop);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('footer-download-app')).hitTestable(),
        findsOneWidget,
      );
      await tester.tap(backToTop);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('hero-download-button')).hitTestable(),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('public navigation reaches Learn, Leaderboard, and Contact', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const launcherChannel = MethodChannel('plugins.flutter.io/url_launcher');
    final messenger = tester.binding.defaultBinaryMessenger;
    final openedUrls = <String>[];
    messenger.setMockMethodCallHandler(launcherChannel, (call) async {
      expect(call.method, 'launch');
      openedUrls.add(call.arguments['url'] as String);
      return true;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(launcherChannel, null),
    );

    await tester.pumpWidget(const MyApp(autoAnimate: false));
    await tester.pumpAndSettle();
    await tester.tap(find.text('angryturtl.itch.io'));
    await tester.tap(find.byKey(const ValueKey('header-download-app')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(openedUrls, ['https://angryturtl.itch.io']);

    for (final (label, heading) in [
      ('Learn', 'The 4-Stream Waste Classification Matrix'),
      ('Leaderboard', 'EcoSort Leaderboard'),
      ('Contact', 'Contact EcoSort'),
    ]) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(find.text(heading).hitTestable(), findsOneWidget);
    }

    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('header-download-app')).hitTestable(),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Open Menu'));
    await tester.pumpAndSettle();
    for (final label in [
      'Home',
      'About',
      'Games',
      'Learn',
      'Leaderboard',
      'Contact',
    ]) {
      expect(find.text(label).hitTestable(), findsOneWidget);
    }
    await tester.tap(find.text('Learn'));
    await tester.pumpAndSettle();
    expect(
      find.text('The 4-Stream Waste Classification Matrix').hitTestable(),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('download and trailer dialogs work interactively', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp(autoAnimate: false));
    await tester.pumpAndSettle();

    const launcher = MethodChannel('plugins.flutter.io/url_launcher');
    final urls = <String>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(launcher, (call) async {
      urls.add(call.arguments['url'] as String);
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(launcher, null));

    // Test Download Dialog
    final download = find.byKey(const ValueKey('footer-download-app'));
    await tester.ensureVisible(download);
    await tester.pumpAndSettle();
    await tester.tap(download);
    await tester.pumpAndSettle();
    expect(find.text('Download EcoSort'), findsWidgets);
    expect(find.text('Download Android APK'), findsOneWidget);
    expect(find.textContaining('tap Create Account'), findsOneWidget);

    // Trigger download
    await tester.tap(find.text('Download Android APK'));
    await tester.pumpAndSettle();
    expect(urls, [Uri.base.resolve('downloads/ecosort.apk').toString()]);

    // Test Trailer Dialog
    await tester.ensureVisible(find.byKey(const ValueKey('hero-trailer-card')));
    await tester.tap(find.byKey(const ValueKey('hero-trailer-card')));
    await tester.pumpAndSettle();
    expect(find.text('EcoSort Gameplay Preview'), findsOneWidget);
    expect(find.text('0:00 - Island Arrival'), findsWidgets);

    // Switch scenes in trailer
    await tester.tap(find.text('0:38 - Waste Catcher Action').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('Rapid sorting mechanics'), findsOneWidget);

    // Toggle captions
    await tester.tap(find.byTooltip('Toggle Closed Captions'));
    await tester.pumpAndSettle();

    // Close modal
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.text('EcoSort Gameplay Preview'), findsNothing);
  });

  testWidgets('lagoon background honors the site and system motion settings', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());
    await tester.pump(const Duration(seconds: 6));

    final lagoon = find.byKey(const ValueKey('lagoon-background-motion'));
    expect(tester.widget<ScaleTransition>(lagoon).scale.value, greaterThan(1));

    expect(find.text('Motion: On'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('motion-toggle-btn')));
    await tester.pumpAndSettle();
    expect(find.text('Motion: Off'), findsOneWidget);
    expect(tester.widget<ScaleTransition>(lagoon).scale.value, 1);

    // Tap again to restore
    await tester.tap(find.byKey(const ValueKey('motion-toggle-btn')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Motion: On'), findsOneWidget);

    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    await tester.pumpAndSettle();
    expect(find.text('Motion: Off'), findsOneWidget);
    expect(tester.widget<ScaleTransition>(lagoon).scale.value, 1);
  });

  testWidgets(
    'about ecosort preview displays all 4 pillars and learn more navigates to full about page',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MyApp(autoAnimate: false));
      await tester.pumpAndSettle();

      // 4.2 About preview headline and subtitle
      expect(find.text('ABOUT ECOSORT'), findsOneWidget);
      expect(
        find.text('Gamified Environmental Education for a Cleaner Planet'),
        findsOneWidget,
      );

      // The 4 pillars
      expect(find.text('What EcoSort Is'), findsWidgets);
      expect(find.text('Why Waste Segregation Matters'), findsWidgets);
      expect(find.text('How Gameplay Supports Learning'), findsWidgets);
      expect(find.text('Who Can Benefit'), findsWidgets);

      // Switch pillar tab
      await tester.ensureVisible(
        find.text('Why Waste Segregation Matters').first,
      );
      await tester.tap(find.text('Why Waste Segregation Matters').first);
      await tester.pumpAndSettle();
      expect(
        find.textContaining(
          'Over 8 million tons of plastic enter our oceans yearly',
        ),
        findsOneWidget,
      );

      // Tapping Learn More redirects to the full About page
      await tester.ensureVisible(
        find.byKey(const ValueKey('about-learn-more-button')),
      );
      await tester.tap(find.byKey(const ValueKey('about-learn-more-button')));
      await tester.pumpAndSettle();

      // Verify full About page content
      expect(find.text('About EcoSort'), findsOneWidget);
      expect(
        find.text(
          'Protecting Tropical Biodiversity Through Game-Based Learning',
        ),
        findsOneWidget,
      );
      expect(
        find.text('The 4-Stream Waste Classification Matrix'),
        findsOneWidget,
      );
      expect(find.text('Biodegradable'), findsOneWidget);
      expect(find.text('Recyclable'), findsOneWidget);
      expect(find.text('Hazardous & E-Waste'), findsOneWidget);
      expect(find.text('Residual / Non-Recyclable'), findsOneWidget);
      expect(find.text('Meet Captain Shelly'), findsOneWidget);
      expect(find.byTooltip('Back to Home').hitTestable(), findsOneWidget);

      // The full page stacks on a phone and the closing action returns home.
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      final returnButton = find.text('Return to EcoSort');
      await tester.ensureVisible(returnButton);
      await tester.pumpAndSettle();
      await tester.tap(returnButton);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('public-header-logo')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'public Admin Login opens the demo or the configured external site',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MyApp(autoAnimate: false));
      await tester.pumpAndSettle();

      final adminLogin = find.byKey(const ValueKey('public-admin-btn'));
      await tester.tap(adminLogin);
      await tester.pumpAndSettle();
      expect(find.text('Default Demo Credentials'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('login-email')),
        'admin',
      );
      await tester.enterText(
        find.byKey(const ValueKey('login-password')),
        'Admin@123',
      );
      await tester.tap(find.byKey(const ValueKey('continue-to-dashboard')));
      await tester.pumpAndSettle();
      expect(find.byType(AdminDashboard), findsOneWidget);

      const launcherChannel = MethodChannel('plugins.flutter.io/url_launcher');
      const adminUrl = 'https://admin.example.com/login';
      final messenger = tester.binding.defaultBinaryMessenger;
      final openedUrls = <String>[];
      messenger.setMockMethodCallHandler(launcherChannel, (call) async {
        expect(call.method, 'launch');
        openedUrls.add(call.arguments['url'] as String);
        return true;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(launcherChannel, null),
      );
      await tester.pumpWidget(
        const MaterialApp(
          home: PublicHomePage(autoAnimate: false, adminLoginUrl: adminUrl),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(adminLogin);
      await tester.pumpAndSettle();
      expect(openedUrls, [adminUrl]);
      expect(find.text('Default Demo Credentials'), findsNothing);
      expect(find.byKey(const ValueKey('public-header-logo')), findsOneWidget);
    },
  );
}

Future<void> _openAdminModule(
  WidgetTester tester,
  String module, {
  String? section,
}) async {
  final destination = find.descendant(
    of: find.byKey(ValueKey('admin-nav-$module')),
    matching: find.byWidgetPredicate((widget) => widget is TextButton),
  );
  await tester.ensureVisible(destination);
  await tester.tap(destination);
  await tester.pumpAndSettle();
  if (section != null) {
    final subsection = find.byKey(ValueKey('admin-section-$module-$section'));
    await tester.ensureVisible(subsection);
    await tester.tap(subsection);
    await tester.pumpAndSettle();
  }
}

Future<void> _pumpAdminDashboard(WidgetTester tester) async {
  await tester.pumpWidget(const MyApp(startAtAdmin: true));
  await tester.enterText(find.byKey(const ValueKey('login-email')), 'admin');
  await tester.enterText(
    find.byKey(const ValueKey('login-password')),
    'Admin@123',
  );
  await tester.tap(find.byKey(const ValueKey('continue-to-dashboard')));
  await tester.pumpAndSettle();
}

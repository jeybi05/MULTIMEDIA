import 'dart:async';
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
    'Waste Catalog History restores a previous release with a reason',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var version = 2;
      Map<String, dynamic>? restore;
      final client = (await tester.runAsync(
        () async => SupabaseClient(
          'https://waste.test',
          'sb_publishable_test',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
          httpClient: MockClient((request) async {
            final Object data;
            switch (request.url.pathSegments.last) {
              case 'ecosort_waste_admin_library':
                data = {'canEdit': true, 'catalogVersion': version};
              case 'ecosort_waste_admin_history':
                data = [
                  for (final release in [2, 1])
                    {
                      'version': release,
                      'publishedAt': '2026-11-30T01:00:00Z',
                      'itemCount': 40,
                    },
                ];
              case 'ecosort_waste_admin_restore':
                restore = jsonDecode(request.body) as Map<String, dynamic>;
                data = ++version;
              default:
                data = <String, Object?>{};
            }
            return http.Response(
              jsonEncode(data),
              200,
              request: request,
              headers: {'content-type': 'application/json'},
            );
          }),
        ),
      ))!;
      addTearDown(client.dispose);
      await tester.pumpWidget(
        MaterialApp(home: AdminDashboard(supabase: client)),
      );
      await _openAdminModule(tester, 'waste');
      expect(find.text('Published catalog v2'), findsOneWidget);
      await tester.tap(find.text('Catalog History'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Restore'));
      await tester.pumpAndSettle();
      expect(find.text('Restore catalog version 1'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'Reason'),
        'Restore test',
      );
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(restore, {
        'expected_version': 2,
        'source_version': 1,
        'change_reason': 'Restore test',
      });
      expect(find.text('Published catalog v3'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('player profile shows the synced avatar and filters purchases', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const player = {
      'id': 'profile-test',
      'fullName': 'Private test name',
      'displayName': 'Reef Explorer',
      'username': 'reef_one',
      'email': 'reef@example.test',
      'status': 'active',
      'ecoCoins': 40,
      'walletEarned': 110,
      'walletSpent': 70,
    };
    final client = (await tester.runAsync(
      () async => SupabaseClient(
        'https://profiles.test',
        'sb_publishable_test',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient((request) async {
          final data = switch (request.url.pathSegments.last) {
            'ecosort_players_admin_roster' => {
              'players': [player],
            },
            'ecosort_players_admin_full_profile' => {
              'player': {...player, 'avatarId': 'kai'},
              'sections': {
                'wallet': [
                  {
                    'title': 'Emerald border',
                    'fields': {'EcoCoins': -70, 'Type': 'purchase'},
                  },
                  {
                    'title': 'Campaign clear',
                    'fields': {'EcoCoins': 50, 'Type': 'firstClear'},
                  },
                ],
              },
            },
            _ => <String, Object?>{},
          };
          return http.Response(
            jsonEncode(data),
            200,
            request: request,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    ))!;
    addTearDown(client.dispose);
    await tester.pumpWidget(
      MaterialApp(home: AdminDashboard(supabase: client)),
    );
    await _openAdminModule(tester, 'players');
    final open = find.byTooltip('View Reef Explorer');
    await tester.ensureVisible(open);
    await tester.tap(open);
    await tester.pumpAndSettle();
    const portrait = 'assets/expedition/players/avatars/avatar_kai.jpg';
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName == portrait,
      ),
      findsOneWidget,
    );
    final bytes = await tester.runAsync(() => rootBundle.load(portrait));
    expect(bytes?.lengthInBytes, greaterThan(0));
    await tester.tap(find.byKey(const ValueKey('player-profile-rewards')));
    await tester.pumpAndSettle();
    expect(find.text('40 EcoCoins'), findsOneWidget);
    expect(find.text('Emerald border'), findsOneWidget);
    expect(find.text('Campaign clear'), findsOneWidget);
    final purchases = find.text('Purchases');
    await tester.ensureVisible(purchases);
    await tester.tap(purchases);
    await tester.pumpAndSettle();
    expect(find.text('Emerald border'), findsOneWidget);
    expect(find.text('Campaign clear'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'Supabase login checks the admin grant and reads the live quiz bank',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var adminGranted = false;
      var rejectCredentials = false;
      var bankRequests = 0;
      var signInRequests = 0;
      var playerOnline = true;
      final reportRequests = <Map<String, Object?>>[];
      final learningRequests = <Map<String, Object?>>[];
      Map<String, dynamic>? workbenchRequest;
      int saveWorkbench(http.Request request) {
        workbenchRequest = jsonDecode(request.body) as Map<String, dynamic>;
        return 1;
      }

      var policyRevision = 1;
      Map<String, Object?>? publishedPolicy;
      const initialPolicy = {
        'minimumAttempts': 5,
        'masteryThreshold': 80,
        'rules': ['category'],
        'articles': {},
      };
      int publishPolicy(http.Request request) {
        final args = jsonDecode(request.body) as Map<String, Object?>;
        expect(args['expected_revision'], policyRevision);
        publishedPolicy = args['config'] as Map<String, Object?>;
        return ++policyRevision;
      }

      const learningSummary = {
        'players': 1,
        'attempts': 4,
        'correct': 3,
        'incorrect': 1,
        'accuracy': 75,
        'status': 'insufficient',
      };
      const learningBreakdowns = {
        'categories': [
          {'id': 'recyclable', ...learningSummary},
        ],
        'mazeMaterials': [
          {'id': 'paper', ...learningSummary},
        ],
      };
      Map<String, Object?> learningData(http.Request request) {
        final args = jsonDecode(request.body) as Map<String, Object?>;
        learningRequests.add(args);
        return {
          'summary': learningSummary,
          'breakdowns': learningBreakdowns,
          'recommendations': [],
          'preview': args.containsKey('preview'),
          'revision': 1,
        };
      }

      Map<String, Object?> reportData(http.Request request) {
        expect(request.headers['authorization'], 'Bearer mock-access-token');
        final args = jsonDecode(request.body) as Map<String, Object?>;
        reportRequests.add(args);
        final filter = args['filters'] as Map<String, Object?>;
        if (args['dataset']
            case 'transactions' ||
                'economyTrend' ||
                'cosmetics' ||
                'ownership') {
          return {
            'metrics': args['dataset'] == 'ownership' ? [] : [50, 12, 1, 5],
            'rows': switch (args['dataset']) {
              'transactions' => [
                ['2026-11-30 12:00:00', 'purchase', 'Shop', -12],
              ],
              'economyTrend' => [
                for (var day = 1; day <= 50; day++)
                  [
                    DateTime.utc(2026, 10, day).toIso8601String().substring(0, 10),
                    day * 100000,
                    day * 70000,
                    1,
                    5,
                    0,
                  ],
              ],
              'cosmetics' => [
                ['Explorer badge', 1, 12],
              ],
              _ => [
                ['Explorer badge', 1],
              ],
            },
            'hasMore': false,
          };
        }
        final rows = args['page_offset'] == 50
            ? [
                ['Eco Quiz', null, null, 1, 1, 1, 0, 100, 0, 500, 100, 3, 80],
              ]
            : [
                [
                  'Waste Catcher',
                  null,
                  null,
                  1,
                  1,
                  1,
                  0,
                  100,
                  0,
                  650,
                  87.5,
                  2,
                  80,
                ],
              ];
        return {
          'metrics': [2, 1, 2, 93.8],
          'rows': filter['player'] == 'unknown' ? [] : rows,
          'hasMore': filter['player'] != 'unknown' && args['page_offset'] == 0,
        };
      }

      final releaseFirstSignIn = Completer<void>();
      String? publishedGuidance;
      const player = {
        'id': 'c536668f-e211-42a4-963a-2672eaeb6061',
        'fullName': 'Supabase Player',
        'username': 'pilot',
        'email': 'player@example.test',
        'status': 'active',
        'quizAttempts': 1,
      };
      var suspended = false;
      Map<String, Object?>? wasteDraft;
      Map<String, Object?> saveWasteDraft(http.Request request) {
        final body = jsonDecode(request.body) as Map<String, Object?>;
        expect(request.headers['authorization'], 'Bearer mock-access-token');
        expect(body['item_id'], 'aaa-shared-specimen');
        expect(body['expected_revision'], isNull);
        expect(body['operation'], 'draft');
        final record = body['item_record'] as Map<String, Object?>;
        expect(record['name'], 'AAA Shared Specimen');
        wasteDraft = {...record, 'status': 'Draft', 'revision': 1};
        return {'revision': 1, 'catalogVersion': null};
      }

      Map<String, Object?> connectedPlayer() => {
        ...player,
        'status': suspended ? 'suspended' : 'active',
        'emailVerified': true,
        'permissions': [
          suspended ? 'reactivate' : 'suspend',
          'requestCorrection',
        ],
      };
      Map<String, Object?> suspendPlayer(http.Request request) {
        final action = jsonDecode(request.body) as Map<String, Object?>;
        expect(request.headers['authorization'], 'Bearer mock-access-token');
        expect(action['target_player'], player['id']);
        expect(action['action_name'], 'suspend');
        expect(action['details'], {'reason': 'Test moderation decision'});
        expect(action['operation_id'], matches(r'^[0-9a-f-]{36}$'));
        suspended = true;
        return {'actionId': action['operation_id']};
      }

      final client = (await tester.runAsync(
        () async => SupabaseClient(
          'https://test.example',
          'sb_publishable_test',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
          httpClient: MockClient((request) async {
            if (request.url.path == '/auth/v1/token' && ++signInRequests == 1) {
              await releaseFirstSignIn.future;
            }
            if (request.url.path == '/auth/v1/token' && rejectCredentials) {
              return http.Response(
                '{"message":"Invalid login credentials","error_code":"invalid_credentials"}',
                400,
                headers: {'content-type': 'application/json'},
                request: request,
              );
            }
            final data = switch (request.url.path) {
              '/rest/v1/rpc/ecosort_admin_report' => reportData(request),
              '/rest/v1/rpc/ecosort_admin_report_levels' => [],
              '/rest/v1/rpc/ecosort_learning_admin_report' ||
              '/rest/v1/rpc/ecosort_learning_admin_profile' => learningData(
                request,
              ),
              '/rest/v1/rpc/ecosort_learning_admin_policy' => {
                'history': [
                  if (publishedPolicy != null)
                    {
                      'revision': policyRevision,
                      'configuration': publishedPolicy,
                    },
                  {'revision': 1, 'configuration': initialPolicy},
                ],
                'articles': [],
              },
              '/rest/v1/rpc/ecosort_learning_admin_publish' => publishPolicy(
                request,
              ),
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
              '/rest/v1/rpc/ecosort_players_admin_action' => suspendPlayer(
                request,
              ),
              '/rest/v1/rpc/ecosort_players_admin_roster' => {
                'players': [
                  {...connectedPlayer(), 'online': playerOnline},
                  if (playerOnline) {...connectedPlayer(), 'online': true},
                ],
                'canExport': true,
              },
              '/rest/v1/rpc/ecosort_admin_dashboard' => {
                'summary': {
                  'totalRegisteredPlayers': 1,
                  'activePlayers': 1,
                  'onlineQuizAttempts': 2,
                },
                'charts': {
                  'registrations': [
                    {
                      'label': (jsonDecode(request.body) as Map)['to_date'],
                      'value': 1,
                    },
                  ],
                  'onlineQuizAttempts': <Object?>[],
                },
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
              '/rest/v1/rpc/ecosort_eco_admin_save_asset_manifest' =>
                saveWorkbench(request),
              '/rest/v1/rpc/ecosort_eco_admin_catalog' => [
                {
                  'id': 'bins-nature',
                  'category': 'catcherBinSkin',
                  'asset_manifest': null,
                  'name': 'Published test bins',
                  'description': '',
                  'price': 100,
                  'available': true,
                  'included': false,
                  'status': 'published',
                  'min_level': 1,
                  'revision': 1,
                },
                {
                  'id': 'avatar-ecologist',
                  'category': 'playerAvatar',
                  'name': 'Master Ecologist Portrait',
                  'price': null,
                  'available': true,
                  'included': false,
                  'status': 'retired',
                  'min_level': 1,
                  'revision': 1,
                },
                {
                  'id': 'border-sapphire',
                  'category': 'avatarBorder',
                  'name': 'Sapphire Border',
                  'price': 500,
                  'available': true,
                  'included': false,
                  'status': 'published',
                  'min_level': 1,
                  'revision': 1,
                },
              ],
              '/rest/v1/rpc/ecosort_progress_admin' => {
                'today': '2026-11-30',
                'templates': [
                  {
                    'id': 'verified-test-shift',
                    'title': 'Verified test shift',
                    'description': 'Clear a training level',
                    'mode': 'catcher',
                    'objective': 'clear',
                    'target': 1,
                    'min_accuracy': 80,
                    'coins': 77,
                    'status': 'published',
                    'revision': 1,
                  },
                ],
                'claims': [
                  {
                    'kind': 'daily',
                    'player_id': player['id'],
                    'source': 'verified-test-shift',
                    'amount': 77,
                    'claimed_at': '2026-11-30T03:00:00Z',
                  },
                ],
              },
              '/rest/v1/rpc/ecosort_eco_admin_monitor' => {
                'issued': 140,
                'spent': 100,
                'transactions': [
                  {
                    'player_id': player['id'],
                    'description': 'Published test bins',
                    'amount': -100,
                    'kind': 'purchase',
                    'related_id': 'bins-nature',
                  },
                ],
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
              '/rest/v1/rpc/ecosort_waste_admin_save' => saveWasteDraft(
                request,
              ),
              '/rest/v1/rpc/ecosort_waste_admin_library' => {
                'canEdit': true,
                'catalogVersion': 1,
                'items': {'aaa-shared-specimen': ?wasteDraft},
                'publishedItems': {
                  'banana': {
                    'id': 'banana',
                    'name': 'Banana peel',
                    'guide': true,
                    'status': 'Published',
                    'image': 'assets/expedition/games/waste/banana.webp',
                  },
                },
                'levels': <String, Object?>{},
              },
              '/rest/v1/rpc/ecosort_players_admin_full_profile' => {
                'code': 'PGRST202',
                'message': 'Function not available in this test environment.',
              },
              '/rest/v1/rpc/ecosort_players_admin_profile' => {
                'player': connectedPlayer(),
                'sections': {
                  'accountActivity': [
                    if (suspended)
                      {
                        'title': 'Account suspended',
                        'fields': {'Reason': 'Test moderation decision'},
                      },
                  ],
                  'gameHistory': [
                    {
                      'title': 'Sorting Basics',
                      'fields': {
                        'Mode': 'Waste Catcher',
                        'Result': 'Completed',
                        'Score': 800,
                        'Accuracy': '100.00%',
                        'XP': 80,
                        'Stars': 3,
                        'Played At': '2026-11-29T12:30:00Z',
                      },
                    },
                    {
                      'title': 'Submitted specimen question',
                      'fields': {
                        'Mode': 'Online quiz pilot',
                        'Question ID': 'visual-banana',
                        'Result': 'Correct',
                        'Submitted (UTC)': '2026-11-29 12:15:00',
                      },
                    },
                  ],
                  'performance': [
                    {
                      'title': 'Online quiz pilot',
                      'fields': {
                        'Accuracy': '100.0%',
                        'Correct': 1,
                        'Incorrect': 0,
                      },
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
              switch (data) {
                {'code': '42501'} => 403,
                {'code': 'PGRST202'} => 404,
                _ => 200,
              },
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
      await tester.pump();
      expect(tester.widget<FilledButton>(submit).onPressed, isNull);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      releaseFirstSignIn.complete();
      await tester.pumpAndSettle();
      expect(
        find.text('This account has not been granted EcoSort admin access.'),
        findsOneWidget,
      );
      expect(client.auth.currentSession, isNull);
      expect(signInRequests, 1);
      rejectCredentials = true;
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(
        find.text('Sign-in failed. Check your email and password.'),
        findsOneWidget,
      );
      rejectCredentials = false;
      adminGranted = true;
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.text('Dashboard player registration'), findsOneWidget);
      Finder dashboardMetric(String name, String value) => find.descendant(
        of: find.byKey(ValueKey('dashboard-summary-$name')),
        matching: find.text(value),
      );
      expect(dashboardMetric('onlineNow', '1'), findsOneWidget);
      expect(dashboardMetric('activePlayers', '1'), findsOneWidget);
      playerOnline = false;
      await tester.pump(const Duration(seconds: 20));
      await tester.pumpAndSettle();
      expect(dashboardMetric('onlineNow', '0'), findsOneWidget);
      expect(dashboardMetric('activePlayers', '1'), findsOneWidget);
      expect(
        find.bySemanticsIdentifier('dashboard-chart-point-0'),
        findsOneWidget,
      );
      final today = DateTime.now().toUtc();
      final firstDay = today.subtract(const Duration(days: 6));
      final firstLabel = firstDay.toIso8601String().split('T').first;
      final firstPoint = find.bySemanticsIdentifier('dashboard-chart-point-0');
      await tester.ensureVisible(firstPoint);
      await tester.tap(firstPoint);
      await tester.pumpAndSettle();
      expect(find.text('$firstLabel · 0'), findsOneWidget);
      await _openAdminModule(tester, 'dashboard', section: 'Recent Activities');
      expect(find.text('Dashboard player registration'), findsOneWidget);
      await _openAdminModule(tester, 'quiz');
      expect(find.text('A live Supabase question.'), findsOneWidget);
      final addQuiz = find.text('Add Question').first;
      await tester.ensureVisible(addQuiz);
      await tester.tap(addQuiz);
      await tester.pumpAndSettle();
      expect(find.text('Question artwork'), findsOneWidget);
      expect(find.text('Upload image'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(bankRequests, greaterThanOrEqualTo(3));
      await _openAdminModule(tester, 'players');
      expect(find.text('Supabase Player'), findsOneWidget);
      expect(find.text('Quiz attempts'), findsOneWidget);
      expect(find.text('Lucas Martin'), findsNothing);
      await tester.ensureVisible(find.text('Supabase Player'));
      await tester.tap(find.text('Supabase Player'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Learning Performance'));
      await tester.pumpAndSettle();
      expect(find.text('Online quiz pilot'), findsOneWidget);
      expect(find.text('Correct · 1'), findsOneWidget);
      final progress = find.text('Learning Progress');
      await tester.ensureVisible(progress);
      await tester.tap(progress);
      await tester.pumpAndSettle();
      expect(find.text('Maze material performance'), findsOneWidget);
      expect(
        find.text('Too few recorded classifications to assess mastery.'),
        findsOneWidget,
      );
      expect(learningRequests.last, {'player_id': player['id']});
      await tester.pageBack();
      await tester.pumpAndSettle();
      await _openAdminModule(tester, 'players', section: 'Player Records');
      final playerSearch = find.byKey(const ValueKey('player-record-search'));
      await tester.ensureVisible(playerSearch);
      await tester.enterText(playerSearch, 'Supabase Player');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Supabase Player').last);
      await tester.pumpAndSettle();
      expect(find.text('Sorting Basics'), findsOneWidget);
      await tester.ensureVisible(find.text('Sorting Basics'));
      await tester.tap(find.text('Sorting Basics'));
      await tester.pumpAndSettle();
      expect(find.text('Record details'), findsOneWidget);
      expect(find.text('100.00%'), findsOneWidget);
      expect(find.text('Played At'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Submitted specimen question'), findsOneWidget);
      await tester.ensureVisible(find.text('Submitted specimen question'));
      await tester.tap(find.text('Submitted specimen question'));
      await tester.pumpAndSettle();
      expect(find.text('Record details'), findsOneWidget);
      expect(find.text('visual-banana'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      await _openAdminModule(tester, 'players', section: 'Account Management');
      expect(find.text('Loaded roster distribution'), findsOneWidget);
      expect(find.byKey(const ValueKey('players-chart-period')), findsOneWidget);
      await tester.ensureVisible(find.text('Supabase Player'));
      await tester.tap(find.text('Supabase Player'));
      await tester.pumpAndSettle();
      expect(find.text('Email verification'), findsOneWidget);
      final suspend = find.byKey(const ValueKey('player-action-suspend'));
      await tester.ensureVisible(suspend);
      await tester.tap(suspend);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('player-form-reason')),
        'Test moderation decision',
      );
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(suspended, isTrue);
      expect(
        find.byKey(const ValueKey('player-action-reactivate')),
        findsOneWidget,
      );
      expect(find.text('Account suspended'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await _openAdminModule(tester, 'archive');
      final edit = find.byTooltip('Edit educational content for Banana peel');
      await tester.ensureVisible(edit);
      await tester.tap(edit);
      await tester.pumpAndSettle();
      expect(find.text('Specimen artwork'), findsOneWidget);
      expect(find.text('Replace image'), findsOneWidget);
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
      await _openAdminModule(tester, 'reports');
      expect(find.text('93.8%'), findsOneWidget);
      expect(find.text('Completion Rate'), findsOneWidget);
      expect(find.text('2 completed'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('report-section-Economy Reports')),
        findsOneWidget,
      );
      final reportPlayer = find.widgetWithText(
        TextField,
        'Player username or ID',
      );
      await tester.ensureVisible(reportPlayer);
      await tester.enterText(reportPlayer, 'pilot');
      await tester.tap(find.text('Apply Filters'));
      await tester.pumpAndSettle();
      expect(reportRequests.last['filters'], {'player': 'pilot'});
      String? reportCsv;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          reportCsv = (call.arguments as Map)['text'] as String;
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      await tester.ensureVisible(find.text('Export'));
      await tester.tap(find.text('Export'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('CSV (.csv)'));
      await tester.pumpAndSettle();
      expect(reportRequests.sublist(reportRequests.length - 2), [
        {
          'dataset': 'games',
          'filters': {'player': 'pilot'},
          'page_offset': 0,
        },
        {
          'dataset': 'games',
          'filters': {'player': 'pilot'},
          'page_offset': 50,
        },
      ]);
      expect(
        reportCsv,
        allOf(
          contains('Game Performance'),
          contains('Date range'),
          contains('Generated (UTC)'),
          contains('player = pilot'),
          contains('Waste Catcher'),
          contains('Eco Quiz'),
          isNot(contains('player@example.test')),
        ),
      );
      final print = find.text('Print Report');
      await tester.ensureVisible(print);
      await tester.tap(print);
      await tester.pumpAndSettle();
      expect(
        reportRequests.reversed.take(2).map((request) => request['page_offset']),
        [50, 0],
      );
      await tester.ensureVisible(find.text('Level Performance'));
      await tester.tap(find.text('Level Performance'));
      await tester.pumpAndSettle();
      expect(reportRequests.last['dataset'], 'levels');
      expect(find.text('Total Game Sessions'), findsNothing);
      expect(find.text('Campaign results by level'), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Clear %')).dx,
        lessThan(tester.getTopLeft(find.text('XP earned')).dx),
      );
      expect(
        tester.getTopLeft(find.text('XP earned')).dx,
        lessThan(tester.getTopLeft(find.text('Attempts')).dx),
      );
      final economy = find.byKey(
        const ValueKey('report-section-Economy Reports'),
      );
      await tester.ensureVisible(economy);
      await tester.tap(economy);
      await tester.pumpAndSettle();
      expect(find.text('EcoCoins Issued'), findsOneWidget);
      expect(find.text('-12'), findsOneWidget);
      for (final (view, content) in const [
        ('economyTrend', 'EcoCoins activity by day'),
        ('cosmetics', 'Explorer badge'),
        ('ownership', 'Explorer badge'),
      ]) {
        final tab = find.byKey(ValueKey('report-view-$view'));
        await tester.ensureVisible(tab);
        await tester.tap(tab);
        await tester.pumpAndSettle();
        expect(reportRequests.last['dataset'], view);
        expect(find.text(content), findsOneWidget);
        expect(find.text('EcoCoins Issued'), findsNothing);
        if (view == 'economyTrend') {
          for (final width in [820.0, 450.0]) {
            tester.view.physicalSize = Size(width, 900);
            await tester.pumpAndSettle();
            await tester.ensureVisible(find.text(content));
            expect(tester.takeException(), isNull);
          }
          tester.view.physicalSize = const Size(1280, 900);
          await tester.pumpAndSettle();
        }
        await tester.ensureVisible(find.text('Export'));
        await tester.tap(find.text('Export'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('CSV (.csv)'));
        await tester.pumpAndSettle();
        expect(reportRequests.last['dataset'], view);
        expect(reportCsv, isNot(contains('Confirmed Transactions')));
      }
      final otherReports = find.byTooltip('Other reports');
      await tester.ensureVisible(otherReports);
      await tester.tap(otherReports);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Learning Analytics').last);
      await tester.pumpAndSettle();
      expect(find.text('Classification accuracy'), findsOneWidget);
      final subjectFilter = find.widgetWithText(
        TextField,
        'Player username or ID',
      );
      await tester.enterText(subjectFilter, 'pilot');
      await tester.tap(find.text('Apply Filters'));
      await tester.pumpAndSettle();
      expect(learningRequests.last, {
        'filters': {'player': 'pilot'},
      });
      final policyTab = find.byKey(
        const ValueKey('learning-Recommendation policy'),
      );
      await tester.ensureVisible(policyTab);
      await tester.tap(policyTab);
      await tester.pumpAndSettle();
      expect(find.text('Policy history'), findsOneWidget);
      final subject = find.widgetWithText(TextField, 'Player account UUID');
      await tester.ensureVisible(subject);
      await tester.enterText(subject, player['id'] as String);
      final preview = find.text('Preview Draft');
      await tester.ensureVisible(preview);
      await tester.tap(preview);
      await tester.pumpAndSettle();
      expect(
        learningRequests.last['preview'],
        containsPair('minimumAttempts', 5),
      );
      expect(find.text('Draft preview · unpublished'), findsOneWidget);
      final minimum = find.widgetWithText(
        TextFormField,
        'Minimum recorded attempts',
      );
      final publish = find.text('Publish Policy');
      await tester.ensureVisible(minimum);
      await tester.enterText(minimum, '2');
      await tester.ensureVisible(publish);
      await tester.tap(publish);
      await tester.pumpAndSettle();
      expect(publishedPolicy, isNull);
      expect(find.text('Enter a whole number from 3 to 100'), findsOneWidget);
      await tester.enterText(minimum, '7');
      await tester.tap(publish);
      await tester.pumpAndSettle();
      expect(publishedPolicy, containsPair('minimumAttempts', 7));
      expect(find.textContaining('Published revision 2'), findsOneWidget);
      await _openAdminModule(tester, 'waste', section: 'Categories');
      for (final (index, name) in [
        'Biodegradable', 'Recyclable', 'Residual', 'Special Waste',
      ].indexed) {
        final edit = find.widgetWithText(OutlinedButton, 'Edit Guidance').at(index);
        await tester.ensureVisible(edit);
        await tester.tap(edit);
        await tester.pumpAndSettle();
        expect(find.text('Edit $name guidance'), findsOneWidget);
        expect(find.text('Upload artwork'), findsOneWidget);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
      }
      await _openAdminModule(tester, 'waste');
      expect(find.text('Published catalog v1'), findsOneWidget);
      final add = find.text('Add Waste Item');
      await tester.ensureVisible(add);
      await tester.tap(add);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('waste-item-name')),
        'AAA Shared Specimen',
      );
      await tester.tap(find.text('Save item'));
      await tester.pumpAndSettle();
      expect(wasteDraft, isNotNull);
      expect(find.text('AAA Shared Specimen'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await _openAdminModule(tester, 'shop');
      expect(find.text('Published test bins'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Published test bins')).dx,
        lessThan(tester.getTopLeft(find.text('Sapphire Border')).dx),
      );
      tester.view.physicalSize = const Size(450, 900);
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('Published test bins')).dy,
        lessThan(tester.getTopLeft(find.text('Sapphire Border')).dy),
      );
      tester.view.physicalSize = const Size(1280, 900);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, 'Avatar borders'));
      await tester.pumpAndSettle();
      expect(find.text('Published test bins'), findsNothing);
      expect(find.byTooltip('Edit Sapphire Border'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              widget.image is AssetImage &&
              (widget.image as AssetImage).assetName.endsWith(
                '/border-sapphire.png',
              ),
        ),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(ChoiceChip, 'All categories'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create custom item'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Square output is required. Use the focal controls to position the crop.',
        ),
        findsOneWidget,
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Display name'),
        'Coastal Explorer',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'EcoCoins price'),
        '150',
      );
      await tester.tap(find.text('Save draft'));
      await tester.pumpAndSettle();
      expect(
        find.text('Add artwork for every required runtime slot before saving.'),
        findsOneWidget,
      );
      final type = find.byKey(const ValueKey('cosmetic-draft-type'));
      await tester.ensureVisible(type);
      await tester.tap(type);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Waste Catcher bin skins').last);
      await tester.pumpAndSettle();
      for (final label in [
        'Biodegradable',
        'Recyclable',
        'Residual',
        'Special waste',
      ]) {
        expect(find.widgetWithText(ChoiceChip, label), findsOneWidget);
      }
      final singleBin = find.text('Single bin skin');
      await tester.ensureVisible(singleBin);
      await tester.tap(singleBin);
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ChoiceChip, 'Biodegradable'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Recyclable'), findsNothing);
      expect(find.text('0 of 1 required runtime slots ready.'), findsOneWidget);
      expect(find.text('Inherited · Classic'), findsNWidgets(3));
      expect(
        find.textContaining('Representative Android layout'),
        findsOneWidget,
      );
      final dropTarget = find.byType(CosmeticArtworkDropTarget);
      await tester.runAsync(() async {
        final source = await rootBundle.load(
          'assets/expedition/games/bins/bin_green.png',
        );
        await tester
            .widget<CosmeticArtworkDropTarget>(dropTarget)
            .onDrop(
              source.buffer.asUint8List(
                source.offsetInBytes,
                source.lengthInBytes,
              ),
            );
      });
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('1 of 1 required runtime slots ready.'), findsOneWidget);
      expect(find.text('Original'), findsOneWidget);
      expect(find.text('Processed'), findsOneWidget);
      expect(find.text('Apply adjustment'), findsOneWidget);
      expect(
        find.textContaining('Representative Android layout'),
        findsOneWidget,
      );
      final compact = find.text('Compact phone');
      await tester.ensureVisible(compact);
      await tester.tap(compact);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<SegmentedButton<bool>>(
              find.ancestor(
                of: compact,
                matching: find.byType(SegmentedButton<bool>),
              ),
            )
            .selected,
        {false},
      );
      await tester.ensureVisible(type);
      await tester.tap(type);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Player titles').last);
      await tester.pumpAndSettle();
      expect(
        find.text('The title uses text at runtime. Artwork is optional.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Save draft'));
      await tester.pumpAndSettle();
      expect(workbenchRequest?['expected_revision'], 0);
      expect(workbenchRequest?['manifest']['mode'], 'titleText');
      expect(workbenchRequest?['manifest']['runtime'], isEmpty);
      expect(workbenchRequest?['manifest']['thumbnail'], isNull);
      await tester.tap(find.text('Create offer'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Master Ecologist Portrait').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save offer'));
      await tester.pumpAndSettle();
      expect(
        find.text('Upload a Shop image before saving this offer.'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();
      final editOffer = find.byTooltip('Edit Published test bins');
      await tester.ensureVisible(editOffer);
      await tester.tap(editOffer);
      await tester.pumpAndSettle();
      expect(
        find.widgetWithText(
          TextFormField,
          'EcoCoins price (blank for reward only)',
        ),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();
      final transactions = find.byKey(const ValueKey('admin-tab-transactions'));
      await tester.ensureVisible(transactions);
      await tester.tap(transactions);
      await tester.pumpAndSettle();
      expect(find.text('-100 EcoCoins'), findsOneWidget);
      expect(find.text('Published test bins'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              widget.image is AssetImage &&
              (widget.image as AssetImage).assetName.endsWith(
                '/bins-nature.png',
              ),
        ),
        findsOneWidget,
      );
      await _openAdminModule(tester, 'dailyChallenges');
      expect(find.text('Verified test shift'), findsOneWidget);
      await tester.tap(find.byTooltip('Edit Verified test shift'));
      await tester.pumpAndSettle();
      expect(find.text('Edit challenge template'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();
      final claims = find.byKey(const ValueKey('admin-tab-reward-claims'));
      await tester.ensureVisible(claims);
      await tester.tap(claims);
      await tester.pumpAndSettle();
      expect(find.text('77 EcoCoins'), findsOneWidget);
      expect(find.text('Verified test shift'), findsOneWidget);
      await tester.tap(find.byTooltip('Admin account'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Logout'));
      await tester.pumpAndSettle();
      expect(client.auth.currentSession, isNull);
      expect(find.text('Admin Email'), findsOneWidget);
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

    await tester.tap(find.text('Preview credentials'));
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

    await tester.tap(find.byTooltip('Admin account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Logout'));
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
    await tester.tap(find.byTooltip('Admin account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Logout'));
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
      const Size(1366, 768),
      const Size(1440, 900),
      const Size(1600, 900),
      const Size(1920, 1080),
    ]) {
      tester.view.physicalSize = viewport;
      await tester.pumpWidget(const MyApp(startAtAdmin: true));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('login-back-to-website')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('login-back-to-website')).hitTestable(),
        findsOneWidget,
      );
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
      expect(find.text('Reports & Analytics'), findsWidgets);

      await _openAdminModule(tester, 'dashboard');
      final addWasteItem = find.text('Add Waste Item');
      await tester.ensureVisible(addWasteItem);
      await tester.tap(addWasteItem);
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
      String? reportCsv;
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          reportCsv = (call.arguments as Map)['text'] as String;
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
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
      expect(find.text('One observation in this period'), findsOneWidget);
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

      final generate = find.text('Generate Report');
      await tester.ensureVisible(generate);
      await tester.tap(generate);
      await tester.pumpAndSettle();
      expect(find.text('Export Dashboard Report'), findsOneWidget);
      expect(find.text('Excel (.xlsx)'), findsOneWidget);
      await tester.tap(find.text('CSV (.csv)'));
      await tester.pumpAndSettle();
      final today = requests.last.queryParameters['from'];
      expect(reportCsv, contains('"Date range","$today to $today (Local time)"'));
      expect(reportCsv, contains('"New Players","0","Selected reporting period"'));
      expect(reportCsv, contains('"Total Registered Players","27","All registered accounts"'));
      expect(reportCsv, isNot(contains('"Online Now"')));
      await tester.ensureVisible(find.text('Refresh data'));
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

  testWidgets('Supabase campaign statistics load and refresh for all three games', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final attempts = {'catcher': 71, 'maze': 82, 'quiz': 93};
    final requested = <String>[];
    final client = (await tester.runAsync(
      () async => SupabaseClient(
        'https://statistics.test',
        'sb_publishable_test',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient((request) async {
          final endpoint = request.url.path.split('/').last;
          Object response = const <String, Object?>{};
          if (endpoint == 'ecosort_game_statistics') {
            final mode = (jsonDecode(request.body) as Map)['mode_id'] as String;
            requested.add(mode);
            response = {'totalAttempts': attempts[mode], 'averageDurationSeconds': 19};
          } else if (endpoint == 'ecosort_notifications') {
            response = const [];
          }
          return http.Response(
            jsonEncode(response), 200, request: request,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    ))!;
    addTearDown(client.dispose);
    await tester.pumpWidget(MaterialApp(home: AdminDashboard(supabase: client)));
    await tester.pumpAndSettle();
    for (final (label, mode) in [
      ('Waste Catcher', 'catcher'),
      ('Maze Waste Sorting', 'maze'),
      ('Eco Quiz', 'quiz'),
    ]) {
      await _openAdminModule(tester, 'games', section: label);
      expect(requested.last, mode);
      expect(find.text('${attempts[mode]}'), findsOneWidget);
      expect(find.text('19 s'), findsOneWidget);
    }
    attempts['quiz'] = 94;
    final refresh = find.byTooltip('Refresh game statistics');
    await tester.ensureVisible(refresh);
    await tester.tap(refresh);
    await tester.pumpAndSettle();
    expect(find.text('94'), findsOneWidget);
    attempts['quiz'] = 95;
    await tester.pump(const Duration(seconds: 30));
    await tester.pumpAndSettle();
    expect(find.text('95'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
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
      await tester.ensureVisible(open);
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

  testWidgets('admin drawer lists the ten workspaces and opens their tabs', (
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
    const labels = [
      'Dashboard',
      'Players',
      'Game Management',
      'Waste Library',
      'Shop & Economy',
      'Challenges & Achievements',
      'Leaderboards',
      'Reports & Analytics',
      'Content Management',
      'System Settings',
    ];
    final items = tester.widgetList<TextButton>(
      find.descendant(of: sidebar, matching: find.byType(TextButton)),
    );
    expect(items, hasLength(10));
    for (final label in labels) {
      expect(
        find.descendant(of: sidebar, matching: find.text(label)),
        findsOneWidget,
      );
      expect(find.byTooltip('Show $label sections'), findsNothing);
    }
    expect(find.byKey(const ValueKey('admin-account-area')), findsOneWidget);
    expect(find.byTooltip('Admin account'), findsOneWidget);

    await _openAdminModule(tester, 'dailyChallenges', section: 'Scheduling');
    final scheduling = find.byKey(
      const ValueKey('admin-section-dailyChallenges-Scheduling'),
    );
    expect(tester.widget<ChoiceChip>(scheduling).selected, isTrue);
    expect(find.textContaining('This section is planned.'), findsOneWidget);

    await _openAdminModule(tester, 'waste');
    expect(find.byKey(const ValueKey('admin-tab-waste-items')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('admin-tab-categories-materials')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('admin-tab-eco-archive')), findsOneWidget);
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
    expect(find.text('Top Performing Learners'), findsOneWidget);

    final modeFilter = find.byKey(const ValueKey('leaderboard-mode-filter'));
    await tester.ensureVisible(modeFilter);
    await tester.tap(modeFilter);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eco Quiz').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Apply Filters'));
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
    expect(find.text('Total Game Sessions'), findsOneWidget);
    expect(find.text('Export'), findsOneWidget);
    await tester.ensureVisible(find.text('Export'));
    await tester.tap(find.text('Export'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('CSV (.csv)'));
    await tester.pumpAndSettle();
    expect(find.text('Report CSV copied to clipboard.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await _openAdminModule(tester, 'leaderboards');
    await tester.pumpAndSettle();
    expect(find.text('Celebrate steady learning progress.'), findsOneWidget);
    await tester.tap(find.text('Export'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('CSV (.csv)'));
    await tester.pumpAndSettle();
    expect(find.text('Report CSV copied to clipboard.'), findsOneWidget);
  });

  testWidgets(
    'analytics labels preview records and applies reporting periods',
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
      final bars = tester.widgetList<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(bars.map((bar) => bar.value), everyElement(.25));
      expect(bars, hasLength(4));
      expect(find.text('Frequently Missed Items'), findsOneWidget);
      expect(find.text('Used tissue'), findsNothing);
      expect(find.textContaining('verified specimen attempts'), findsOneWidget);

      await tester.ensureVisible(find.text('Print'));
      await tester.tap(find.text('Print'));
      await tester.pumpAndSettle();
      expect(
        find.text('Use your browser’s Print command to print this report.'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      final period = find.byKey(const ValueKey('reports-date-range'));
      await tester.ensureVisible(period);
      await tester.tap(period);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Last 7 Days').last);
      await tester.pumpAndSettle();
      expect(find.text('Showing all time'), findsOneWidget);
      await tester.tap(find.text('Apply Date Range'));
      await tester.pumpAndSettle();
      expect(find.text('Showing last 7 days'), findsOneWidget);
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
      final mazeAssignments = find.text('Assign levels · Maze Waste Sorting');
      await tester.ensureVisible(mazeAssignments);
      await tester.tap(mazeAssignments);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Then choose the same material under Maze bin'),
        findsOneWidget,
      );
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
      final material = find.widgetWithText(
        DropdownButtonFormField<String>,
        'Material type',
      );
      await tester.ensureVisible(material);
      await tester.tap(material);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Plastic').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Games and visibility'));
      await tester.pumpAndSettle();
      final mazeBin = find.widgetWithText(
        DropdownButtonFormField<String>,
        'Maze bin',
      );
      await tester.ensureVisible(mazeBin);
      await tester.tap(mazeBin);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Plastic').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(mazeAssignments);
      await tester.tap(mazeAssignments);
      await tester.pumpAndSettle();
      expect(find.text('2. Material Discovery'), findsOneWidget);
      expect(find.text('1. First Garden Path'), findsNothing);
      final mazeToggle = find.text('Available in Maze Waste Sorting');
      await tester.ensureVisible(mazeToggle);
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
    await tester.ensureVisible(
      find.text('Clean glass jars can be recyclable.'),
    );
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

      expect(find.text('Player directory'), findsOneWidget);
      expect(find.text('Registered players'), findsOneWidget);
      expect(find.text('Players online now'), findsOneWidget);
      for (final removed in [
        'New registrations',
        'Online quiz participants',
        'Player activity trend',
        'Loaded roster distribution',
        'Online quiz results',
      ]) {
        expect(find.text(removed), findsNothing);
      }
      expect(find.byTooltip('View Lucas Martin').hitTestable(), findsOneWidget);
      for (final heading in [
        'Player',
        'Email address',
        'Registered',
        'Last activity',
        'Quiz attempts',
        'Actions',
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

      await tester.ensureVisible(
        find.byKey(const ValueKey('player-sort-fullName')),
      );
      await tester.tap(find.byKey(const ValueKey('player-sort-fullName')));
      await tester.pumpAndSettle();
      expect(find.text('Page 1 of 2'), findsOneWidget);
      expect(find.text('Amara Santos'), findsOneWidget);

      await tester.ensureVisible(find.byKey(const ValueKey('player-search')));
      await tester.enterText(
        find.byKey(const ValueKey('player-search')),
        'ES-1047',
      );
      final applyFilters = find.text('Filter');
      await tester.ensureVisible(applyFilters);
      await tester.tap(applyFilters);
      await tester.pumpAndSettle();
      expect(find.text('Liam Chen'), findsOneWidget);
      expect(find.text('Lucas Martin'), findsNothing);

      await tester.ensureVisible(find.text('Liam Chen'));
      await tester.tap(find.text('Liam Chen'));
      await tester.pumpAndSettle();
      expect(find.text('Player Profile'), findsOneWidget);
      expect(find.text('liam@example.com'), findsOneWidget);
      for (final tab in [
        'overview',
        'gameplay',
        'learning',
        'rewards',
        'account',
      ]) {
        expect(find.byKey(ValueKey('player-profile-$tab')), findsOneWidget);
      }
      final gameplay = find.byKey(const ValueKey('player-profile-gameplay'));
      await tester.ensureVisible(gameplay);
      await tester.tap(gameplay);
      await tester.pumpAndSettle();
      expect(find.textContaining('Score 1,985'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const ValueKey('player-search')), '');
      await tester.tap(find.byKey(const ValueKey('player-status-filter')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Deactivated').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(applyFilters);
      await tester.tap(applyFilters);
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
      expect(find.text('Enabled'), findsWidgets);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Lucas Martin'), findsNothing);
      expect(find.text('Maya Patel'), findsOneWidget);

      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      expect(find.text('Sort by'), findsOneWidget);
      final mobileView = find.byTooltip('View Maya Patel');
      await tester.ensureVisible(mobileView);
      expect(mobileView.hitTestable(), findsOneWidget);
      await tester.tap(mobileView);
      await tester.pumpAndSettle();
      final selector = find.byKey(const ValueKey('player-profile-gameplay'));
      await tester.ensureVisible(selector);
      await tester.tap(selector);
      await tester.pumpAndSettle();
      expect(find.text('No records in this section.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'player roster online count and filter follow presence refreshes',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      var playerOnline = true;
      final client = MockClient((_) async {
        return http.Response(
          jsonEncode({
            'players': [
              for (final (id, name, online) in [
                ('P-1', 'First Explorer', playerOnline),
                ('P-2', 'Second Explorer', false),
              ])
                {
                  'id': id,
                  'fullName': name,
                  'username': id,
                  'email': '$id@example.test',
                  'status': 'active',
                  'online': online,
                },
            ],
          }),
          200,
        );
      });
      addTearDown(client.close);
      await tester.pumpWidget(
        MaterialApp(
          home: AdminDashboard(
            playersApiUrl: 'https://players.example.test/api/players',
            playersClient: client,
          ),
        ),
      );
      await _openAdminModule(tester, 'players');

      final metric = find
          .ancestor(
            of: find.text('Players online now'),
            matching: find.byType(Column),
          )
          .first;
      Finder onlineCount(String value) =>
          find.descendant(of: metric, matching: find.text(value));
      expect(onlineCount('1'), findsOneWidget);
      expect(find.text('Second Explorer'), findsOneWidget);

      final filter = find.text('Online only');
      await tester.ensureVisible(filter);
      await tester.tap(filter);
      await tester.pumpAndSettle();
      expect(find.text('First Explorer'), findsOneWidget);
      expect(find.text('Second Explorer'), findsNothing);

      playerOnline = false;
      await tester.pump(const Duration(seconds: 20));
      await tester.pumpAndSettle();
      expect(onlineCount('0'), findsOneWidget);
      expect(find.text('First Explorer'), findsNothing);
      expect(find.text('Second Explorer'), findsNothing);

      await tester.ensureVisible(find.text('Clear filters'));
      await tester.tap(find.text('Clear filters'));
      await tester.pumpAndSettle();
      expect(find.text('First Explorer'), findsOneWidget);
      expect(find.text('Second Explorer'), findsOneWidget);
    },
  );

  testWidgets(
    'player roster refresh recovers, filters recent registrations and exports safely',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var reads = 0;
      final client = MockClient((request) async {
        if (++reads == 1) return http.Response('', 503);
        return http.Response(
          jsonEncode({
            'canExport': true,
            'players': [
              {
                'id': 'EX-100',
                'fullName': '=Recent Explorer',
                'username': 'recent',
                'email': 'recent@example.test',
                'status': 'active',
                'emailVerified': true,
                'rank': 'Explorer',
                'xp': 0,
                'online': true,
                'lastActiveAt': '2026-12-03T13:15:00+08:00',
                'registeredAt': DateTime.now().toUtc().toIso8601String(),
              },
              {
                'id': 'EX-200',
                'fullName': 'Older Explorer',
                'username': 'older',
                'email': 'older@example.test',
                'status': 'pending',
                'registeredAt': 'Jan 01, 2020',
              },
            ],
          }),
          200,
        );
      });
      addTearDown(client.close);
      String? exported;
      var rejectCopy = false;
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          if (rejectCopy) throw PlatformException(code: 'clipboard-blocked');
          exported = (call.arguments as Map)['text'] as String;
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: AdminDashboard(
            playersApiUrl: 'https://players.example.test/api/players',
            playersClient: client,
          ),
        ),
      );
      await _openAdminModule(tester, 'players');
      expect(
        find.text('Player records are unavailable. Refresh to try again.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Refresh'));
      await tester.pumpAndSettle();
      expect(reads, 2);
      expect(find.text('Older Explorer'), findsOneWidget);
      await tester.ensureVisible(find.text('Registered in last 30 days'));
      await tester.tap(find.text('Registered in last 30 days'));
      await tester.pumpAndSettle();
      expect(find.text('Older Explorer'), findsNothing);
      final export = find.text('Export');
      await tester.ensureVisible(export);
      await tester.tap(export);
      await tester.pumpAndSettle();
      expect(find.text('Export players'), findsOneWidget);
      expect(find.text('1 matching player'), findsOneWidget);
      expect(exported, isNull);
      expect(find.text('Excel (.xlsx)'), findsOneWidget);
      await tester.tap(find.text('CSV (.csv)'));
      await tester.pumpAndSettle();
      expect(exported, contains("'=Recent Explorer"));
      expect(exported, contains('"Rank","XP","Presence"'));
      expect(exported, contains('"Explorer","0","Online"'));
      expect(exported, contains('2026-12-03T05:15:00.000Z'));
      expect(exported, isNot(contains('recent@example.test')));
      expect(exported, isNot(contains('Quiz Attempts')));
      expect(exported, isNot(contains('Older Explorer')));
      expect(
        find.text('Filtered player CSV copied to clipboard.'),
        findsOneWidget,
      );
      tester
          .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger).first)
          .removeCurrentSnackBar();
      await tester.pumpAndSettle();
      rejectCopy = true;
      await tester.tap(export);
      await tester.pumpAndSettle();
      await tester.tap(find.text('CSV (.csv)'));
      await tester.pumpAndSettle();
      expect(
        find.text('Could not copy Filtered player CSV. Try again.'),
        findsOneWidget,
      );

      rejectCopy = false;
      await _openAdminModule(tester, 'players', section: 'Account Management');
      await tester.ensureVisible(export);
      await tester.tap(export);
      await tester.pumpAndSettle();
      expect(find.text('Export player accounts'), findsOneWidget);
      await tester.tap(find.text('CSV (.csv)'));
      await tester.pumpAndSettle();
      expect(exported, contains('"Email Address","Account Status","Email Verification Status"'));
      expect(exported, contains('"recent@example.test","Enabled","Verified"'));
      expect(exported, isNot(contains('"XP"')));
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
        of: find.text('Export'),
        matching: find.byWidgetPredicate((widget) => widget is OutlinedButton),
      );
      expect(tester.widget<OutlinedButton>(export).onPressed, isNull);

      await tester.ensureVisible(find.text('Test Explorer'));
      await tester.tap(find.text('Test Explorer'));
      await tester.pumpAndSettle();
      final edit = find.byKey(const ValueKey('player-action-editProfile'));
      expect(edit, findsNothing);
      final review = find.byKey(const ValueKey('player-action-reviewSessions'));
      await tester.ensureVisible(review);
      await tester.tap(review);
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

      final mascot = find.byKey(const ValueKey('public-hero-mascot'));
      expect(mascot, findsOneWidget);
      expect(tester.getSize(mascot).width, greaterThan(550));
      final wordmark = find.byKey(const ValueKey('public-hero-wordmark'));
      expect(
        find.descendant(of: wordmark, matching: find.text('ECOSORT')),
        findsOneWidget,
      );
      expect(
        tester.getCenter(mascot).dx,
        greaterThan(tester.getCenter(wordmark).dx),
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('public-hero-stage'))).height,
        closeTo(827, 1),
      );
      expect(find.textContaining('Captain Shelly'), findsNothing);

      // Headline and Intro
      expect(find.text('THE ECO ADVENTURE STARTS HERE'), findsOneWidget);
      expect(find.text('Explore.\nLearn. Protect.'), findsOneWidget);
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

      expect(find.byKey(const ValueKey('header-download-app')), findsNothing);
      expect(find.textContaining('itch.io'), findsNothing);

      // The portrait layout keeps the primary action visible on a phone.
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('hero-download-button')).hitTestable(),
        findsOneWidget,
      );

      final backToTop = find.text('Back to Top');
      await tester.ensureVisible(
        find.byKey(const ValueKey('footer-download-app')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('footer-download-app')).hitTestable(),
        findsOneWidget,
      );
      await tester.ensureVisible(backToTop);
      await tester.pumpAndSettle();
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

    await tester.pumpWidget(const MyApp(autoAnimate: false));
    await tester.pumpAndSettle();

    for (final (label, heading) in [
      ('Learn', 'The 4-Stream Waste Classification Matrix'),
      ('Leaderboard', 'EcoSort Leaderboard'),
      ('Contact', 'Contact EcoSort'),
    ]) {
      await tester.tap(
        find.byKey(ValueKey('public-nav-${label.toLowerCase()}')),
      );
      await tester.pumpAndSettle();
      expect(find.text(heading).hitTestable(), findsOneWidget);
    }

    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('header-download-app')), findsNothing);
    expect(find.byIcon(Icons.menu_rounded), findsOneWidget);
    expect(find.byIcon(Icons.menu), findsNothing);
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

    // Test Download Dialog
    final download = find.byKey(const ValueKey('footer-download-app'));
    await tester.ensureVisible(download);
    await tester.pumpAndSettle();
    await tester.tap(download);
    await tester.pumpAndSettle();
    expect(find.text('Download EcoSort'), findsWidgets);
    expect(find.text('Download Android APK'), findsNothing);
    expect(
      find.text('An official Android release is not available yet.'),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(TextButton, 'Close'));
    await tester.pumpAndSettle();

    // Test Trailer Dialog
    await tester.ensureVisible(find.byKey(const ValueKey('hero-trailer-card')));
    await tester.tap(find.byKey(const ValueKey('hero-trailer-card')));
    await tester.pumpAndSettle();
    expect(find.text('EcoSort Gameplay Preview'), findsOneWidget);
    expect(find.byType(Dialog), findsOneWidget);

    // Switch scenes in trailer
    await tester.tap(find.byKey(const ValueKey('public-preview-maze')));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Guide collected waste through the maze'),
      findsOneWidget,
    );

    // Toggle captions
    await tester.tap(find.byTooltip('Toggle Closed Captions'));
    await tester.pumpAndSettle();

    // Close modal
    await tester.tap(find.byTooltip('Close preview'));
    await tester.pumpAndSettle();
    expect(find.text('EcoSort Gameplay Preview'), findsNothing);
  });

  testWidgets('public showcases use campaign and publication data', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1440, 900);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final guideRequest = Completer<void>();
    final mobileArchive = (await tester.runAsync(
      () async => SupabaseClient(
        'https://example.supabase.co',
        'sb_publishable_test',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient((request) async {
          if (request.url.path == '/rest/v1/rpc/ecosort_rankings') {
            final query = jsonDecode(request.body) as Map<String, dynamic>;
            return http.Response(
              jsonEncode({
                'entries': [
                  if (query['mode_key'] == 'overall')
                    {
                      'rank': 1,
                      'name': 'reef_one',
                      'avatar': 'mika',
                      'score': 12,
                      'accuracy': 90,
                      'games': 5,
                    },
                ],
                'hasMore': false,
                'currentPlayer': null,
              }),
              200,
              headers: {'content-type': 'application/json'},
              request: request,
            );
          }
          expect(request.url.path, '/rest/v1/rpc/ecosort_archive_content');
          if (!guideRequest.isCompleted) guideRequest.complete();
          return http.Response(
            jsonEncode({
              'classifications': {
                'special': {
                  'guidance': 'Check your municipal collection schedule.',
                },
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }),
      ),
    ))!;
    addTearDown(mobileArchive.dispose);
    await tester.pumpWidget(MyApp(autoAnimate: false, supabase: mobileArchive));
    await tester.runAsync(() async {
      await guideRequest.future.timeout(const Duration(seconds: 3));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('hero-explore-games-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsIdentifier('public-game-maze'));
    await tester.pumpAndSettle();
    expect(find.text('20 levels • 4 stages'), findsOneWidget);
    expect(find.textContaining('Guide collected waste'), findsOneWidget);
    final details = find.bySemanticsIdentifier('public-game-details');
    await tester.tap(details);
    await tester.pumpAndSettle();
    expect(find.text('Learning objectives'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('public-nav-learn')));
    await tester.pumpAndSettle();
    final special = find.bySemanticsIdentifier('public-learn-special');
    await tester.ensureVisible(special);
    await tester.tap(special);
    await tester.pumpAndSettle();
    expect(
      find.text('Check your municipal collection schedule.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('public-nav-leaderboard')));
    await tester.pumpAndSettle();
    expect(find.text('reef_one'), findsOneWidget);
    expect(find.textContaining('12 stars'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('public-rank-maze')));
    await tester.pumpAndSettle();
    expect(
      find.text('No eligible scores for this game and period yet.'),
      findsOneWidget,
    );
  });

  testWidgets('hero fallback honors the site and system motion settings', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());
    await tester.pump(const Duration(seconds: 6));

    final mascot = find.byKey(const ValueKey('public-hero-mascot'));
    final originalPosition = tester.getCenter(mascot);
    expect(tester.widget<TurtleExplorerMascot>(mascot).reducedMotion, isTrue);
    final lagoon = find.byKey(const ValueKey('lagoon-background-motion'));
    expect(tester.widget<ScaleTransition>(lagoon).scale.value, greaterThan(1));

    expect(find.text('Motion: On'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('motion-toggle-btn')));
    await tester.pumpAndSettle();
    expect(find.text('Motion: Off'), findsOneWidget);
    expect(tester.widget<ScaleTransition>(lagoon).scale.value, 1);
    expect(tester.getCenter(mascot), originalPosition);
    expect(find.text('ECOSORT'), findsOneWidget);

    // Tap again to restore
    await tester.tap(find.byKey(const ValueKey('motion-toggle-btn')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Motion: On'), findsOneWidget);
    expect(tester.getCenter(mascot), originalPosition);

    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    await tester.pumpAndSettle();
    expect(find.text('Motion: Off'), findsOneWidget);
    expect(tester.widget<ScaleTransition>(lagoon).scale.value, 1);
    expect(tester.getCenter(mascot), originalPosition);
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
        find.textContaining('Sorting at the source keeps food waste'),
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
      expect(find.text('Special Waste'), findsOneWidget);
      expect(find.text('Residual'), findsOneWidget);
      expect(find.textContaining('Captain Shelly'), findsNothing);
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
      await tester.tap(find.byKey(const ValueKey('motion-toggle-btn')));
      await tester.pumpAndSettle();
      await tester.tap(adminLogin);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('login-back-to-website')));
      await tester.pumpAndSettle();
      expect(find.text('Motion: Off'), findsOneWidget);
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
  final (workspace, tab, subsection) = switch ((module, section)) {
    ('games', null) => ('games', 'game-settings-overview', null),
    ('games', 'Waste Catcher') => ('games', 'waste-catcher', null),
    ('games', 'Maze Waste Sorting') => ('games', 'maze-waste-sorting', null),
    ('games', 'Eco Quiz') => ('games', 'eco-quiz', null),
    ('levels', _) => ('games', 'stages-levels', section),
    ('waste', 'Categories') => ('waste', 'categories-materials', null),
    ('archive', _) => ('waste', 'eco-archive', section),
    ('quiz', _) => ('games', 'question-bank', section),
    ('dailyChallenges', _) => ('challenges', 'daily-challenges', section),
    ('configuration', _) => ('settings', 'general', null),
    ('security', _) => ('settings', 'security', null),
    ('players', 'Player Records') => ('players', 'player-records', null),
    ('players', 'Account Management') => (
      'players',
      'account-management',
      null,
    ),
    _ => (module, null, null),
  };
  final sidebar = find.byKey(const ValueKey('admin-sidebar-scroll'));
  if (sidebar.evaluate().isEmpty) {
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
  }
  final destination = find.descendant(
    of: find.byKey(ValueKey('admin-nav-$workspace')),
    matching: find.byWidgetPredicate((widget) => widget is TextButton),
  );
  await tester.ensureVisible(destination);
  await tester.tap(destination);
  await tester.pumpAndSettle();

  if (tab != null) {
    final target = find.byKey(ValueKey('admin-tab-$tab'));
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pumpAndSettle();
  }
  if (subsection != null) {
    final target = find.byKey(ValueKey('admin-section-$module-$subsection'));
    await tester.ensureVisible(target);
    await tester.tap(target);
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

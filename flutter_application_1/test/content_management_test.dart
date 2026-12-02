import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_application_1/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  testWidgets('admin bell opens the inbox and sends a player notification', (
    tester,
  ) async {
    setViewport(tester);
    Map<String, Object?>? sent;
    Map<String, Object?>? read;
    final client = (await tester.runAsync(
      () async => makeClient((request) {
        switch (request.url.path.split('/').last) {
          case 'ecosort_notifications':
            expect(jsonDecode(request.body), {'inbox': 'admin'});
            return [
              {
                'id': 'game:1',
                'title': 'Level cleared',
                'body': 'Sorting Basics',
                'is_read': false,
                'created_at': '2026-12-02T00:00:00Z',
              },
              {
                'id': 'support-reply:1',
                'title': 'Player replied',
                'body': 'Open the report in the Support Center.',
                'is_read': true,
                'created_at': '2026-12-01T23:00:00Z',
              },
            ];
          case 'ecosort_notification_read':
            read = jsonDecode(request.body) as Map<String, Object?>;
            return null;
          case 'ecosort_notify_players':
            sent = jsonDecode(request.body) as Map<String, Object?>;
            return 1;
          default:
            return {};
        }
      }),
    ))!;
    addTearDown(client.dispose);
    await tester.pumpWidget(
      MaterialApp(home: AdminDashboard(supabase: client)),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byTooltip(RegExp(r'^Notifications$|unread notification')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Level cleared'), findsOneWidget);
    expect(find.text('Player replied'), findsOneWidget);
    expect(find.text('Unread'), findsOneWidget);
    expect(find.textContaining('8:00 AM PHT'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.textContaining(' UTC'),
      ),
      findsNothing,
    );
    tester.view.physicalSize = const Size(360, 900);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    tester.view.physicalSize = const Size(1280, 900);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Notify players'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Player account UUID'),
      'a0000000-0000-4000-8000-000000000001',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Title'),
      'Training update',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Message'),
      'The maze practice guide is ready.',
    );
    await tester.tap(find.text('Send notification'));
    await tester.pumpAndSettle();
    expect(
      sent,
      containsPair('target_player', 'a0000000-0000-4000-8000-000000000001'),
    );
    expect(sent, containsPair('title', 'Training update'));
    expect(find.text('Notifications'), findsOneWidget);
    await tester.tap(find.text('Level cleared'));
    await tester.pumpAndSettle();
    expect(read, {'inbox': 'admin', 'notice_id': 'game:1'});
    expect(find.text('Audit Logs'), findsWidgets);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('player signs in and submits a bug from Contact', (tester) async {
    setViewport(tester);
    const playerId = 'a0000000-0000-4000-8000-000000000001';
    const reportId = 'a0000000-0000-4000-8000-000000000002';
    Map<String, Object?>? submitted;
    final client = (await tester.runAsync(
      () async => makeClient((request) {
        if (request.url.path.endsWith('/auth/v1/token')) {
          return {
            'access_token': 'test-player-session',
            'refresh_token': 'test-player-refresh',
            'token_type': 'bearer',
            'expires_in': 3600,
            'user': {
              'id': playerId,
              'aud': 'authenticated',
              'email': 'player@example.test',
              'app_metadata': {},
              'user_metadata': {},
              'created_at': '2026-12-01T00:00:00Z',
            },
          };
        }
        if (request.url.path.endsWith('/ecosort_support_submit')) {
          expect(
            request.headers['authorization'],
            'Bearer test-player-session',
          );
          submitted = jsonDecode(request.body) as Map<String, Object?>;
          return reportId;
        }
        return {};
      }),
    ))!;
    addTearDown(client.dispose);
    await tester.pumpWidget(
      MaterialApp(home: PublicHomePage(supabase: client, autoAnimate: false)),
    );
    await tester.pumpAndSettle();

    final bug = find.text('Report a Bug');
    await tester.ensureVisible(bug);
    await tester.tap(bug);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Player email'),
      'player@example.test',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'test-password',
    );
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send report'));
    await tester.pumpAndSettle();
    expect(submitted, isNull);
    expect(find.text('Enter 5–100 characters.'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Subject'),
      'Maze controls freeze',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'What happened?'),
      'Controls did not respond after pausing the maze.',
    );
    await tester.tap(find.text('Send report'));
    await tester.pumpAndSettle();
    expect(submitted, containsPair('report_kind', 'bug'));
    expect(submitted, containsPair('expected_player', playerId));
    expect(submitted?['request_key'], matches(RegExp(r'^[a-f0-9-]{36}$')));
    expect(submitted, isNot(contains('password')));
    expect(find.text(reportId), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Support keeps separate queues and refreshes review history', (
    tester,
  ) async {
    setViewport(tester);
    const id = 'a0000000-0000-4000-8000-000000000002';
    var status = 'new';
    String? reply;
    Map<String, Object?>? reviewed;
    final client = (await tester.runAsync(
      () async => makeClient((request) {
        final path = request.url.path.split('/').last;
        final report = {
          'id': id,
          'title': 'Maze controls freeze',
          'reporter': 'reef_explorer',
          'game': 'maze',
          'status': status,
          'revision': status == 'new' ? 1 : 2,
          'submitted_at': '2026-12-01T12:00:00Z',
          'details': 'Controls did not respond after pausing the maze.',
        };
        switch (path) {
          case 'ecosort_support_admin_queue':
            final args = jsonDecode(request.body) as Map;
            return {
              'rows': [if (args['queue_kind'] == 'bug') report],
              'hasMore': false,
            };
          case 'ecosort_support_admin_detail':
            return {
              'report': report,
              'history': [
                if (reviewed != null)
                  {
                    'from_status': 'new',
                    'to_status': 'reviewing',
                    'note': reviewed!['review_note'],
                    'recorded_at': '2026-12-01T12:01:00Z',
                    'actor': 'admin',
                  },
              ],
            };
          case 'ecosort_support_admin_review':
            reviewed = jsonDecode(request.body) as Map<String, Object?>;
            status = reviewed!['next_status'] as String;
            return 2;
          case 'ecosort_support_thread':
            return {
              'report': report,
              'messages': [
                {
                  'id': 1,
                  'sender': 'player',
                  'body': 'It happened again.',
                  'created_at': '2026-12-01T12:02:00Z',
                },
                if (reply != null)
                  {
                    'id': 2,
                    'sender': 'support',
                    'body': reply,
                    'created_at': '2026-12-01T12:03:00Z',
                  },
              ],
            };
          case 'ecosort_support_reply':
            final args = jsonDecode(request.body) as Map;
            expect(args['report_id'], id);
            expect(args['request_key'], matches(RegExp(r'^[a-f0-9-]{36}$')));
            reply = args['message'] as String;
            return 2;
          default:
            return {};
        }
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
    await tester.tap(find.text('Support'));
    await tester.pumpAndSettle();
    expect(find.text('No reports match the selected filters.'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey('admin-section-support-Bug Reports')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Maze controls freeze'), findsOneWidget);
    await tester.tap(find.text('Review'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose action'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start Review').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Internal review note'),
      'Reproduced on the test emulator.',
    );
    final save = find.text('Save review');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(reviewed, {
      'report_id': id,
      'expected_revision': 1,
      'next_status': 'reviewing',
      'review_note': 'Reproduced on the test emulator.',
    });
    expect(
      find.textContaining('Reproduced on the test emulator.'),
      findsOneWidget,
    );
    expect(find.text('New → In Review'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Open conversation'));
    await tester.pumpAndSettle();
    expect(find.text('It happened again.'), findsOneWidget);
    expect(
      find.textContaining('Reproduced on the test emulator.'),
      findsNothing,
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Reply visible to the player'),
      'Thanks for the update.',
    );
    await tester.tap(find.text('Send reply'));
    await tester.pumpAndSettle();
    expect(reply, 'Thanks for the update.');
    expect(find.text('Thanks for the update.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'website sections preserve the shared draft and media categories filter assets',
    (tester) async {
      setViewport(tester);
      Map<String, Object?>? saved;
      Map<String, Object?>? categorized;
      final client = (await tester.runAsync(
        () async => makeClient((request) {
          switch (request.url.pathSegments.last) {
            case 'ecosort_content_admin':
              return {
                'websiteSectionsVersion': 1,
                'entries': [
                  {
                    'id': 'website-id',
                    'kind': 'website',
                    'revision': 2,
                    'draft': {
                      'intro': 'Existing homepage',
                      'gamesIntro': 'Existing games',
                    },
                  },
                ],
                'media': [
                  {
                    'path': 'art.webp',
                    'label': 'Reef art',
                    'category': categorized?['media_category'] ?? 'artwork',
                  },
                  {
                    'path': 'icon.webp',
                    'label': 'Reef icon',
                    'category': 'icons',
                  },
                ],
                'activity': [],
              };
            case 'ecosort_content_save':
              saved = jsonDecode(request.body) as Map<String, Object?>;
              return {};
            case 'ecosort_content_media_categorize':
              categorized = jsonDecode(request.body) as Map<String, Object?>;
              return null;
            default:
              return {};
          }
        }),
      ))!;
      addTearDown(client.dispose);
      await tester.pumpWidget(
        MaterialApp(home: AdminDashboard(supabase: client)),
      );
      await tester.pumpAndSettle();
      await tapAdmin(tester, find.text('Content Management'));
      await tapAdmin(
        tester,
        find.byKey(const ValueKey('admin-section-website-About')),
      );
      await tapAdmin(tester, find.widgetWithText(OutlinedButton, 'Edit'));
      await tester.enterText(
        find.widgetWithText(TextField, 'About page headline'),
        'New mission',
      );
      await tapAdmin(tester, find.text('Save Draft'));
      expect(saved?['payload'], {
        'intro': 'Existing homepage',
        'gamesIntro': 'Existing games',
        'aboutTitle': 'New mission',
      });
      expect(saved?['expected_revision'], 2);
      await tapAdmin(
        tester,
        find.byKey(const ValueKey('admin-tab-media-library')),
      );
      await tapAdmin(
        tester,
        find.byKey(const ValueKey('admin-section-media-Artwork')),
      );
      expect(find.text('Reef art'), findsOneWidget);
      expect(find.text('Reef icon'), findsNothing);
      await tapAdmin(tester, find.byTooltip('Change image category'));
      await tapAdmin(
        tester,
        find.widgetWithText(PopupMenuItem<String>, 'Game Assets'),
      );
      expect(categorized?['media_category'], 'game_assets');
      expect(find.text('Reef art'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'progression reads Supabase and rank names and rewards save with revisions',
    (tester) async {
      setViewport(tester);
      Map<String, Object?>? saved;
      Map<String, Object?>? renamed;
      final client = (await tester.runAsync(
        () async => makeClient((request) {
          switch (request.url.pathSegments.last) {
            case 'ecosort_eco_admin_rules':
              return {
                'xpPerLevel': 500,
                'ranks': [
                  {
                    'name': renamed?['rank_name'] ?? 'Eco Rookie',
                    'level': 1,
                    'revision': renamed == null ? 2 : 3,
                  },
                ],
                'rewards':
                    saved?['rules'] ??
                    {
                      'first_clear': 50,
                      'star': 20,
                      'flawless': 30,
                      'stage': 250,
                      'replay': 10,
                      'replays_per_day': 5,
                      'level_up': 100,
                      'revision': 4,
                    },
              };
            case 'ecosort_eco_admin_reward_rules_save':
              saved = jsonDecode(request.body) as Map<String, Object?>;
              return 5;
            case 'ecosort_eco_admin_rank_name_save':
              renamed = jsonDecode(request.body) as Map<String, Object?>;
              return 3;
            case 'ecosort_eco_admin_catalog':
              return [];
            case 'ecosort_eco_admin_monitor':
              return {'wallets': [], 'issued': 0, 'spent': 0};
            default:
              return {};
          }
        }),
      ))!;
      addTearDown(client.dispose);
      await tester.pumpWidget(
        MaterialApp(home: AdminDashboard(supabase: client)),
      );
      await tester.pumpAndSettle();
      await tapAdmin(tester, find.text('Shop & Economy'));
      await tapAdmin(tester, find.byKey(const ValueKey('admin-tab-xp-ranks')));
      expect(find.text('500 XP per player level'), findsOneWidget);
      await tapAdmin(
        tester,
        find.byKey(const ValueKey('admin-section-progression-Ranks')),
      );
      await tapAdmin(tester, find.byTooltip('Rename Eco Rookie'));
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Rank name'),
        'Eco Beginner',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Reason for change'),
        'Match the updated branding',
      );
      await tapAdmin(tester, find.text('Save Rank Name'));
      expect(renamed, {
        'rank_level': 1,
        'expected_revision': 2,
        'rank_name': 'Eco Beginner',
        'change_reason': 'Match the updated branding',
      });
      expect(find.text('Eco Beginner'), findsOneWidget);
      expect(find.text('Level 1'), findsOneWidget);
      await tapAdmin(tester, find.byKey(const ValueKey('admin-tab-ecocoins')));
      await tapAdmin(
        tester,
        find.byKey(const ValueKey('admin-section-economy-Reward Rules')),
      );
      await tapAdmin(tester, find.text('Edit Reward Rules'));
      await tester.enterText(
        find.widgetWithText(TextFormField, 'First clear'),
        '65',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Reason for change'),
        'Campaign balancing',
      );
      await tapAdmin(tester, find.text('Save Reward Rules'));
      expect(saved?['expected_revision'], 4);
      expect(saved?['change_reason'], 'Campaign balancing');
      expect(find.text('65 EcoCoins'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'signed-in Admin updates their own name and confirms password change',
    (tester) async {
      setViewport(tester);
      final user = <String, Object?>{
        'id': 'a0000000-0000-4000-8000-000000000001',
        'aud': 'authenticated',
        'email': 'admin@example.test',
        'app_metadata': {},
        'user_metadata': {'full_name': 'Original Admin'},
        'created_at': '2026-12-01T00:00:00Z',
      };
      final updates = <Map<String, Object?>>[];
      var codeRequested = false;
      final client = (await tester.runAsync(
        () async => makeClient((request) {
          const auth = '/auth/v1';
          switch (request.url.path) {
            case '$auth/token':
              return {
                'access_token': 'test-admin-session',
                'refresh_token': 'test-admin-refresh',
                'token_type': 'bearer',
                'expires_in': 3600,
                'user': user,
              };
            case '$auth/reauthenticate':
              codeRequested = true;
              return {};
            case '$auth/user':
              expect(request.method, 'PUT');
              expect(
                request.headers['authorization'],
                'Bearer test-admin-session',
              );
              final update = jsonDecode(request.body) as Map<String, Object?>;
              updates.add(update);
              if (update['data'] != null) {
                user['user_metadata'] = update['data'];
              }
              return user;
            default:
              return {};
          }
        }),
      ))!;
      addTearDown(client.dispose);
      await tester.runAsync(
        () => client.auth.signInWithPassword(
          email: 'admin@example.test',
          password: 'test-sign-in-password',
        ),
      );
      await tester.pumpWidget(
        MaterialApp(home: AdminDashboard(supabase: client)),
      );
      await tester.pumpAndSettle();
      await tapAdmin(tester, find.byTooltip('Admin account'));
      await tapAdmin(tester, find.text('Profile and password'));
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Display name'),
        'Updated Admin',
      );
      await tapAdmin(tester, find.text('Save Profile'));
      expect(updates.single['data'], {'full_name': 'Updated Admin'});
      await tapAdmin(tester, find.text('Send verification code'));
      expect(codeRequested, isTrue);
      for (final (label, text) in [
        ('Verification code', '123456'),
        ('New password', 'new-fixture-password'),
        ('Confirm new password', 'new-fixture-password'),
      ]) {
        await tester.enterText(find.widgetWithText(TextFormField, label), text);
      }
      await tapAdmin(tester, find.text('Update Password'));
      expect(updates.last['nonce'], '123456');
      expect(updates.last['password'], 'new-fixture-password');
      expect(find.text('Password updated.'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'economy records display readable names, reward types and Manila dates',
    (tester) async {
      setViewport(tester);
      const playerId = 'a0000000-0000-4000-8000-000000000001';
      const unknownPlayerId = 'b0000000-0000-4000-8000-000000000002';
      const entry = {
        'player_id': playerId,
        'kind': 'daily',
        'source': 'sort-30',
        'amount': 90,
        'description': 'Sort 30 items correctly',
        'recorded_at': '2026-12-02T12:07:14Z',
        'claimed_at': '2026-12-02T12:07:14Z',
      };
      final client = (await tester.runAsync(
        () async => makeClient(
          (request) => switch (request.url.pathSegments.last) {
            'ecosort_eco_admin_catalog' => [],
            'ecosort_eco_admin_monitor' => {
              'wallets': [
                {'player_id': playerId, 'name': 'Alex Rivera', 'balance': 90},
              ],
              'transactions': [entry],
              'issued': 90,
              'spent': 0,
            },
            'ecosort_progress_admin' => {
              'today': '2026-12-02',
              'templates': [
                {'id': 'sort-30', 'title': 'Sort 30 items correctly'},
              ],
              'claims': [
                entry,
                {'player_id': unknownPlayerId, 'kind': 'bonus', 'amount': 150},
              ],
            },
            'ecosort_players_admin_roster' => {
              'players': [
                {
                  'id': playerId,
                  'fullName': 'Alex Rivera',
                  'username': 'alex',
                  'email': 'alex@example.test',
                  'status': 'active',
                },
              ],
            },
            _ => {},
          },
        ),
      ))!;
      addTearDown(client.dispose);
      await tester.pumpWidget(
        MaterialApp(home: AdminDashboard(supabase: client)),
      );
      await tester.pumpAndSettle();
      await tapAdmin(tester, find.byKey(const ValueKey('admin-nav-shop')));
      await tapAdmin(
        tester,
        find.byKey(const ValueKey('admin-tab-transactions')),
      );
      expect(find.text('Alex Rivera'), findsOneWidget);
      expect(find.text('Daily challenge'), findsOneWidget);
      expect(find.text('Sort 30 items correctly'), findsOneWidget);
      expect(find.text('90 EcoCoins'), findsOneWidget);
      expect(find.textContaining('8:07 PM PHT'), findsOneWidget);
      expect(find.text(playerId), findsNothing);
      expect(find.byTooltip('Player ID: $playerId'), findsOneWidget);
      expect(find.textContaining('sort-30'), findsNothing);
      tester.view.physicalSize = const Size(360, 900);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      tester.view.physicalSize = const Size(1280, 900);
      await tester.pumpAndSettle();

      await tapAdmin(
        tester,
        find.byKey(const ValueKey('admin-nav-challenges')),
      );
      await tapAdmin(
        tester,
        find.byKey(const ValueKey('admin-tab-reward-claims')),
      );
      expect(find.text('Sort 30 items correctly'), findsOneWidget);
      expect(find.text('Alex Rivera'), findsOneWidget);
      expect(find.text('Daily challenge'), findsOneWidget);
      expect(find.text('Daily completion bonus'), findsOneWidget);
      expect(find.text('Player b0000000'), findsOneWidget);
      expect(find.text('150 EcoCoins'), findsOneWidget);
      expect(find.text(playerId), findsNothing);
      expect(find.textContaining('8:07 PM PHT'), findsOneWidget);
      tester.view.physicalSize = const Size(360, 900);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'audit rows show readable actions, account references and Manila time',
    (tester) async {
      setViewport(tester);
      const actorId = 'a0000000-0000-4000-8000-000000000001';
      final client = (await tester.runAsync(
        () async => makeClient(
          (request) => switch (request.url.pathSegments.last) {
            'ecosort_security_audit' => {
              'events': [
                {
                  'action': 'admin.sign_in',
                  'entity': 'Web Admin',
                  'actor': actorId,
                  'outcome': 'success',
                  'recorded_at': '2026-12-02T14:14:00Z',
                },
              ],
              'hasMore': false,
            },
            _ => {},
          },
        ),
      ))!;
      addTearDown(client.dispose);
      await tester.pumpWidget(
        MaterialApp(home: AdminDashboard(supabase: client)),
      );
      await tester.pumpAndSettle();
      await tapAdmin(tester, find.byKey(const ValueKey('admin-nav-settings')));
      await tapAdmin(
        tester,
        find.byKey(const ValueKey('admin-tab-audit-logs')),
      );
      expect(find.text('Admin signed in'), findsOneWidget);
      expect(find.text('Web Admin'), findsOneWidget);
      expect(find.text('Admin a0000000'), findsOneWidget);
      expect(find.text('Success'), findsOneWidget);
      expect(find.textContaining('10:14 PM PHT'), findsOneWidget);
      expect(find.textContaining(actorId), findsNothing);
      expect(find.byTooltip('Account ID: $actorId'), findsOneWidget);

      tester.view.physicalSize = const Size(360, 900);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tapAdmin(tester, find.text('Admin signed in'));
      expect(find.text('Audit event'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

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
              'website': {
                'intro': 'Learn at the reef station.',
                'aboutTitle': 'Our hosted mission',
                'aboutBody': 'Practice sorting together.',
                'gamesIntro': 'Choose an island activity.',
                'catcherSummary': 'Sort objects on the Catcher board.',
                'faqQuestion1': 'Where do I start?',
                'faqAnswer1': 'Open the Android app.',
              },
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
      expect(find.text('Choose an island activity.'), findsOneWidget);
      expect(find.text('Sort objects on the Catcher board.'), findsOneWidget);
      final question = find.text('Where do I start?');
      await tester.ensureVisible(question);
      await tester.tap(question);
      await tester.pumpAndSettle();
      expect(find.text('Open the Android app.'), findsOneWidget);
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

Future<void> tapAdmin(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void setViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(1280, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

SupabaseClient makeClient(Object? Function(http.Request) respond) =>
    SupabaseClient(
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

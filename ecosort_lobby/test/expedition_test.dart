import 'dart:async';
import 'dart:convert';
import 'dart:ui' show SemanticsAction;

import 'package:ecosort/data/local_sorting_progress.dart';
import 'package:ecosort/data/player_identity_gateway.dart';
import 'package:ecosort/expedition/auth_repository.dart';
import 'package:ecosort/expedition/auth_screen.dart';
import 'package:ecosort/expedition/expedition_app.dart';
import 'package:ecosort/expedition/expedition_ui.dart';
import 'package:ecosort/expedition/identity_setup.dart';
import 'package:ecosort/expedition/local_expedition.dart';
import 'package:ecosort/expedition/onboarding.dart';
import 'package:ecosort/home/lobby_screen.dart';
import 'package:ecosort/settings/data/local_settings_repository.dart';
import 'package:ecosort/settings/models/app_settings.dart';
import 'package:ecosort/settings/models/settings_enums.dart';
import 'package:ecosort/settings/services/settings_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase/supabase.dart';

class _Campaign implements SortingProgressStorage {
  _Campaign(this.fixture, this.id);
  final _Storage fixture;
  final String id;
  @override
  Future<String?> read() async => fixture.campaigns[id];
  @override
  Future<void> write(String value) async => fixture.campaigns[id] = value;
}

class _Storage implements ExpeditionStorage {
  final campaigns = <String, String>{};
  String? metadata;
  int writes = 0;
  bool failRead = false, failWrite = false;
  @override
  Future<String?> read() async {
    if (failRead) throw StateError('Verify recovery');
    return metadata;
  }

  @override
  Future<void> write(String value) async {
    if (failWrite) throw StateError('Verify atomic route');
    metadata = value;
    writes++;
  }

  @override
  Future<List<String>> campaignIds() async => campaigns.keys.toList();

  ExpeditionController controller([SettingsController? settings]) =>
      ExpeditionController(
        storage: this,
        campaignStorage: (id) => _Campaign(this, id),
        legacyId: 'demo-player',
        guestPrefix: 'guest-d-',
        loadSettings: settings?.load ?? () async {},
        flushSettings: settings?.flushPending ?? () async {},
      );
}

class _DeferredAuth extends Fake implements AuthRepository {
  @override
  Set<AuthCapability> get capabilities => {AuthCapability.signIn};

  final pending = Completer<AuthResult<RemoteSession>>();
  int submissions = 0;

  @override
  Future<AuthResult<RemoteSession>> signIn(SignInRequest request) {
    submissions++;
    expect(request.email, 'explorer@example.test');
    expect(request.password, 'fixture password');
    return pending.future;
  }
}

class _RecoveryAuth extends UnavailableAuthRepository {
  int requests = 0;

  @override
  Future<AuthResult<void>> requestPasswordReset(String email) async {
    expect(email, 'explorer@example.test');
    requests++;
    return const AuthSuccess(null);
  }

  @override
  Future<AuthResult<void>> completePasswordReset(
    String email,
    String code,
    String password,
  ) async {
    expect(email, 'explorer@example.test');
    expect(code, '12345678');
    expect(password, 'FixturePassword1!');
    return const AuthSuccess(null);
  }
}

Future<void> _press(WidgetTester tester, String label) async {
  final button = find.byWidgetPredicate(
    (widget) => widget is ExpeditionButton && widget.label == label,
  );
  final target = button.evaluate().isNotEmpty ? button : find.text(label);
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, int field, String value) async {
  final target = find.byType(TextFormField).at(field);
  await tester.ensureVisible(target);
  await tester.enterText(target, value);
  await tester.pumpAndSettle();
}

Widget _auth(
  AuthScreenMode mode, [
  AuthRepository repository = const UnavailableAuthRepository(),
]) => MaterialApp(
  theme: ThemeData.dark(),
  home: ExpeditionAuthScreen(
    mode: mode,
    repository: repository,
    guest: (_) => const Scaffold(body: Text('Guest Expedition')),
  ),
);

Map<String, Object?> _legacy() => {
  'version': 1,
  'sessions': [
    SortingReceipt(
      'fixture-clear',
      'wc-landfill-rescue',
      950,
      2,
      true,
      DateTime.utc(2026),
      123,
    ).toJson(),
  ],
  'playerProfile': {'displayName': 'Lúcia Reyes', 'avatarId': 'lin'},
  'archiveBookmarks': ['office-paper'],
  'archiveRecentViews': ['office-paper'],
  'achievementUnlocks': [
    {'id': 'fixture-achievement'},
  ],
  'rewardClaims': [
    {'id': 'fixture-reward'},
  ],
  'featuredHonorId': 'fixture-achievement',
};

Future<ExpeditionController> _newExplorer(_Storage fixture) async {
  final controller = fixture.controller();
  await controller.bootstrap();
  await controller.startGuest();
  await controller.setupIdentity('Lúcia', 'amara');
  return controller;
}

void main() {
  test(
    'returning player can retry a failed first lookup and skip setup',
    () async {
      final local = _Storage();
      var offline = true;
      final client = SupabaseClient(
        'https://profiles.test',
        'sb_publishable_test',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient((request) async {
          expect(jsonDecode(request.body), {'expected_player': 'returning'});
          return offline
              ? http.Response('{"message":"offline"}', 503, request: request)
              : http.Response(
                  '{"displayName":"Returning Diver","avatarId":"lin",'
                  '"username":"returning","revision":1,"guideFinished":true}',
                  200,
                  request: request,
                  headers: {'content-type': 'application/json'},
                );
        }),
      );
      addTearDown(client.dispose);
      final controller = ExpeditionController(
        storage: local,
        campaignStorage: (id) => _Campaign(local, id),
        accountStorage: (_) => _Storage(),
        identityGateway: PlayerIdentityGateway(client),
        authenticatedAccount: () => 'returning',
        legacyId: 'demo-player',
        guestPrefix: 'guest-d-',
        loadSettings: () async {},
        flushSettings: () async {},
      );
      addTearDown(controller.dispose);
      await controller.bootstrap();
      await expectLater(controller.openAccount('returning'), throwsStateError);
      expect(controller.page, ExpeditionPage.welcome);
      expect(controller.signedIn, false);
      expect(local.campaigns['account-returning'], isNull);

      offline = false;
      await controller.openAccount('returning');
      expect(controller.page, ExpeditionPage.lobby);
      expect(controller.draftIdentity?.displayName, 'Returning Diver');
    },
  );

  test(
    'ending an auth session clears the account and keeps local saves separate',
    () async {
      final local = _Storage()
        ..campaigns['demo-player'] = jsonEncode(_legacy());
      final accounts = <String, _Storage>{};
      final auth = StreamController<String?>();
      String? current;
      final controller = ExpeditionController(
        storage: local,
        campaignStorage: (id) => _Campaign(local, id),
        accountStorage: (id) => accounts.putIfAbsent(id, _Storage.new),
        authenticatedAccount: () => current,
        authChanges: auth.stream,
        legacyId: 'demo-player',
        guestPrefix: 'guest-d-',
        loadSettings: () async {},
        flushSettings: () async {},
      );
      addTearDown(() async {
        controller.dispose();
        await auth.close();
      });
      await controller.bootstrap();
      await controller.signOut();
      current = 'player-a';
      await controller.openAccount(current);
      expect(controller.snapshot!.player.totalXp, 0);
      await controller.setupIdentity('First Diver', 'lin');
      await controller.advanceOnboarding(skip: true);
      final firstSave = local.campaigns['account-player-a'];
      expect(firstSave, isNotNull);

      current = null;
      auth.add(null);
      await pumpEventQueue();
      expect(controller.signedIn, isFalse);
      expect(controller.page, ExpeditionPage.welcome);
      expect(controller.draftIdentity?.displayName, isNot('First Diver'));
      expect(local.campaigns['account-player-a'], firstSave);

      current = 'player-b';
      await controller.openAccount(current);
      expect(controller.draftIdentity, isNull);
      expect(controller.snapshot!.player.totalXp, 0);
      expect(local.campaigns['account-player-b'], isNull);
      current = null;
      auth.add(null);
      await pumpEventQueue();
      current = 'player-a';
      await controller.openAccount(current);
      expect(controller.page, ExpeditionPage.lobby);
      expect(controller.draftIdentity?.displayName, 'First Diver');
      expect(local.campaigns['recovery-account-player-a'], firstSave);
    },
  );

  testWidgets(
    'Battery Saver and reduced motion leave the cinematic scene static',
    (tester) async {
      for (final preference in [
        const AppSettings().applyGraphicsPreset(
          GraphicsQualityPreset.batterySaver,
        ),
        const AppSettings(reducedMotionEnabled: true)
            .applyGraphicsPreset(GraphicsQualityPreset.highQuality),
      ]) {
        final settings = SettingsController(
          LocalSettingsRepository(
            InMemorySettingsStorage(),
            syncLegacyPreferences: false,
          ),
          initialSettings: preference,
        );
        await tester.pumpWidget(
          SettingsScope(
            controller: settings,
            child: MaterialApp(
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(disableAnimations: preference.reducedMotionEnabled),
                child: child!,
              ),
              home: const ExpeditionSplash(loading: SizedBox.shrink()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(ExplorerMascot), findsOneWidget);
        expect(find.byType(EcoLogo), findsOneWidget);
        expect(tester.binding.transientCallbackCount, 0);
        await tester.pumpWidget(const SizedBox.shrink());
        settings.dispose();
      }
    },
  );

  test('Startup publishes truthful monotonic milestones and waits for presentation', () async {
    for (final existing in [false, true]) {
      final fixture = _Storage();
      if (existing) fixture.campaigns['demo-player'] = jsonEncode(_legacy());
      final controller = fixture.controller();
      final target = existing ? ExpeditionPage.lobby : ExpeditionPage.welcome;
      final stages = [controller.stage];
      controller.addListener(() => stages.add(controller.stage));
      final presentation = Completer<void>();
      final reachedDestination = Completer<void>();
      final boot = controller.bootstrap(
        prepareDestination: (destination) {
          expect(destination, target);
          reachedDestination.complete();
          return presentation.future;
        },
      );
      await reachedDestination.future;
      expect(controller.stage.progress, lessThan(1));
      controller.finishStartupPresentation();
      expect(controller.page, ExpeditionPage.splash);
      presentation.complete();
      await boot;
      expect(controller.page, ExpeditionPage.splash);
      expect(stages.first.progress, 0);
      expect(stages.last.progress, 1);
      final progress = stages.map((stage) => stage.progress).toList();
      expect(progress, orderedEquals([...progress]..sort()));
      expect(stages.contains(StartupStage.restoring), existing);
      expect(stages.contains(StartupStage.newAdventure), !existing);
      controller.finishStartupPresentation();
      expect(controller.page, target);
      final epoch = controller.epoch;
      controller.finishStartupPresentation();
      expect(controller.epoch, epoch);
      controller.dispose();
    }
  });

  testWidgets(
    'Cinematic progress paints empty, interpolates, then paints full before navigation',
    (tester) async {
      final settings = SettingsController(
        LocalSettingsRepository(
          InMemorySettingsStorage(),
          syncLegacyPreferences: false,
        ),
      );
      final controller = _Storage().controller(settings);
      double fill() => tester
          .widget<StartupProgressBar>(find.byType(StartupProgressBar))
          .progress;
      await tester.pumpWidget(
        ExpeditionApp(controller: controller, settings: settings),
      );
      expect(fill(), 0);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 125));
      final partial = fill();
      expect(partial, inExclusiveRange(0, 1));
      await tester.pump(const Duration(milliseconds: 125));
      expect(fill(), greaterThan(partial));
      expect(controller.page, ExpeditionPage.splash);
      await tester.pump(const Duration(milliseconds: 250));
      expect(fill(), 1);
      expect(controller.page, ExpeditionPage.splash);
      await tester.pumpAndSettle();
      expect(controller.page, ExpeditionPage.welcome);
      expect(find.byType(StartupProgressBar), findsNothing);
    },
  );

  testWidgets(
    'Saved reduced motion skips progress interpolation and startup fade',
    (tester) async {
      final storage = InMemorySettingsStorage();
      await storage.write(
        jsonEncode(const AppSettings(reducedMotionEnabled: true).toJson()),
      );
      final settings = SettingsController(
        LocalSettingsRepository(storage, syncLegacyPreferences: false),
      );
      final controller = _Storage().controller(settings);
      await tester.pumpWidget(
        ExpeditionApp(controller: controller, settings: settings),
      );
      expect(
        tester
            .widget<StartupProgressBar>(find.byType(StartupProgressBar))
            .progress,
        0,
      );
      await tester.pump();
      expect(
        tester
            .widget<StartupProgressBar>(find.byType(StartupProgressBar))
            .progress,
        1,
      );
      await tester.pump();
      expect(controller.page, ExpeditionPage.welcome);
      expect(find.byType(StartupProgressBar), findsNothing);
    },
  );

  test('Fresh guest has a stable ID, no demo progress, and resumes a partially saved identity', () async {
    final fixture = _Storage();
    final first = fixture.controller();
    await first.bootstrap();
    expect(first.page, ExpeditionPage.welcome);
    await Future.wait([first.startGuest(), first.startGuest()]);
    expect(first.page, ExpeditionPage.identity);
    final id = first.session!.playerId;
    expect(fixture.writes, 1);
    expect(id, matches(r'^guest-d-[a-f0-9]{32}$'));

    final interrupted = fixture.controller();
    await interrupted.bootstrap();
    expect(interrupted.page, ExpeditionPage.identity);
    expect(interrupted.session!.playerId, id);
    fixture.failWrite = true;
    await interrupted.setupIdentity('  Lúcia  ', 'amara');
    expect(interrupted.page, ExpeditionPage.identity);
    expect(interrupted.error, isNotNull);
    fixture.failWrite = false;

    final restored = fixture.controller();
    await restored.bootstrap();
    expect(restored.page, ExpeditionPage.onboarding);
    expect(restored.session!.playerId, id);
    expect(restored.snapshot!.player.displayName, 'Lúcia');
    expect(restored.snapshot!.player.avatarId, 'amara');
    expect(restored.snapshot!.player.totalXp, 0);
    expect(restored.snapshot!.totalStars, 0);
    expect(restored.snapshot!.totalLevels, 60);
    expect(restored.snapshot!.totalPossibleStars, 180);
  });

  test('Legacy migration is idempotent and keeps the entire campaign record in place', () async {
    final fixture = _Storage();
    final saved = jsonEncode(_legacy());
    fixture.campaigns['demo-player'] = saved;
    fixture.campaigns['new-player'] = '{"version":1,"sessions":[]}';
    final first = fixture.controller();
    await first.bootstrap();
    expect(first.page, ExpeditionPage.lobby);
    expect(first.session!.completed, isTrue);
    expect(first.session!.playerId, 'demo-player');
    expect(first.snapshot!.player.displayName, 'Lúcia Reyes');
    expect(first.snapshot!.player.avatarId, 'lin');
    expect(first.snapshot!.player.totalXp, 1383);
    expect(first.snapshot!.totalStars, greaterThanOrEqualTo(14));
    expect(fixture.campaigns['demo-player'], saved);
    expect(fixture.writes, 1);
    final repeated = fixture.controller();
    await repeated.bootstrap();
    expect(repeated.page, ExpeditionPage.lobby);
    expect(fixture.writes, 1);
    await repeated.signOut();
    final signedOut = fixture.controller();
    await signedOut.bootstrap();
    expect(signedOut.page, ExpeditionPage.welcome);
    await signedOut.resume();
    expect(signedOut.page, ExpeditionPage.lobby);
    expect(signedOut.session!.playerId, 'demo-player');
    expect(fixture.campaigns['demo-player'], saved);
  });

  test('Corruption recovers one valid profile signed out and preserves unknown data', () async {
    final fixture = _Storage()..metadata = 'invalid JSON';
    final controller = fixture.controller();
    await controller.bootstrap();
    expect(controller.page, ExpeditionPage.recovery);
    expect(fixture.metadata, 'invalid JSON');
    fixture.campaigns['demo-player'] = jsonEncode(_legacy());
    await controller.bootstrap();
    expect(controller.page, ExpeditionPage.welcome);
    expect(controller.session!.active, isFalse);
    final future = (jsonDecode(fixture.metadata!) as Map)..['version'] = 2;
    fixture.metadata = jsonEncode(future);
    final unsupported = fixture.controller();
    await unsupported.bootstrap();
    expect(unsupported.page, ExpeditionPage.recovery);
    expect(jsonDecode(fixture.metadata!)['version'], 2);
  });

  test('Startup storage failures are retryable and identity back keeps the same draft', () async {
    final fixture = _Storage()..failRead = true;
    final controller = fixture.controller();
    await controller.bootstrap();
    expect(controller.page, ExpeditionPage.recovery);
    fixture.failRead = false;
    await controller.bootstrap();
    expect(controller.page, ExpeditionPage.welcome);
    await controller.startGuest();
    final id = controller.session!.playerId;
    await controller.leaveIdentitySetup();
    expect(controller.page, ExpeditionPage.welcome);
    await controller.resume();
    expect(controller.page, ExpeditionPage.identity);
    expect(controller.session!.playerId, id);
  });

  test(
    'Tour saves chapter, back, skip and completion without campaign writes',
    () async {
      final fixture = _Storage();
      final first = await _newExplorer(fixture);
      final original = Map.of(fixture.campaigns);
      await first.advanceOnboarding();
      await first.advanceOnboarding();
      await first.advanceOnboarding(back: true);
      final restored = fixture.controller();
      await restored.bootstrap();
      expect(restored.page, ExpeditionPage.onboarding);
      expect(restored.session!.chapter, 1);
      fixture.failWrite = true;
      await restored.advanceOnboarding(skip: true);
      expect(restored.page, ExpeditionPage.onboarding);
      expect(restored.session!.skipped, isFalse);
      fixture.failWrite = false;
      await restored.advanceOnboarding(skip: true);
      expect(restored.page, ExpeditionPage.lobby);
      expect(restored.session!.skipped, isTrue);
      expect(fixture.campaigns, original);

      final otherFixture = _Storage();
      final other = await _newExplorer(otherFixture);
      expect(other.session!.chapter, 0);
      final otherOriginal = Map.of(otherFixture.campaigns);
      for (int chapter = 0; chapter < onboardingChapters; chapter++) {
        await other.advanceOnboarding();
      }
      expect(other.page, ExpeditionPage.lobby);
      expect(other.session!.completed, isTrue);
      expect(otherFixture.campaigns, otherOriginal);
    },
  );

  test('Settings commit failure leaves the active expedition and old preferences available', () async {
    final fixture = _Storage()
      ..campaigns['demo-player'] = jsonEncode(_legacy());
    var failFlush = true;
    final controller = ExpeditionController(
      storage: fixture,
      campaignStorage: (id) => _Campaign(fixture, id),
      legacyId: 'demo-player',
      guestPrefix: 'guest-d-',
      loadSettings: () async {},
      flushSettings: () async {
        if (failFlush) throw StateError('write failed');
      },
    );
    await controller.bootstrap();
    await controller.signOut();
    expect(controller.page, ExpeditionPage.lobby);
    expect(controller.session!.active, isTrue);
    failFlush = false;
    await controller.signOut();
    expect(controller.page, ExpeditionPage.welcome);
    expect(controller.session!.active, isFalse);
  });

  test(
    'Production authentication keeps all remote operations unavailable',
    () async {
      const repo = UnavailableAuthRepository();
      expect(repo.capabilities, isEmpty);
      final outcomes = [
        await repo.signIn((
          email: 'e@x.test',
          password: 'fixture only',
          rememberMe: true,
        )),
        await repo.register((
          fullName: 'Lúcia',
          username: 'field_test',
          email: 'e@x.test',
          password: 'fixture only',
          termsAccepted: true,
        )),
        await repo.requestPasswordReset('e@x.test'),
        await repo.restore(),
        await repo.refresh(),
        await repo.signOut(),
        await repo.requestEmailVerification(),
        await repo.linkGuest('guest-local'),
      ];
      for (final outcome in outcomes) {
        expect(
          outcome,
          isA<AuthRejected<void>>().having(
            (value) => value.failure,
            'failure',
            AuthFailure.serviceUnavailable,
          ),
        );
      }
      expect(AuthValidation.username('ab-c'), isNotNull);
      expect(AuthValidation.username('Field_17'), isNull);
      expect(AuthValidation.fullName('  Lúcia  '), isNull);
      expect(
        AuthValidation.registrationPassword('correct horse battery staple'),
        isNull,
      );
      expect(AuthValidation.registrationPassword('short'), isNotNull);
    },
  );

  testWidgets(
    'Login validates required fields, rejects malformed email, and submits once',
    (tester) async {
      final repo = _DeferredAuth();
      await tester.pumpWidget(_auth(AuthScreenMode.login, repo));
      await tester.pumpAndSettle();
      await _press(tester, 'Log In');
      expect(find.text('Enter your email address.'), findsOneWidget);
      expect(find.text('Enter your password.'), findsOneWidget);
      await _type(tester, 0, 'invalid');
      expect(find.text('Enter a valid email address.'), findsOneWidget);
      await _type(tester, 0, 'explorer@example.test');
      await _type(tester, 1, 'fixture password');
      final button = find.text('Log In');
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.tap(button);
      await tester.pump();
      expect(repo.submissions, 1);
      expect(find.text('Please wait…'), findsOneWidget);
      repo.pending.complete(const AuthRejected(AuthFailure.serviceUnavailable));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Online accounts are unavailable'),
        findsOneWidget,
      );
      await _press(tester, 'Continue as Guest');
      expect(find.text('Guest Expedition'), findsOneWidget);
    },
  );

  testWidgets(
    'Registration updates strength and requires matching fields and acknowledgement',
    (tester) async {
      await tester.pumpWidget(_auth(AuthScreenMode.registration));
      await tester.pumpAndSettle();
      expect(find.text('Strong'), findsNothing);
      await _press(tester, 'Create Account');
      expect(find.textContaining('Accept the terms'), findsOneWidget);
      await _type(tester, 0, 'Lúcia');
      await _type(tester, 1, 'Field_17');
      await _type(tester, 2, 'explorer@example.test');
      await _type(tester, 3, 'BlueReef!26');
      expect(find.text('Strong'), findsOneWidget);
      await _type(tester, 4, 'mismatch');
      expect(find.text('Passwords must match.'), findsOneWidget);
      await _type(tester, 4, 'BlueReef!26');
      final checkbox = find.byType(Checkbox);
      await tester.ensureVisible(checkbox);
      await tester.tap(checkbox);
      await tester.pumpAndSettle();
      expect(find.textContaining('Accept the terms'), findsNothing);
      await _press(tester, 'Create Account');
      expect(
        find.textContaining('Online accounts are unavailable'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Login omits social controls and recovery reports that no email was sent',
    (tester) async {
      await tester.pumpWidget(_auth(AuthScreenMode.login));
      await tester.pumpAndSettle();
      for (final label in ['Google', 'Facebook', 'Apple', 'or']) {
        expect(find.text(label), findsNothing);
      }
      expect(find.text('Create Account'), findsOneWidget);
      expect(find.text('Continue as Guest'), findsOneWidget);
      final semantics = tester.ensureSemantics();
      try {
        await tester.pump();
        expect(
          tester
              .getSemantics(find.bySemanticsLabel('Forgot Password?'))
              .getSemanticsData()
              .hasAction(SemanticsAction.tap),
          isTrue,
        );
      } finally {
        semantics.dispose();
      }
      await _press(tester, 'Forgot Password?');
      await _type(tester, 0, 'e@x.test');
      await _press(tester, 'Send Recovery Code');
      expect(find.textContaining('No reset email was sent'), findsOneWidget);
      await _press(tester, 'Return to Log In');
      expect(find.text('Log In'), findsOneWidget);
    },
  );

  testWidgets('Recovery code can be resent and reset returns to login', (
    tester,
  ) async {
    final repo = _RecoveryAuth();
    await tester.pumpWidget(_auth(AuthScreenMode.login, repo));
    await tester.pumpAndSettle();
    await _press(tester, 'Forgot Password?');
    await _type(tester, 0, 'explorer@example.test');
    await _press(tester, 'Send Recovery Code');
    await _press(tester, 'Resend recovery code');
    expect(repo.requests, 2);
    await _type(tester, 1, '12345678');
    await _type(tester, 2, 'FixturePassword1!');
    await _type(tester, 3, 'FixturePassword1!');
    await _press(tester, 'Update Password');
    expect(find.textContaining('Password updated.'), findsOneWidget);
    expect(find.byType(TextFormField), findsNothing);
    await _press(tester, 'Return to Log In');
    expect(find.text('Log In'), findsOneWidget);
  });

  testWidgets(
    'Root session gate removes covered routes on sign-out and keeps five lobby tabs',
    (tester) async {
      final fixture = _Storage();
      final settings = SettingsController(
        LocalSettingsRepository(
          InMemorySettingsStorage(),
          syncLegacyPreferences: false,
        ),
      );
      final controller = fixture.controller(settings);
      await tester.pumpWidget(
        ExpeditionApp(controller: controller, settings: settings),
      );
      await tester.pumpAndSettle();
      expect(find.text('Continue as Guest'), findsOneWidget);
      await _press(tester, 'Continue as Guest');
      await _press(tester, 'Continue as Guest');
      expect(find.byType(ExpeditionIdentitySetup), findsOneWidget);
      await _press(tester, 'Choose Avatar');
      expect(find.byType(ExpeditionAvatarSelection), findsOneWidget);
      await _press(tester, 'Use This Avatar');
      await _type(tester, 0, 'Lúcia');
      await _press(tester, 'Continue');
      expect(find.byType(ExpeditionOnboarding), findsOneWidget);
      await _press(tester, 'Skip Tour');
      await _press(tester, 'Skip Onboarding');
      expect(find.byType(LobbyScreen), findsOneWidget);
      final navigator = tester.state<NavigatorState>(
        find.byType(Navigator).first,
      );
      unawaited(
        navigator.push<void>(
          MaterialPageRoute(builder: (_) => const Text('Protected route')),
        ),
      );
      await tester.pumpAndSettle();
      await controller.signOut();
      await tester.pumpAndSettle();
      expect(find.text('Protected route', skipOffstage: false), findsNothing);
      expect(find.byType(LobbyScreen, skipOffstage: false), findsNothing);
      expect(find.text('Resume Expedition'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Resume Expedition'), findsOneWidget);
      await _press(tester, 'Resume Expedition');
      await _press(tester, 'Continue Expedition');
      expect(find.byType(LobbyScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Onboarding replay lets players explore all six chapters without persistence',
    (tester) async {
      final fixture = _Storage();
      final original = await _newExplorer(fixture);
      final campaign = Map.of(fixture.campaigns);
      final metadata = fixture.metadata;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.push<void>(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        ExpeditionOnboarding(player: original.snapshot!),
                  ),
                ),
                child: const Text('Replay'),
              ),
            ),
          ),
        ),
      );
      await _press(tester, 'Replay');
      await _press(tester, 'Meet Your Field Guide');
      expect(find.textContaining('Sorting Depot'), findsOneWidget);
      await _press(tester, 'Next Chapter');
      await _press(tester, 'Biodegradable');
      expect(find.textContaining('Correct. Banana peels'), findsOneWidget);
      await _press(tester, 'Next Chapter');
      expect(find.text('Paper'), findsOneWidget);
      final mazeSemantics = tester.ensureSemantics();
      try {
        await tester.pump();
        final start = find.bySemanticsLabel('Start, newspaper');
        expect(
          tester
              .getSemantics(start)
              .getSemanticsData()
              .hasAction(SemanticsAction.tap),
          isTrue,
        );
        await tester.tap(start);
        await tester.pump();
        for (var tile = 0; tile < 4; tile++) {
          await tester.tap(find.bySemanticsLabel('Next path tile'));
          await tester.pump();
        }
        await _press(tester, 'Paper');
        expect(find.textContaining('Correct. Clean newspaper'), findsOneWidget);
      } finally {
        mazeSemantics.dispose();
      }
      await _press(tester, 'Next Chapter');
      await _press(tester, 'False');
      expect(find.textContaining('Correct. Clean paper'), findsOneWidget);
      await _press(tester, 'Next Chapter');
      await _press(tester, 'Eco Archive');
      expect(find.textContaining('Discover waste specimens'), findsOneWidget);
      await _press(tester, 'Next Chapter');
      await _press(tester, 'Finish Replay');
      expect(find.text('Replay'), findsOneWidget);
      expect(fixture.metadata, metadata);
      expect(fixture.campaigns, campaign);
    },
  );

  testWidgets(
    'Registration fits increased text with high contrast, reduced motion, and keyboard insets',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(1.7),
              highContrast: true,
              disableAnimations: true,
              viewInsets: const EdgeInsets.only(bottom: 228),
            ),
            child: child!,
          ),
          home: ExpeditionAuthScreen(
            mode: AuthScreenMode.registration,
            repository: const UnavailableAuthRepository(),
            guest: (_) => const SizedBox.shrink(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _type(tester, 3, 'Adventurer#24');
      expect(find.byTooltip('Show password'), findsOneWidget);
      expect(find.byTooltip('Show confirm password'), findsOneWidget);
      await _press(tester, 'Create Account');
      expect(tester.takeException(), isNull);
    },
  );
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_application_1/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'admin banners use bundled scenery and feature-specific Shelly artwork',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1800, 1050);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        const MyApp(startAtAdmin: true, autoAnimate: false),
      );
      await signIntoPreview(tester);

      Finder artwork(String asset) => find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'assets/expedition/$asset',
      );
      await sendBrowserLocation(tester, '/admin/game-management/question-bank');
      expect(artwork('games/quiz-lab.jpg'), findsNWidgets(2));
      expect(artwork('games/mascot-scientist.png'), findsWidgets);
      for (final (route, asset) in [
        ('/admin/shop-economy/ecocoins', 'shop/mascot-golden-protector.png'),
        ('/admin/shop-economy/collections', 'shop/mascot-ocean.png'),
        ('/admin/system-settings/security', 'players/accounts.webp'),
        ('/admin/system-settings/audit-logs', 'players/records.webp'),
        ('/admin/waste-library/eco-archive', 'players/records.webp'),
      ]) {
        await sendBrowserLocation(tester, route);
        expect(artwork(asset), findsWidgets, reason: route);
        expect(tester.takeException(), isNull, reason: route);
      }
      await sendBrowserLocation(
        tester,
        '/admin/content-management/media-library',
      );
      expect(
        find.text(
          'Preview the public website and browse mobile content, announcements, and assets.',
        ),
        findsNothing,
      );
      expect(find.text('Media Library'), findsWidgets);
    },
  );

  testWidgets('admin workspaces fill the rail-to-edge desktop width', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(2400, 1000);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const MyApp(startAtAdmin: true, autoAnimate: false),
    );
    await signIntoPreview(tester);

    final content = find.byKey(const ValueKey('admin-workspace-content'));
    for (final route in [
      '/admin/dashboard',
      '/admin/players/all-players',
      '/admin/game-management/game-settings-overview',
      '/admin/waste-library/categories-materials',
      '/admin/waste-library/eco-archive',
      '/admin/shop-economy/cosmetic-catalog',
      '/admin/challenges-achievements/daily-challenges',
      '/admin/leaderboards/overall',
      '/admin/reports-analytics/game-sessions',
      '/admin/content-management/media-library',
      '/admin/system-settings/security',
    ]) {
      await sendBrowserLocation(tester, route);
      expect(tester.getRect(content).left, 248 + 22, reason: route);
      expect(tester.getRect(content).right, 2400 - 22, reason: route);
      expect(tester.takeException(), isNull, reason: route);
    }
    await tester.tap(find.byTooltip('Collapse sidebar'));
    await tester.pumpAndSettle();
    expect(tester.getRect(content).left, 72 + 22);
    expect(tester.getRect(content).right, 2400 - 22);
  });

  setUpAll(() async {
    final font = FontLoader('Outfit')
      ..addFont(rootBundle.load('assets/fonts/Outfit.ttf'));
    await font.load();
  });

  testWidgets('Players workspaces and profile adapt across viewport widths', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1920, 900);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const MyApp(startAtAdmin: true, autoAnimate: false),
    );
    await signIntoPreview(tester);

    for (final width in [
      1920.0,
      1440.0,
      1366.0,
      1280.0,
      1024.0,
      768.0,
      390.0,
    ]) {
      tester.view.physicalSize = Size(width, 900);
      await tester.pumpAndSettle();
      await sendBrowserLocation(tester, '/admin/players/player-records');
      expect(
        find.byKey(const ValueKey('player-record-search')),
        findsOneWidget,
      );
      await sendBrowserLocation(tester, '/admin/players/account-management');
      expect(find.text('Enabled accounts'), findsOneWidget);
      await sendBrowserLocation(tester, '/admin/players/all-players');
      expect(find.text('Player directory'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'Viewport width $width');
    }

    final view = find.byTooltip('View Lucas Martin');
    await tester.ensureVisible(view);
    await tester.tap(view);
    await tester.pumpAndSettle();
    for (final group in ['gameplay', 'learning', 'rewards', 'account']) {
      final target = find.byKey(ValueKey('player-profile-$group'));
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('desktop dashboard frames align and the sidebar art adapts', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1920, 1080);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const MyApp(startAtAdmin: true, autoAnimate: false),
    );
    await signIntoPreview(tester);

    for (final label in [
      'Overview',
      'Game & learning',
      'Rewards & engagement',
      'Insights & administration',
    ]) {
      expect(find.text(label), findsOneWidget);
    }

    final analytics = find.byKey(const ValueKey('dashboard-analytics-frame'));
    final actions = find.byKey(const ValueKey('dashboard-actions-frame'));
    expect(tester.getRect(analytics).top, tester.getRect(actions).top);
    expect(tester.getRect(analytics).bottom, tester.getRect(actions).bottom);

    final scene = find.byKey(const ValueKey('admin-sidebar-mascot'));
    final account = find.byKey(const ValueKey('admin-account-area'));
    expect(tester.getRect(account).top, lessThan(tester.getRect(scene).top));
    await tester.tap(find.byTooltip('Collapse sidebar'));
    await tester.pumpAndSettle();
    expect(scene, findsNothing);
    await tester.tap(find.byTooltip('Expand sidebar'));
    await tester.pumpAndSettle();

    tester.view.physicalSize = const Size(1366, 768);
    await tester.pumpAndSettle();
    expect(scene, findsNothing);
    expect(account.hitTestable(), findsOneWidget);

    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Analytics')).dy,
      lessThan(tester.getTopLeft(find.text('Quick actions')).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'dashboard presents campaign art, laptop KPIs, and working station links',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1366, 768);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        const MyApp(startAtAdmin: true, autoAnimate: false),
      );
      await signIntoPreview(tester);
      expect(find.byKey(const ValueKey('admin-workspace-tabs')), findsNothing);
      for (final route in [
        'system-overview',
        'recent-activities',
        'game-overview',
        'quick-actions',
      ]) {
        await sendBrowserLocation(tester, '/admin/dashboard/$route');
        expect(
          find.byKey(const ValueKey('admin-workspace-tabs')),
          findsNothing,
        );
        expect(find.text('Dashboard summary'), findsOneWidget);
        expect(find.text('Game stations'), findsOneWidget);
        expect(find.text('Analytics'), findsOneWidget);
        expect(find.text('Quick actions'), findsOneWidget);
        expect(find.text('Recent activity'), findsOneWidget);
      }

      final registrations = find.byKey(
        const ValueKey('dashboard-summary-totalRegisteredPlayers'),
      );
      expect(tester.getBottomLeft(registrations).dy, lessThan(768));
      for (final (metric, label, icon) in [
        (
          'totalRegisteredPlayers',
          'Total Registered Players',
          Icons.groups_2_outlined,
        ),
        ('completedGames', 'Completed Games', Icons.task_alt_outlined),
      ]) {
        final card = find.byKey(ValueKey('dashboard-summary-$metric'));
        final icons = find.descendant(of: card, matching: find.byIcon(icon));
        expect(icons, findsNWidgets(2));
        expect(
          tester.getCenter(icons.last).dx,
          lessThan(
            tester
                .getTopLeft(
                  find.descendant(of: card, matching: find.text(label)),
                )
                .dx,
          ),
        );
      }
      expect(find.text('4 stages · 20 levels'), findsNWidgets(3));
      expect(
        find.descendant(of: registrations, matching: find.text('Unavailable')),
        findsOneWidget,
      );
      final station = find.byTooltip('Manage Eco Quiz');
      await tester.ensureVisible(station);
      await tester.tap(station);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Semantics>(
              find
                  .descendant(
                    of: find.byKey(const ValueKey('admin-tab-eco-quiz')),
                    matching: find.byType(Semantics),
                  )
                  .first,
            )
            .properties
            .selected,
        isTrue,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'protected deep links and legacy aliases preserve the requested section',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      tester.binding.platformDispatcher.defaultRouteNameTestValue =
          '/admin/level-management/unlock-requirements';
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(
        tester.binding.platformDispatcher.clearDefaultRouteNameTestValue,
      );
      await tester.pumpWidget(const MyApp(autoAnimate: false));
      expect(find.byKey(const ValueKey('login-email')), findsOneWidget);
      expect(find.byType(AdminDashboard), findsNothing);

      await signIntoPreview(tester);
      expect(find.byType(AdminDashboard), findsOneWidget);
      expect(
        find.text('Stages & Levels / Unlock Requirements'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<ChoiceChip>(
              find.byKey(
                const ValueKey('admin-section-levels-Unlock Requirements'),
              ),
            )
            .selected,
        isTrue,
      );

      await sendBrowserLocation(
        tester,
        '/admin/waste-library/eco-archive/quick-reference',
      );
      expect(find.text('Eco Archive / Quick Reference'), findsOneWidget);
      await sendBrowserLocation(
        tester,
        '/admin/game-management/stages-levels/unlock-requirements',
      );
      expect(
        find.text('Stages & Levels / Unlock Requirements'),
        findsOneWidget,
      );

      await tester.tap(find.byTooltip('Admin account'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Logout'));
      await tester.pumpAndSettle();
      await sendBrowserLocation(
        tester,
        '/admin/waste-library/eco-archive/quick-reference',
      );
      expect(find.byType(AdminDashboard), findsNothing);
      expect(find.byKey(const ValueKey('login-email')), findsOneWidget);
      await signIntoPreview(tester);
      expect(find.text('Eco Archive / Quick Reference'), findsOneWidget);
    },
  );

  testWidgets(
    'the header and mobile drawer keep account and navigation controls reachable',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1920, 900);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        const MyApp(startAtAdmin: true, autoAnimate: false),
      );
      await signIntoPreview(tester);

      final scroll = find.byKey(const ValueKey('admin-sidebar-scroll'));
      final account = find.byKey(const ValueKey('admin-account-area'));
      final entries = find.descendant(
        of: scroll,
        matching: find.byType(TextButton),
      );

      for (final width in [
        1920.0,
        1440.0,
        1280.0,
        1024.0,
        768.0,
        390.0,
        320.0,
      ]) {
        tester.view.physicalSize = Size(width, 640);
        await tester.pumpAndSettle();
        expect(account.hitTestable(), findsOneWidget);
        expect(tester.getRect(account).bottom, lessThan(80));
        expect(
          tester.getRect(account).left,
          greaterThanOrEqualTo(
            tester.getRect(find.byTooltip('Notifications')).right,
          ),
        );
        if (width < 920) {
          await tester.tap(find.byTooltip('Open navigation menu'));
          await tester.pumpAndSettle();
        }

        expect(entries, findsNWidgets(10));
        expect(find.descendant(of: scroll, matching: account), findsNothing);
        expect(tester.takeException(), isNull);

        if (width < 920) {
          final item = find.descendant(
            of: find.byKey(const ValueKey('admin-nav-dashboard')),
            matching: find.byType(TextButton),
          );
          await tester.tap(item);
          await tester.pumpAndSettle();
          expect(scroll.hitTestable(), findsNothing);
        }
      }

      tester.view.physicalSize = const Size(1024, 640);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Collapse sidebar'));
      await tester.pumpAndSettle();
      expect(entries, findsNWidgets(10));
      expect(find.byTooltip('Expand sidebar'), findsOneWidget);
      expect(find.byTooltip('Admin account').hitTestable(), findsOneWidget);
      await tester.tap(find.byTooltip('Admin account'));
      await tester.pumpAndSettle();
      expect(find.text('Profile and password'), findsOneWidget);
      expect(find.text('Logout'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'game management workspaces render showcases, previews, and responsive layouts',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1440, 900);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        const MyApp(startAtAdmin: true, autoAnimate: false),
      );
      await signIntoPreview(tester);

      // Waste Catcher: classification showcase + isolated preview
      await sendBrowserLocation(tester, '/admin/game-management/waste-catcher');
      expect(find.text('Waste classification showcase'), findsOneWidget);
      expect(find.text('Interactive gameplay preview'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Maze Waste Sorting: material showcase + deterministic maze preview
      await sendBrowserLocation(
        tester,
        '/admin/game-management/maze-waste-sorting',
      );
      expect(find.text('Material destination showcase'), findsOneWidget);
      expect(find.text('Maze layout preview'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Eco Quiz: 6 format cards + level question pool
      await sendBrowserLocation(tester, '/admin/game-management/eco-quiz');
      expect(find.text('Educational question formats'), findsOneWidget);
      expect(
        find.text('Eligible question pool for selected level'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      // Stages & Levels: grid view switch
      await sendBrowserLocation(tester, '/admin/game-management/stages-levels');
      expect(find.text('Grid'), findsOneWidget);
      await tester.ensureVisible(find.text('Grid'));
      await tester.tap(find.text('Grid'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Question Bank: Topics & Level Assignments
      await sendBrowserLocation(
        tester,
        '/admin/game-management/question-bank/topics',
      );
      expect(find.text('Question distribution by topic'), findsOneWidget);
      await sendBrowserLocation(
        tester,
        '/admin/game-management/question-bank/level-assignments',
      );
      expect(find.text('Quiz level assignments'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Game Settings Overview: comparison + quick actions on desktop & mobile
      await sendBrowserLocation(
        tester,
        '/admin/game-management/game-settings-overview',
      );
      expect(find.text('Configuration comparison'), findsOneWidget);
      expect(find.text('Quick management actions'), findsOneWidget);
      expect(tester.takeException(), isNull);

      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('report routes use the available width without a tab strip', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1920, 1080);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MyApp(startAtAdmin: true));
    await signIntoPreview(tester);

    const base = '/admin/reports-analytics';
    for (final width in [1920.0, 1440.0, 1280.0, 1024.0, 768.0, 390.0]) {
      tester.view.physicalSize = Size(width, 950);
      await sendBrowserLocation(tester, '$base/game-sessions');
      expect(find.byKey(const ValueKey('admin-workspace-tabs')), findsNothing);
      expect(find.text('Game Mode Performance'), findsOneWidget);
      final scorePanel = find.byKey(const ValueKey('game-coverage-0'));
      if (scorePanel.evaluate().isNotEmpty) {
        final coverage = find.byKey(const ValueKey('game-coverage-1'));
        expect(tester.getRect(scorePanel).top, tester.getRect(coverage).top);
        expect(
          tester.getSize(scorePanel).height,
          tester.getSize(coverage).height,
        );
      }
      expect(tester.takeException(), isNull, reason: 'Game reports at $width');

      final economy = find.byKey(
        const ValueKey('report-section-Economy Reports'),
      );
      await tester.ensureVisible(economy);
      await tester.tap(economy);
      await tester.pumpAndSettle();
      expect(find.text('EcoCoins Activity Trend'), findsOneWidget);
      expect(find.text('Unavailable'), findsNWidgets(4));
      final apply = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Apply Date Range'),
      );
      expect(apply.onPressed, isNull);
      final trend = find.byKey(const ValueKey('economy-distribution-0'));
      if (trend.evaluate().isNotEmpty) {
        final distribution = find.byKey(
          const ValueKey('economy-distribution-1'),
        );
        expect(
          tester.getRect(trend).bottom,
          tester.getRect(distribution).bottom,
        );
      }
      expect(tester.takeException(), isNull, reason: 'Economy at $width');
    }

    await sendBrowserLocation(tester, '$base/player-analytics');
    expect(find.text('Player Analytics'), findsWidgets);
    await sendBrowserLocation(tester, '$base/learning-analytics');
    expect(find.text('View Eco Archive analytics'), findsOneWidget);
  });
}

Future<void> signIntoPreview(WidgetTester tester) async {
  await tester.enterText(find.byKey(const ValueKey('login-email')), 'admin');
  await tester.enterText(
    find.byKey(const ValueKey('login-password')),
    'Admin@123',
  );
  await tester.tap(find.byKey(const ValueKey('continue-to-dashboard')));
  await tester.pumpAndSettle();
}

Future<void> sendBrowserLocation(WidgetTester tester, String path) async {
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    SystemChannels.navigation.name,
    const JSONMethodCodec().encodeMethodCall(
      MethodCall('pushRouteInformation', {'location': path}),
    ),
    (_) {},
  );
  await tester.pumpAndSettle();
}

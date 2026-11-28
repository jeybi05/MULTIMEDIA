import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/main.dart';

void main() {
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

  testWidgets('dashboard shows the operations metrics and panels', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpAdminDashboard(tester);

    expect(find.byKey(const ValueKey('admin-logo')), findsOneWidget);
    expect(find.text('Keep the learning loop moving.'), findsOneWidget);
    expect(find.text('Registered Players'), findsOneWidget);
    expect(find.text('Active Learners'), findsOneWidget);
    expect(find.text('Games Played'), findsOneWidget);
    expect(find.text('Modes Available'), findsOneWidget);
    expect(find.text('Waste Items'), findsWidgets);
    expect(find.text('Avg. Player Score'), findsOneWidget);
    expect(find.text('Player Activity & Completed Games'), findsOneWidget);
    expect(find.text('Game Mode Popularity'), findsOneWidget);
    expect(find.text('Recent Game Sessions'), findsOneWidget);
    expect(tester.getSize(find.text('DURATION')).height, lessThan(20));
    expect(find.text('Workspace Pulse'), findsOneWidget);
    expect(find.text('MAIN NAVIGATION'), findsOneWidget);
    expect(find.text('CONTENT DATABASE'), findsOneWidget);
    expect(find.text('INSIGHTS & METRICS'), findsOneWidget);
    expect(find.text('SYSTEM ADMINISTRATION'), findsOneWidget);
    expect(find.text('Jordan Lee'), findsOneWidget);
    expect(find.text('Super Admin'), findsOneWidget);

    await tester.tap(find.text('18'));
    await tester.pumpAndSettle();
    expect(find.textContaining('1 completed round'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Waste Catcher'));
    await tester.pumpAndSettle();
    expect(find.text('Waste Catcher · 1 of 6 sessions'), findsOneWidget);

    await tester.tap(find.text('View Reports'));
    await tester.pumpAndSettle();
    expect(find.text('Reports and Analytics'), findsWidgets);
  });

  testWidgets('game modes can be configured and disabled', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpAdminDashboard(tester);
    await _openAdminModule(tester, 'games');
    await tester.pumpAndSettle();
    expect(find.text('Shape how students learn.'), findsOneWidget);
    expect(find.text('Waste Catcher'), findsWidgets);
    expect(find.text('Eco Quiz'), findsWidgets);
    expect(find.text('Waste Match'), findsOneWidget);

    await tester.tap(find.byTooltip('Configure Waste Catcher'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('mode-rule-Timer (seconds)')),
      '70',
    );
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(find.text('70s'), findsOneWidget);

    await tester.tap(find.text('Disable Mode').first);
    await tester.pumpAndSettle();
    expect(find.text('Disabled'), findsOneWidget);
    expect(find.text('Enable Mode'), findsOneWidget);
  });

  testWidgets('level management filters and creates levels', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpAdminDashboard(tester);
    await _openAdminModule(tester, 'levels');
    await tester.pumpAndSettle();

    expect(find.text('Build a steady learning climb.'), findsOneWidget);
    expect(find.text('First Sort'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('level-search')),
      'Hazard',
    );
    await tester.tap(find.text('Filter'));
    await tester.pumpAndSettle();
    expect(find.text('Hazard Awareness'), findsOneWidget);
    expect(find.text('First Sort'), findsNothing);

    await tester.enterText(find.byKey(const ValueKey('level-search')), '');
    await tester.tap(find.text('Filter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add New Level'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('level-title')),
      'Neighborhood Sort',
    );
    await tester.enterText(
      find.byKey(const ValueKey('level-description')),
      'Practice sorting with everyday neighborhood items.',
    );
    await tester.tap(find.text('Create Level'));
    await tester.pumpAndSettle();

    expect(find.text('Neighborhood Sort'), findsOneWidget);
  });

  testWidgets('remaining admin modules show their domain summaries', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpAdminDashboard(tester);

    final modules = [
      ('levels', null, 'Build a steady learning climb.'),
      ('waste', null, 'Give every waste item an accurate next step.'),
      ('waste', 'Categories', 'Make sorting streams unmistakable.'),
      ('quiz', null, 'Turn segregation knowledge into lasting habit.'),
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
      expect(find.text('Soiled paper tissue'), findsOneWidget);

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
      expect(find.text('Soiled paper tissue'), findsOneWidget);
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
    expect(find.text('Fallen dry leaves'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('waste-item-search')),
      'fluorescent',
    );
    await tester.tap(find.text('Filter'));
    await tester.pumpAndSettle();

    expect(find.text('Fluorescent light tube'), findsOneWidget);
    expect(find.text('Fallen dry leaves'), findsNothing);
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

    await tester.tap(find.text('View 2 items →').first);
    await tester.pumpAndSettle();
    expect(find.text('Fallen dry leaves'), findsOneWidget);
    expect(find.text('Banana peel'), findsOneWidget);
    expect(find.text('Plastic snack wrapper'), findsNothing);
  });

  testWidgets('quiz bank filters and adds a question', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpAdminDashboard(tester);
    await _openAdminModule(tester, 'quiz');
    await tester.pumpAndSettle();
    expect(find.text('Total Questions in Bank'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('quiz-search')),
      'fluorescent',
    );
    await tester.tap(find.text('Filter'));
    await tester.pumpAndSettle();
    expect(find.textContaining('broken fluorescent tube'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('quiz-search')), '');
    await tester.tap(find.text('Filter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Question').first);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('quiz-question-prompt')),
      'Where should clean glass jars be placed?',
    );
    await tester.enterText(
      find.byKey(const ValueKey('quiz-question-reasoning')),
      'Clean glass belongs in the recyclable stream.',
    );
    await tester.enterText(
      find.byKey(const ValueKey('quiz-question-topic')),
      'Recycling',
    );
    await tester.enterText(
      find.byKey(const ValueKey('quiz-question-answer')),
      'Key: A',
    );
    await tester.tap(find.text('Add Question').last);
    await tester.pumpAndSettle();
    expect(
      find.text('Where should clean glass jars be placed?'),
      findsOneWidget,
    );
  });

  testWidgets('player management filters, views, and updates players', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpAdminDashboard(tester);
    await _openAdminModule(tester, 'players');
    await tester.pumpAndSettle();

    expect(find.text('Know who is learning.'), findsOneWidget);
    expect(find.text('PLAYER ID'), findsOneWidget);
    expect(find.text('Lucas Martin'), findsOneWidget);
    expect(find.text('Amara Santos'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('player-search')),
      'ES-1047',
    );
    await tester.tap(find.text('Filter'));
    await tester.pumpAndSettle();
    expect(find.text('Liam Chen'), findsOneWidget);
    expect(find.text('Lucas Martin'), findsNothing);

    await tester.ensureVisible(find.byTooltip('View Liam Chen'));
    await tester.tap(find.byTooltip('View Liam Chen'));
    await tester.pumpAndSettle();
    expect(find.text('liam@example.com'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const ValueKey('player-search')), '');
    await tester.tap(find.byKey(const ValueKey('player-status-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Inactive').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Filter'));
    await tester.pumpAndSettle();
    expect(find.text('Lucas Martin'), findsOneWidget);
    expect(find.text('Maya Patel'), findsOneWidget);
    expect(find.text('Olivia Kim'), findsNothing);

    await tester.tap(find.byTooltip('Activate Lucas Martin'));
    await tester.pumpAndSettle();
    expect(find.text('Lucas Martin is now active.'), findsOneWidget);
  });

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
    await tester.tap(find.text('Download EcoSort'));
    await tester.tap(find.text('angryturtl.itch.io'));
    await tester.tap(find.byKey(const ValueKey('header-download-app')));
    await tester.pumpAndSettle();
    expect(openedUrls, List.filled(3, 'https://angryturtl.itch.io'));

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

    // Test Download Dialog
    final download = find.byKey(const ValueKey('footer-download-app'));
    await tester.ensureVisible(download);
    await tester.pumpAndSettle();
    await tester.tap(download);
    await tester.pumpAndSettle();
    expect(find.text('Download EcoSort'), findsWidgets);
    expect(find.text('Android APK'), findsOneWidget);
    expect(find.text('Web Application (Instant Play)'), findsOneWidget);
    expect(
      find.text('Desktop Research Station (Windows / Mac)'),
      findsOneWidget,
    );

    // Trigger download
    await tester.tap(find.text('Android APK'));
    await tester.pumpAndSettle();
    expect(
      find.text('Starting EcoSort Android APK download (v1.2.0)...'),
      findsOneWidget,
    );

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

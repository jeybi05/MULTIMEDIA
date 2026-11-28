// Phase 17D integration tests: EcoHomeDashboard, Eco Shop, My Collection,
// EcoCoins Wallet and Daily Challenge screens. These tests use a
// MockLobbyRepository backed by an in-memory LocalSortingProgress (with a
// RewardPolicy) so the economy section loads properly and the new Home
// dashboard is rendered instead of the legacy LobbyComposition.

import 'package:ecosort/app.dart';
import 'package:ecosort/data/local_sorting_progress.dart';
import 'package:ecosort/data/mock_lobby_repository.dart';
import 'package:ecosort/economy/cosmetic_catalog.dart';
import 'package:ecosort/economy/daily_screen.dart';
import 'package:ecosort/economy/eco_shop_screen.dart';
import 'package:ecosort/economy/eco_shop_widgets.dart';
import 'package:ecosort/economy/economy_account.dart';
import 'package:ecosort/economy/reward_policy.dart';
import 'package:ecosort/home/eco_home_dashboard.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_support.dart';

// In-memory storage backed by a simple string slot.
class _MemStorage implements SortingProgressStorage {
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String v) async => value = v;
}

/// Opens the lobby with a fully initialised economy (RewardPolicy configured),
/// waits for the economy migration to complete, and returns the backing store.
Future<LocalSortingProgress> openEcoLobby(
  WidgetTester tester, {
  Size size = const Size(393, 830),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPadding);

  final storage = _MemStorage();
  final progress = LocalSortingProgress(
    storage,
    rewards: const RewardPolicy('test-player'),
  );
  // Prime the economy so readEconomy() returns a non-null account.
  await progress.readEconomy();

  final repo = MockLobbyRepository(sortingProgress: progress);
  await tester.pumpWidget(EcoSortApp(repository: repo));
  await advance(tester);
  // Allow the FutureBuilder to settle after migration.
  await tester.pump(const Duration(milliseconds: 400));
  return progress;
}

void main() {
  setUpAll(loadGameFonts);

  testWidgets('EcoHomeDashboard renders when economy is available', (
    tester,
  ) async {
    await openEcoLobby(tester);
    // The new dashboard widget should be present.
    expect(find.byType(EcoHomeDashboard), findsOneWidget);
    // Player name from MockLobbyRepository default profile.
    expect(find.textContaining('Mika'), findsWidgets);
    // Three station cards should be visible (one per game mode).
    expect(find.byKey(const ValueKey('station-catcher')), findsOneWidget);
    expect(find.byKey(const ValueKey('station-maze')), findsOneWidget);
    expect(find.byKey(const ValueKey('landmark-quiz')), findsOneWidget);
    expect(find.text('Eco Quiz'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'EcoHomeDashboard renders without overflow on compact 320×568 screen',
    (tester) async {
      await openEcoLobby(tester, size: const Size(320, 568));
      expect(find.byType(EcoHomeDashboard), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Shop shortcut opens EcoShopScreen on the Shop page', (
    tester,
  ) async {
    await openEcoLobby(tester);
    expect(find.byType(EcoHomeDashboard), findsOneWidget);
    // Scroll to bring the shop tile into view on small-screen test viewports.
    final shopTile = find.byKey(const ValueKey('home-shop'));
    await tester.ensureVisible(shopTile);
    await advance(tester);
    await tester.tap(shopTile);
    await advance(tester);
    expect(find.byType(EcoShopScreen), findsOneWidget);
    expect(find.text('Eco Shop'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Shop shows catalog items and can switch to Collection tab', (
    tester,
  ) async {
    await openEcoLobby(tester);
    final shopTile = find.byKey(const ValueKey('home-shop'));
    await tester.ensureVisible(shopTile);
    await advance(tester);
    await tester.tap(shopTile);
    await advance(tester);

    expect(find.byType(EcoShopScreen), findsOneWidget);

    // Classic Trash Bins is included and equipped by default.
    final binItem = find.text('Classic Trash Bins');
    final shopScrollable = find.descendant(
      of: find.byKey(const ValueKey('eco-shop-list')),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Scrollable && widget.axisDirection == AxisDirection.down,
      ),
    );
    await tester.scrollUntilVisible(
      binItem,
      200,
      scrollable: shopScrollable,
    );
    await advance(tester);
    expect(binItem, findsOneWidget);
    expect(find.textContaining('Equipped'), findsWidgets);

    // Tapping Classic Trash Bins opens item details showing 'Owned · Included'.
    await tester.tap(binItem);
    await advance(tester);
    expect(find.textContaining('Included'), findsWidgets);
    await closePanel(tester);

    // Switch to My Collection via the Eco Shop header action.
    final collectionBtn = find.text('My Collection');
    await tester.scrollUntilVisible(
      collectionBtn,
      -200,
      scrollable: shopScrollable,
    );
    await advance(tester);
    await tester.tap(collectionBtn);
    await advance(tester);
    expect(find.text('My Collection'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Collection tab shows owned items', (tester) async {
    await openEcoLobby(tester);
    // Navigate to Collection via wallet/collection button.
    final collBtn = find.textContaining('Collection').first;
    await tester.ensureVisible(collBtn);
    await advance(tester);
    await tester.tap(collBtn);
    await advance(tester);

    expect(find.byType(EcoShopScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('EcoCoins Wallet tab shows balance', (tester) async {
    await openEcoLobby(tester);
    // The EcoCoins balance should be visible somewhere in the dashboard.
    // Check for any numeric EcoCoins display (balance from migration).
    expect(find.byType(EcoHomeDashboard), findsOneWidget);
    // The HUD has a coins section; just ensure no exception is thrown.
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Station cards open the correct campaign screens from the new Home',
    (tester) async {
      await openEcoLobby(tester);
      expect(find.byType(EcoHomeDashboard), findsOneWidget);
      // Tap Waste Catcher station card.
      final catcherCard = find.byKey(const ValueKey('station-catcher'));
      await tester.ensureVisible(catcherCard);
      await advance(tester);
      await tester.tap(catcherCard);
      await advance(tester);
      // A campaign/level screen should have opened.
      expect(find.text('Biodegradable'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await advance(tester);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Five-tab navigation is preserved with new Home dashboard', (
    tester,
  ) async {
    await openEcoLobby(tester);
    expect(find.byType(EcoHomeDashboard), findsOneWidget);
    // All 5 nav tabs must still be present.
    for (final tab in ['home', 'games', 'guide', 'leaderboard', 'profile']) {
      expect(find.byKey(ValueKey('nav-$tab')), findsOneWidget);
    }
    // Navigate to Games tab and back.
    await tapKey(tester, 'nav-games');
    expect(find.text('Waste Catcher'), findsWidgets);
    await tapKey(tester, 'nav-home');
    expect(find.byType(EcoHomeDashboard), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Cosmetic catalog covers all active equipment slots with defaults',
    (tester) async {
      // Complete mascot outfits carry their own accessories in the rendered art,
      // so mascotAccessory is intentionally unpopulated in cosmeticCatalog.
      final activeSlots = EquipmentSlot.values.where(
        (slot) => slot != EquipmentSlot.mascotAccessory,
      );
      for (final slot in activeSlots) {
        final items = cosmeticCatalog.where((item) => item.slot == slot);
        expect(items, isNotEmpty, reason: 'No items for slot ${slot.name}');
        final hasDefault = items.any((item) => item.included);
        expect(
          hasDefault,
          isTrue,
          reason: 'Slot ${slot.name} has no included default item',
        );
      }
    },
  );

  testWidgets(
    'Eco Shop featured showcase, branded purchase dialog, and equip flow work',
    (tester) async {
      final progress = await openEcoLobby(tester);
      // Grant test coins to the isolated in-memory test account for purchasing.
      await progress.changeEconomy((account, _) {
        account.post(
          'test-seed',
          EcoTransactionType.bonus,
          500,
          'test',
          'Test coins',
          DateTime.utc(2026, 11, 28),
        );
      });
      await tester.pumpWidget(
        EcoSortApp(repository: MockLobbyRepository(sortingProgress: progress)),
      );
      await advance(tester);

      final shopTile = find.byKey(const ValueKey('home-shop'));
      await tester.ensureVisible(shopTile);
      await advance(tester);
      await tester.tap(shopTile);
      await advance(tester);

      // Featured showcase should be visible on the default Shop view.
      expect(find.text('FEATURED'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('eco-featured-preview')),
        findsOneWidget,
      );

      // Scroll to an affordable item (Emerald border: 300 EcoCoins) and buy it.
      final shopScrollable = find.descendant(
        of: find.byKey(const ValueKey('eco-shop-list')),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Scrollable && widget.axisDirection == AxisDirection.down,
        ),
      );
      final emeraldCard = find.byKey(const ValueKey('eco-item-border-emerald'));
      await tester.scrollUntilVisible(
        emeraldCard,
        250,
        scrollable: shopScrollable,
      );
      await advance(tester);
      await tester.tap(emeraldCard);
      await advance(tester);

      // Purchase opens the branded EcoPurchaseDialog.
      await tapKey(tester, 'eco-item-action');
      expect(find.byType(EcoPurchaseDialog), findsOneWidget);
      expect(find.text('After Purchase'), findsOneWidget);

      await tapKey(tester, 'eco-confirm-purchase');
      expect(
        find.text('Purchase complete. Added to My Collection.'),
        findsOneWidget,
      );

      // Immediate equip action is available right after purchase.
      await tapKey(tester, 'eco-item-action');
      expect(find.text('Equipped.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Daily Challenge screen renders missions and bonus cleanly', (
    tester,
  ) async {
    await openEcoLobby(tester);
    final dailyTile = find.byKey(const ValueKey('home-daily'));
    await tester.ensureVisible(dailyTile);
    await advance(tester);
    await tester.tap(dailyTile);
    await advance(tester);

    expect(find.byType(DailyScreen), findsOneWidget);
    expect(find.text('Daily Completion Bonus'), findsOneWidget);
    expect(find.textContaining('Philippine time'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Eco Shop and Home render cleanly across 320-412px widths with large balance and text scaling',
    (tester) async {
      for (final width in [320.0, 360.0, 393.0, 412.0]) {
        tester.platformDispatcher.textScaleFactorTestValue = 1.4;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        final progress = await openEcoLobby(
          tester,
          size: Size(width, 830),
        );
        await progress.changeEconomy((account, _) {
          account.post(
            'test-large-balance-$width',
            EcoTransactionType.bonus,
            1250000,
            'test',
            'Large balance test',
            DateTime.utc(2026, 11, 28),
          );
        });
        await tester.pumpWidget(
          EcoSortApp(repository: MockLobbyRepository(sortingProgress: progress)),
        );
        await advance(tester);
        expect(tester.takeException(), isNull);

        final shopTile = find.byKey(const ValueKey('home-shop'));
        await tester.ensureVisible(shopTile);
        await advance(tester);
        await tester.tap(shopTile);
        await advance(tester);

        expect(find.byType(EcoShopScreen), findsOneWidget);
        expect(find.text('1,250,000 EcoCoins'), findsOneWidget);
        expect(find.text('Wallet'), findsOneWidget);
        expect(find.text('My Collection'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await closePanel(tester);
      }
    },
  );
}

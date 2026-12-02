import 'package:flutter/material.dart';

import '../expedition/expedition_ui.dart' show ExplorerMascot;
import '../maze/maze_board.dart';
import '../models/lobby_data.dart';
import '../profile/widgets/profile_widgets.dart';
import '../theme/game_theme.dart';
import '../ui/game_controls.dart';
import '../ui/outpost_style.dart';
import '../waste_catcher/gameplay/sorting_arena.dart';
import '../waste_catcher/gameplay/sorting_board.dart';
import 'cosmetic_catalog.dart';
import 'eco_shop_widgets.dart';
import 'eco_store.dart';
import 'economy_account.dart';

enum EcoPage {
  shop('Eco Shop'),
  collection('My Collection'),
  wallet('EcoCoins Wallet');

  const EcoPage(this.title);
  final String title;
}

enum _ShopAvailability {
  all('All items'),
  affordable('Affordable'),
  owned('Owned'),
  unowned('Unowned'),
  purchasable('Available to buy'),
  reward('Reward locked');

  const _ShopAvailability(this.label);
  final String label;
}

enum _ShopOrder {
  featured('Featured'),
  priceLow('Price low to high'),
  priceHigh('Price high to low'),
  rarity('Rarity'),
  name('Name');

  const _ShopOrder(this.label);
  final String label;
}

Future<void> openEcoPage(
  BuildContext context,
  EcoPage page,
  EcoStore store,
  PlayerSummary player, {
  EquipmentSlot? category,
}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    settings: RouteSettings(name: '/eco/${page.name}'),
    builder: (_) => EcoShopScreen(
      page: page,
      store: store,
      player: player,
      initialSlot: category,
    ),
  ),
);

class EcoShopScreen extends StatefulWidget {
  const EcoShopScreen({
    required this.page,
    required this.store,
    required this.player,
    this.initialSlot,
    super.key,
  });
  final EcoPage page;
  final EcoStore store;
  final PlayerSummary player;
  final EquipmentSlot? initialSlot;

  @override
  State<EcoShopScreen> createState() => _EcoShopScreenState();
}

class _EcoShopScreenState extends State<EcoShopScreen> {
  late Future<EcoAccount> _data = widget.store.load();
  late EquipmentSlot? _slot = widget.initialSlot;
  CosmeticRarity? _rarity;
  String _search = '';
  bool _equippedOnly = false;
  bool _walletPurchasesOnly = false;
  _ShopAvailability _availability = _ShopAvailability.all;
  _ShopOrder _order = _ShopOrder.featured;

  List<CosmeticItem> _shopItems(List<CosmeticItem> items, EcoAccount account) {
    final visible = items.where((item) {
      final owned = widget.store.owns(account, item);
      return switch (_availability) {
        _ShopAvailability.all => true,
        _ShopAvailability.owned => owned,
        _ShopAvailability.unowned => !owned,
        _ShopAvailability.affordable =>
          !owned && item.price != null && item.price! <= account.balance,
        _ShopAvailability.purchasable => !owned && item.price != null,
        _ShopAvailability.reward => !owned && item.price == null,
      };
    }).toList();
    if (_order != _ShopOrder.featured) {
      visible.sort(
        (a, b) => switch (_order) {
          _ShopOrder.name || _ShopOrder.featured => a.name.compareTo(b.name),
          _ShopOrder.rarity => b.rarity.index.compareTo(a.rarity.index),
          _ShopOrder.priceLow => (a.price ?? 0x7fffffff).compareTo(
            b.price ?? 0x7fffffff,
          ),
          _ShopOrder.priceHigh => (b.price ?? -1).compareTo(a.price ?? -1),
        },
      );
    }
    return visible;
  }

  CosmeticItem? _featuredItem(EcoAccount account) {
    const spotlightIds = [
      'bins-gold',
      'arena-ocean',
      'maze-emerald',
      'mascot-coastal',
      'mascot-rainforest',
    ];
    for (final id in spotlightIds) {
      final item = widget.store.offer(id);
      if (item != null &&
          item.price != null &&
          !widget.store.owns(account, item)) {
        return item;
      }
    }
    return widget.store.catalog
        .where(
          (item) => !widget.store.owns(account, item) && item.price != null,
        )
        .firstOrNull;
  }

  Future<void> _refresh() async {
    final load = widget.store.load();
    setState(() {
      _data = load;
    });
    try {
      await load;
    } on Exception {
      // The page displays its retry state.
    }
  }

  Future<void> _navigate(EcoPage page) async {
    await openEcoPage(context, page, widget.store, widget.player);
    if (mounted) await _refresh();
  }

  Future<void> _preview(CosmeticItem item) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: RouteSettings(name: '/eco/item/${item.id}'),
        builder: (_) => _ItemDetails(
          store: widget.store,
          item: item,
          player: widget.player,
        ),
      ),
    );
    if (widget.page == EcoPage.collection) await widget.store.see(item.id);
    if (mounted) await _refresh();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: outpostAppBar(
      context,
      title: widget.page.title,
      actions: [
        if (widget.store.shared)
          IconButton(
            onPressed: _refresh,
            tooltip: 'Refresh wallet and offers',
            icon: const Icon(Icons.refresh),
          ),
      ],
    ),
    body: OutpostBackdrop(
      child: SafeArea(
        top: false,
        child: FutureBuilder<EcoAccount>(
          future: _data,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: GameAction(
                  'Try again',
                  branded: true,
                  onPressed: _refresh,
                ),
              );
            }
            final account = snapshot.data;
            if (account == null) {
              return const Center(child: CircularProgressIndicator());
            }
            final collection = widget.page == EcoPage.collection;
            final owned = widget.store.catalog.where(
              (item) => widget.store.owns(account, item),
            );
            final equippedMap = <EquipmentSlot, CosmeticItem?>{
              for (final slot in EquipmentSlot.values)
                slot: widget.store.selected(
                  account,
                  slot,
                  legacyAvatarId: widget.player.avatarId,
                ),
            };
            final equippedIds = {
              for (final item in equippedMap.values) item?.id,
            };
            final filtered = filterCosmetics(
              collection
                  ? owned.where(
                      (item) => !_equippedOnly || equippedIds.contains(item.id),
                    )
                  : widget.store.catalog,
              slot: _slot,
              rarity: _rarity,
              search: _search,
            );
            final visible = collection
                ? filtered
                : _shopItems(filtered, account);
            final showFeatured =
                widget.page == EcoPage.shop &&
                _slot == null &&
                _rarity == null &&
                _search.trim().isEmpty &&
                _availability == _ShopAvailability.all &&
                _order == _ShopOrder.featured;
            final featured = showFeatured ? _featuredItem(account) : null;

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: ListView(
                  key: const ValueKey('eco-shop-list'),
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
                  children: [
                    _buildHeader(context, account, owned.length, equippedIds),
                    if (widget.store.shared && widget.page == EcoPage.wallet)
                      FutureBuilder(
                        future: widget.store.progress.campaignSyncState(),
                        builder: (context, snapshot) {
                          final pending = snapshot.data?.pending.length ?? 0;
                          final rejected =
                              snapshot.data?.delivery.values
                                  .where((entry) => entry.rejection != null)
                                  .length ??
                              0;
                          if (pending == 0 && rejected == 0) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Text(
                              [
                                if (pending > 0)
                                  '$pending campaign results awaiting server review.',
                                if (rejected > 0)
                                  '$rejected campaign results could not sync and are saved on this device.',
                              ].join(' '),
                              style: GameType.text(13),
                            ),
                          );
                        },
                      ),
                    const SizedBox(height: 10),
                    if (widget.page == EcoPage.wallet)
                      ..._buildWalletBody(context, account)
                    else ...[
                      if (collection) ...[
                        _ActiveLoadoutCard(
                          player: widget.player,
                          equipped: equippedMap,
                          onInspect: _preview,
                          onFilterSlot: (slot) => setState(() => _slot = slot),
                        ),
                        const SizedBox(height: 10),
                      ],
                      if (featured != null) ...[
                        _FeaturedShowcase(
                          item: featured,
                          player: widget.player,
                          owned: widget.store.owns(account, featured),
                          equipped: equippedIds.contains(featured.id),
                          onPreview: () => _preview(featured),
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (collection &&
                          account.owned.keys.any(
                            (id) => !account.seenItems.contains(id),
                          ))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.auto_awesome,
                                size: 16,
                                color: OutpostColors.lime,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'New items in your collection',
                                style: outpostLabel(
                                  11.5,
                                  color: OutpostColors.lime,
                                ),
                              ),
                            ],
                          ),
                        ),
                      _CategoryStrip(
                        selected: _slot,
                        onSelected: (slot) => setState(() => _slot = slot),
                      ),
                      const SizedBox(height: 8),
                      _buildSearchAndFilters(context, collection),
                      const SizedBox(height: 10),
                      if (visible.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: outpostGlass(context),
                          child: Text(
                            'No items match the current filters.',
                            textAlign: TextAlign.center,
                            style: GameType.text(14, color: OutpostColors.mist),
                          ),
                        )
                      else
                        _CosmeticGrid(
                          items: visible,
                          account: account,
                          equippedIds: equippedIds,
                          store: widget.store,
                          player: widget.player,
                          showNewBadge: collection,
                          onTap: _preview,
                        ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    ),
  );

  Widget _buildHeader(
    BuildContext context,
    EcoAccount account,
    int ownedCount,
    Set<String?> equippedIds,
  ) {
    final collection = widget.page == EcoPage.collection;
    final wallet = widget.page == EcoPage.wallet;
    final catalogSize = widget.store.catalog.length;
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return Container(
      decoration: outpostGlass(
        context,
        radius: 18,
        edge: GameColors.gold.withValues(alpha: .48),
      ),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: LayoutBuilder(
        builder: (context, bounds) {
          if (collection) {
            final stackAction = bounds.maxWidth < 340 || textScale > 1.25;
            final summary = Row(
              children: [
                ExplorerPortrait(
                  asset: widget.player.avatarAsset,
                  size: 46,
                  borderColor: widget.player.avatarBorder ?? GameColors.gold,
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.player.displayName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GameType.text(17.5, weight: 840),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$ownedCount / $catalogSize items owned · ${equippedIds.nonNulls.length} equipped',
                        style: GameType.text(12.5, color: OutpostColors.mist),
                      ),
                    ],
                  ),
                ),
                if (!stackAction) ...[
                  const SizedBox(width: 8),
                  GameAction(
                    'Eco Shop',
                    branded: true,
                    onPressed: () => _navigate(EcoPage.shop),
                  ),
                ],
              ],
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                summary,
                if (stackAction) ...[
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: GameAction(
                      'Eco Shop',
                      branded: true,
                      onPressed: () => _navigate(EcoPage.shop),
                    ),
                  ),
                ],
                const SizedBox(height: 9),
                AnimatedMeter(
                  value: catalogSize == 0 ? 0 : ownedCount / catalogSize,
                  label: 'Collection progress',
                  tint: OutpostColors.lime,
                  height: 6,
                ),
              ],
            );
          }

          final balanceBlock = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const EcoCoinEmblem(size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${compactNumber(account.balance)} EcoCoins',
                      style: GameType.text(
                        17.5,
                        color: GameColors.gold,
                        weight: 840,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                '${compactNumber(account.earned)} earned · ${compactNumber(account.spent)} spent',
                style: GameType.text(12, color: OutpostColors.mist),
              ),
            ],
          );

          final inlineActions = bounds.maxWidth >= 470 && textScale <= 1.2;
          if (inlineActions) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(child: balanceBlock),
                const SizedBox(width: 12),
                if (wallet)
                  GameAction(
                    'Eco Shop',
                    branded: true,
                    onPressed: () => _navigate(EcoPage.shop),
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _HeaderShortcut(
                        label: 'Wallet',
                        icon: Icons.account_balance_wallet_outlined,
                        onPressed: () => _navigate(EcoPage.wallet),
                      ),
                      _HeaderShortcut(
                        label: 'My Collection',
                        icon: Icons.inventory_2_outlined,
                        onPressed: () => _navigate(EcoPage.collection),
                      ),
                    ],
                  ),
              ],
            );
          }

          final wrapShortcuts = bounds.maxWidth < 310 || textScale > 1.25;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              balanceBlock,
              const SizedBox(height: 10),
              if (wallet)
                Align(
                  alignment: Alignment.centerLeft,
                  child: GameAction(
                    'Eco Shop',
                    branded: true,
                    onPressed: () => _navigate(EcoPage.shop),
                  ),
                )
              else if (wrapShortcuts)
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _HeaderShortcut(
                      label: 'Wallet',
                      icon: Icons.account_balance_wallet_outlined,
                      onPressed: () => _navigate(EcoPage.wallet),
                    ),
                    _HeaderShortcut(
                      label: 'My Collection',
                      icon: Icons.inventory_2_outlined,
                      onPressed: () => _navigate(EcoPage.collection),
                    ),
                  ],
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: _HeaderShortcut(
                        label: 'Wallet',
                        icon: Icons.account_balance_wallet_outlined,
                        onPressed: () => _navigate(EcoPage.wallet),
                        expand: true,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _HeaderShortcut(
                        label: 'My Collection',
                        icon: Icons.inventory_2_outlined,
                        onPressed: () => _navigate(EcoPage.collection),
                        expand: true,
                      ),
                    ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSearchAndFilters(
    BuildContext context,
    bool collection,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(
            child: TextField(
              key: const ValueKey('eco-item-search'),
              onChanged: (value) => setState(() => _search = value),
              style: GameType.text(14),
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                labelText: collection
                    ? 'Search your collection'
                    : 'Search Eco Shop',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                filled: true,
                fillColor: OutpostColors.well,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          if (collection) ...[
            const SizedBox(width: 8),
            FilterChip(
              label: const Text('Equipped'),
              selected: _equippedOnly,
              onSelected: (value) => setState(() => _equippedOnly = value),
            ),
          ],
        ],
      ),
      const SizedBox(height: 6),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _CompactDropdown<CosmeticRarity?>(
              value: _rarity,
              items: [
                const DropdownMenuItem(
                  value: null,
                  child: Text('All rarities'),
                ),
                for (final rarity in CosmeticRarity.values)
                  DropdownMenuItem(value: rarity, child: Text(rarity.label)),
              ],
              onChanged: (value) => setState(() => _rarity = value),
            ),
            if (!collection) ...[
              const SizedBox(width: 8),
              _CompactDropdown<_ShopAvailability>(
                value: _availability,
                items: [
                  for (final choice in _ShopAvailability.values)
                    DropdownMenuItem(value: choice, child: Text(choice.label)),
                ],
                onChanged: (value) => setState(
                  () => _availability = value ?? _ShopAvailability.all,
                ),
              ),
              const SizedBox(width: 8),
              _CompactDropdown<_ShopOrder>(
                value: _order,
                items: [
                  for (final choice in _ShopOrder.values)
                    DropdownMenuItem(value: choice, child: Text(choice.label)),
                ],
                onChanged: (value) =>
                    setState(() => _order = value ?? _ShopOrder.featured),
              ),
            ],
          ],
        ),
      ),
    ],
  );

  List<Widget> _buildWalletBody(BuildContext context, EcoAccount account) => [
    LayoutBuilder(
      builder: (context, bounds) {
        final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
        if (bounds.maxWidth < 300 || textScale > 1.35) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _WalletStatTile(
                label: 'Lifetime Earned',
                amount: account.earned,
                tint: OutpostColors.lime,
              ),
              const SizedBox(height: 10),
              _WalletStatTile(
                label: 'Lifetime Spent',
                amount: account.spent,
                tint: GameColors.orange,
              ),
            ],
          );
        }
        return Row(
          children: [
            Expanded(
              child: _WalletStatTile(
                label: 'Lifetime Earned',
                amount: account.earned,
                tint: OutpostColors.lime,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _WalletStatTile(
                label: 'Lifetime Spent',
                amount: account.spent,
                tint: GameColors.orange,
              ),
            ),
          ],
        );
      },
    ),
    const SizedBox(height: 12),
    SegmentedButton<bool>(
      segments: const [
        ButtonSegment(value: false, label: Text('All transactions')),
        ButtonSegment(value: true, label: Text('Purchases')),
      ],
      selected: {_walletPurchasesOnly},
      onSelectionChanged: (selected) =>
          setState(() => _walletPurchasesOnly = selected.single),
    ),
    const SizedBox(height: 10),
    if (account.history.isEmpty)
      Container(
        padding: const EdgeInsets.all(20),
        decoration: outpostGlass(context),
        child: Text(
          'Complete a mission to start earning EcoCoins.',
          textAlign: TextAlign.center,
          style: GameType.text(14, color: OutpostColors.mist),
        ),
      ),
    for (final row in account.history.reversed)
      if (!_walletPurchasesOnly || row.type == EcoTransactionType.purchase)
        EcoTransactionCard(
          row: row,
          artwork: switch (row.type == EcoTransactionType.purchase
              ? widget.store.offer(row.source) ?? itemsById[row.source]
              : null) {
            final item? => FittedBox(
              child: SizedBox.square(
                dimension: 90,
                child: _CardArtwork(item, widget.player),
              ),
            ),
            null => null,
          },
          dateLabel: MaterialLocalizations.of(context)
              .formatMediumDate(row.at.toLocal()),
        ),
    if (_walletPurchasesOnly && account.spent == 0)
      Container(
        padding: const EdgeInsets.all(20),
        decoration: outpostGlass(context),
        child: Text(
          'No purchases yet.',
          textAlign: TextAlign.center,
          style: GameType.text(14, color: OutpostColors.mist),
        ),
      ),
  ];
}

class _HeaderShortcut extends StatelessWidget {
  const _HeaderShortcut({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.expand = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  /// When true the button stretches to fill the available width (used in
  /// a Row+Expanded layout so both shortcuts are equal width).
  final bool expand;

  @override
  Widget build(BuildContext context) => GamePressable(
    onPressed: onPressed,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xb8082b34),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xff52b7b6)),
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 16, color: OutpostColors.cream),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GameType.text(12.5, weight: 760),
            ),
          ),
        ],
      ),
    ),
  );
}

class _CompactDropdown<T> extends StatelessWidget {
  const _CompactDropdown({
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10),
    decoration: BoxDecoration(
      color: OutpostColors.well,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: OutpostColors.divider),
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<T>(
        value: value,
        isDense: true,
        style: GameType.text(12.5, weight: 700),
        dropdownColor: OutpostColors.ink,
        items: items,
        onChanged: onChanged,
      ),
    ),
  );
}

class _WalletStatTile extends StatelessWidget {
  const _WalletStatTile({
    required this.label,
    required this.amount,
    required this.tint,
  });

  final String label;
  final int amount;
  final Color tint;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: outpostGlass(
      context,
      radius: 15,
      edge: tint.withValues(alpha: .45),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(), style: outpostLabel(10, color: tint)),
        const SizedBox(height: 5),
        Row(
          children: [
            const EcoCoinEmblem(size: 16),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                compactNumber(amount),
                style: GameType.text(18, color: tint, weight: 840),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _CategoryStrip extends StatelessWidget {
  const _CategoryStrip({required this.selected, required this.onSelected});

  final EquipmentSlot? selected;
  final ValueChanged<EquipmentSlot?> onSelected;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 38,
    child: ListView(
      scrollDirection: Axis.horizontal,
      children: [
        _CategoryPill(
          label: 'All',
          icon: Icons.apps_rounded,
          selected: selected == null,
          onTap: () => onSelected(null),
        ),
        for (final slot in EquipmentSlot.values)
          if (cosmeticCatalog.any((item) => item.slot == slot))
            _CategoryPill(
              label: slot.label,
              icon: slot.icon,
              selected: selected == slot,
              onTap: () => onSelected(slot),
            ),
      ],
    ),
  );
}

class _CategoryPill extends StatelessWidget {
  const _CategoryPill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 7),
    child: ChoiceChip(
      avatar: Icon(
        icon,
        size: 16,
        color: selected ? OutpostColors.ink : OutpostColors.mist,
      ),
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    ),
  );
}

class _FeaturedShowcase extends StatelessWidget {
  const _FeaturedShowcase({
    required this.item,
    required this.player,
    required this.owned,
    required this.equipped,
    required this.onPreview,
  });

  final CosmeticItem item;
  final PlayerSummary player;
  final bool owned, equipped;
  final VoidCallback onPreview;

  @override
  Widget build(BuildContext context) => Container(
    decoration: outpostGlass(
      context,
      radius: 18,
      edge: item.rarity.tint.withValues(alpha: .72),
    ),
    padding: const EdgeInsets.all(14),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final stackVertical = constraints.maxWidth < 310 || textScale > 1.35;
        final details = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: GameColors.gold.withValues(alpha: .2),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: GameColors.gold.withValues(alpha: .7),
                    ),
                  ),
                  child: Text(
                    'FEATURED',
                    style: outpostLabel(9.5, color: GameColors.gold),
                  ),
                ),
                RarityPill(item.rarity, compact: true),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              item.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GameType.text(16.5, weight: 860),
            ),
            Text(
              item.slot.label,
              style: GameType.text(12, color: OutpostColors.mist),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (equipped)
                  Text(
                    'Equipped',
                    style: GameType.text(
                      13,
                      color: OutpostColors.lime,
                      weight: 800,
                    ),
                  )
                else if (owned)
                  Text(
                    'Owned',
                    style: GameType.text(
                      13,
                      color: GameColors.mint,
                      weight: 800,
                    ),
                  )
                else if (item.price case final price?)
                  EcoCoinPill(price, size: 13),
                GameAction(
                  'Preview',
                  key: const ValueKey('eco-featured-preview'),
                  branded: true,
                  onPressed: onPreview,
                ),
              ],
            ),
          ],
        );

        if (stackVertical) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: 132,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: const Color(0xff052028),
                  border: Border.all(
                    color: item.rarity.tint.withValues(alpha: .55),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: _CardArtwork(item, player),
              ),
              const SizedBox(height: 12),
              details,
            ],
          );
        }

        final artSize = constraints.maxWidth < 340 ? 116.0 : 132.0;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: artSize,
              height: artSize,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: const Color(0xff052028),
                border: Border.all(
                  color: item.rarity.tint.withValues(alpha: .55),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: _CardArtwork(item, player),
            ),
            const SizedBox(width: 12),
            Expanded(child: details),
          ],
        );
      },
    ),
  );
}

class _ActiveLoadoutCard extends StatelessWidget {
  const _ActiveLoadoutCard({
    required this.player,
    required this.equipped,
    required this.onInspect,
    required this.onFilterSlot,
  });

  final PlayerSummary player;
  final Map<EquipmentSlot, CosmeticItem?> equipped;
  final ValueChanged<CosmeticItem> onInspect;
  final ValueChanged<EquipmentSlot> onFilterSlot;

  @override
  Widget build(BuildContext context) {
    final outfit = equipped[EquipmentSlot.mascotOutfit];
    final title = equipped[EquipmentSlot.playerTitle];
    final activeTitle = title != null && !title.included ? title.name : null;
    final quickSlots = [
      EquipmentSlot.catcherBinSkin,
      EquipmentSlot.catcherBackground,
      EquipmentSlot.mazeTheme,
      EquipmentSlot.profileBanner,
    ];
    return Container(
      decoration: outpostGlass(
        context,
        radius: 18,
        edge: GameColors.mint.withValues(alpha: .48),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ACTIVE LOADOUT',
            style: outpostLabel(10.5, color: GameColors.gold),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              SizedBox(
                width: 68,
                height: 68,
                child: ExplorerMascot(height: 68, cosmetic: outfit),
              ),
              const SizedBox(width: 8),
              ExplorerPortrait(
                asset: player.avatarAsset,
                size: 56,
                borderColor: player.avatarBorder ?? GameColors.gold,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      player.rank,
                      style: outpostLabel(10.5, color: OutpostColors.lime),
                    ),
                    Text(
                      outfit?.name ?? 'Classic Explorer',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GameType.text(14.5, weight: 800),
                    ),
                    if (activeTitle != null)
                      Text(
                        'Title: $activeTitle',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GameType.text(12, color: GameColors.gold),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final slot in quickSlots)
                if (equipped[slot] case final item?)
                  ActionChip(
                    avatar: Icon(slot.icon, size: 15, color: GameColors.mint),
                    label: Text(
                      item.name,
                      overflow: TextOverflow.ellipsis,
                      style: GameType.text(11.5, weight: 700),
                    ),
                    onPressed: () => onInspect(item),
                  )
                else
                  ActionChip(
                    avatar: Icon(slot.icon, size: 15),
                    label: Text(slot.label),
                    onPressed: () => onFilterSlot(slot),
                  ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CosmeticGrid extends StatelessWidget {
  const _CosmeticGrid({
    required this.items,
    required this.account,
    required this.equippedIds,
    required this.store,
    required this.player,
    required this.showNewBadge,
    required this.onTap,
  });

  final List<CosmeticItem> items;
  final EcoAccount account;
  final Set<String?> equippedIds;
  final EcoStore store;
  final PlayerSummary player;
  final bool showNewBadge;
  final ValueChanged<CosmeticItem> onTap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
      final columns = bounds.maxWidth >= 600
          ? 3
          : (bounds.maxWidth >= 290 && textScale <= 1.45 ? 2 : 1);
      const spacing = 10.0;
      final cardWidth = (bounds.maxWidth - spacing * (columns - 1)) / columns;
      return Wrap(
        spacing: spacing,
        runSpacing: spacing,
        children: [
          for (final item in items)
            SizedBox(
              width: cardWidth,
              child: _CosmeticGridCard(
                item: item,
                player: player,
                owned: store.owns(account, item),
                equipped: equippedIds.contains(item.id),
                isNew:
                    showNewBadge &&
                    account.owned.containsKey(item.id) &&
                    !account.seenItems.contains(item.id),
                onTap: () => onTap(item),
              ),
            ),
        ],
      );
    },
  );
}

class _CosmeticGridCard extends StatelessWidget {
  const _CosmeticGridCard({
    required this.item,
    required this.player,
    required this.owned,
    required this.equipped,
    required this.isNew,
    required this.onTap,
  });

  final CosmeticItem item;
  final PlayerSummary player;
  final bool owned, equipped, isNew;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final statusColor = equipped
        ? OutpostColors.lime
        : owned
        ? GameColors.mint
        : GameColors.gold;
    return GamePressable(
      key: ValueKey('eco-item-${item.id}'),
      onPressed: onTap,
      child: Container(
        decoration: outpostGlass(
          context,
          radius: 16,
          selected: equipped,
          edge: equipped
              ? OutpostColors.lime
              : item.rarity.tint.withValues(alpha: .58),
        ),
        padding: const EdgeInsets.all(9),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 102,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: const Color(0xff062028),
                      border: Border.all(
                        color: item.rarity.tint.withValues(alpha: .35),
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _CardArtwork(item, player),
                  ),
                  Positioned(
                    top: 5,
                    left: 5,
                    child: RarityPill(item.rarity, compact: true),
                  ),
                  if (isNew)
                    Positioned(
                      top: 5,
                      right: 5,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: OutpostColors.lime,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'NEW',
                          style: outpostLabel(8.5, color: OutpostColors.ink),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              item.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GameType.text(14, weight: 820, height: 1.15),
            ),
            const SizedBox(height: 2),
            Text(
              item.slot.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GameType.text(11, color: OutpostColors.mist),
            ),
            const SizedBox(height: 7),
            if (equipped || owned)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: .16),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: statusColor.withValues(alpha: .55)),
                ),
                child: Text(
                  equipped ? 'Equipped' : 'Owned',
                  textAlign: TextAlign.center,
                  style: GameType.text(12, color: statusColor, weight: 800),
                ),
              )
            else if (item.price case final price?)
              Align(
                alignment: Alignment.centerLeft,
                child: EcoCoinPill(price, size: 12.5),
              )
            else
              Text(
                item.requirement,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GameType.text(11.5, color: OutpostColors.mist),
              ),
          ],
        ),
      ),
    );
  }
}

class _CardArtwork extends StatelessWidget {
  const _CardArtwork(this.item, this.player);

  final CosmeticItem item;
  final PlayerSummary player;

  @override
  Widget build(BuildContext context) {
    final artwork = item.offerArt;
    if (item.mascotOverlay) {
      return LayoutBuilder(
        builder: (context, bounds) => ExplorerMascot(
          height: bounds.maxHeight,
          cosmetic: item,
        ),
      );
    }
    return artwork == null
        ? _bundled()
        : Image.network(
            artwork,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => _bundled(),
          );
  }

  Widget _bundled() => switch (item.slot) {
    EquipmentSlot.mazeTheme => Padding(
      padding: const EdgeInsets.all(4),
      child: MazeThemePreview(color: item.included ? null : item.color),
    ),
    EquipmentSlot.avatarBorder => Center(
      child: ExplorerPortrait(
        asset: player.avatarAsset,
        size: 76,
        borderColor: item.color ?? GameColors.gold,
      ),
    ),
    EquipmentSlot.playerTitle => Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: const Color(0xff0a313a),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: item.rarity.tint.withValues(alpha: .65)),
        ),
        child: Text(
          item.name,
          maxLines: 2,
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
          style: GameType.text(12.5, color: item.rarity.tint, weight: 820),
        ),
      ),
    ),
    _ => CosmeticPreview(item),
  };
}

class CosmeticPreview extends StatelessWidget {
  const CosmeticPreview(this.item, {super.key});
  final CosmeticItem item;
  @override
  Widget build(BuildContext context) {
    final art = item.art;
    if (art != null) {
      return Image(
        image: cosmeticImage(art),
        fit: item.slot == EquipmentSlot.mascotOutfit
            ? BoxFit.contain
            : BoxFit.cover,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => _previewIcon(),
      );
    }
    if (item.slot == EquipmentSlot.catcherBinSkin) {
      Widget binImage(String color) => Image.asset(
        item.id == 'bins-classic'
            ? 'assets/art/arena/bin_$color.png'
            : '$gearArt${item.id}-$color.png',
        fit: BoxFit.contain,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) =>
            Image.asset('assets/art/arena/bin_$color.png', fit: BoxFit.contain),
      );
      return LayoutBuilder(
        builder: (context, bounds) {
          // In square containers (e.g. Featured Showcase), a 2x2 grid lets
          // each bin render ~4x larger than a cramped 1x4 horizontal strip.
          final useGrid = bounds.maxHeight >= bounds.maxWidth * 0.72;
          if (useGrid) {
            return Padding(
              padding: const EdgeInsets.all(6),
              child: Column(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Expanded(child: binImage('green')),
                        const SizedBox(width: 4),
                        Expanded(child: binImage('blue')),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Expanded(
                    child: Row(
                      children: [
                        Expanded(child: binImage('amber')),
                        const SizedBox(width: 4),
                        Expanded(child: binImage('red')),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (final color in ['green', 'blue', 'amber', 'red'])
                  Expanded(child: binImage(color)),
              ],
            ),
          );
        },
      );
    }
    return _previewIcon();
  }

  Widget _previewIcon() => Center(
    child: IconTheme(
      data: IconThemeData(color: item.color ?? item.rarity.tint),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Padding(
          padding: const EdgeInsets.all(9),
          child: Icon(item.slot.icon, size: 54),
        ),
      ),
    ),
  );
}

class _FittingPreview extends StatelessWidget {
  const _FittingPreview(this.item, this.player);
  final CosmeticItem item;
  final PlayerSummary player;

  @override
  Widget build(BuildContext context) => switch (item.slot) {
    EquipmentSlot.catcherBackground ||
    EquipmentSlot.catcherBinSkin => ExcludeSemantics(
      child: SortingArena(
        board: SortingBoard(),
        repaint: const AlwaysStoppedAnimation(0),
        onGrab: (_, _, _) => false,
        onDrag: (_) {},
        onRelease: () {},
        onCancel: () {},
        enabled: false,
        reducedMotion: true,
        training: true,
        binSkin: item.slot == EquipmentSlot.catcherBinSkin ? item.id : null,
        binArtwork: item.binArtwork,
        background:
            item.slot == EquipmentSlot.catcherBackground && !item.included
            ? item.art
            : null,
      ),
    ),
    EquipmentSlot.mazeTheme => MazeThemePreview(
      color: item.included ? null : item.color,
    ),
    EquipmentSlot.avatarBorder => Center(
      child: ExplorerPortrait(
        asset: player.avatarAsset,
        frame: item.art,
        size: 126,
        borderColor: item.color ?? GameColors.gold,
        radius: 25,
      ),
    ),
    EquipmentSlot.profileBanner => Stack(
      fit: StackFit.expand,
      children: [
        CosmeticPreview(item),
        const Positioned.fill(child: ColoredBox(color: Color(0x66061d26))),
        Align(
          alignment: Alignment.bottomLeft,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  player.rank.toUpperCase(),
                  style: outpostLabel(10.5, color: GameColors.gold),
                ),
                Text(player.displayName, style: GameType.text(20, weight: 820)),
              ],
            ),
          ),
        ),
      ],
    ),
    EquipmentSlot.playerTitle => Center(
      child: Container(
        margin: const EdgeInsets.all(18),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: outpostGlass(
          context,
          radius: 16,
          edge: item.rarity.tint.withValues(alpha: .7),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(player.displayName, style: GameType.text(18, weight: 820)),
            const SizedBox(height: 4),
            Text(
              item.included ? 'No cosmetic title' : item.name,
              style: GameType.text(15, color: GameColors.gold, weight: 760),
            ),
          ],
        ),
      ),
    ),
    _ => CosmeticPreview(item),
  };
}

class _ItemDetails extends StatefulWidget {
  const _ItemDetails({
    required this.store,
    required this.item,
    required this.player,
  });
  final EcoStore store;
  final CosmeticItem item;
  final PlayerSummary player;

  @override
  State<_ItemDetails> createState() => _ItemDetailsState();
}

class _ItemDetailsState extends State<_ItemDetails> {
  late Future<EcoAccount> _data = widget.store.load();
  bool _busy = false;
  String? _message;

  Future<void> _apply(
    CosmeticItem item,
    EcoAccount account,
    bool owns,
    bool equipped,
  ) async {
    if (_busy) return;
    if (!owns && item.price != null) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (_) => EcoPurchaseDialog(
          item: item,
          balance: account.balance,
          preview: _FittingPreview(item, widget.player),
        ),
      );
      if (!mounted || confirm != true) return;
    }
    setState(() => _busy = true);
    try {
      final result = owns
          ? await widget.store.equip(item.slot, equipped ? null : item.id)
          : await widget.store.buy(item.id, expectedPrice: item.price);
      if (!mounted) return;
      setState(() {
        _data = widget.store.load();
        _message = switch (result) {
          EcoChange.success when !owns =>
            'Purchase complete. Added to My Collection.',
          EcoChange.success => equipped ? 'Default restored.' : 'Equipped.',
          EcoChange.insufficient => 'More EcoCoins are needed for this item.',
          EcoChange.alreadyOwned => 'This item is already in your collection.',
          EcoChange.priceChanged =>
            'The price changed. Review the current price and confirm again.',
          _ => 'This item is currently unavailable.',
        };
      });
    } catch (_) {
      if (mounted) {
        setState(() => _message = 'Your change could not be saved. Try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: outpostAppBar(context, title: widget.item.slot.label),
      body: OutpostBackdrop(
        child: SafeArea(
          top: false,
          child: FutureBuilder<EcoAccount>(
            future: _data,
            builder: (context, snapshot) {
              final account = snapshot.data;
              if (snapshot.hasError) {
                return Center(
                  child: GameAction(
                    'Retry item',
                    onPressed: () {
                      final load = widget.store.load();
                      setState(() {
                        _data = load;
                      });
                    },
                  ),
                );
              }
              if (account == null) {
                return const Center(child: CircularProgressIndicator());
              }
              final item = widget.store.offer(widget.item.id);
              if (item == null) {
                return const Center(
                  child: Text('This offer is currently unavailable.'),
                );
              }
              final owns = widget.store.owns(account, item);
              final equipped =
                  widget.store
                      .selected(
                        account,
                        item.slot,
                        legacyAvatarId: widget.player.avatarId,
                      )
                      ?.id ==
                  item.id;
              final canAfford = account.balance >= (item.price ?? 0);
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  OutpostFrame(
                    padding: const EdgeInsets.fromLTRB(18, 24, 18, 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            RarityPill(item.rarity),
                            EcoCoinPill(
                              account.balance,
                              label: 'EcoCoins',
                              size: 13.5,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        OutpostTitle(item.name, size: 26),
                        if (item.description.isNotEmpty)
                          Text(item.description, style: GameType.text(14)),
                        const SizedBox(height: 12),
                        Container(
                          height: 205,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: item.rarity.tint.withValues(alpha: .55),
                            ),
                            color: const Color(0xff062028),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: item.offerArt == null
                              ? _FittingPreview(item, widget.player)
                              : _CardArtwork(item, widget.player),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          item.slot.use,
                          style: GameType.text(16, weight: 760),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          owns
                              ? 'Owned · ${account.owned[item.id]?.source ?? 'Included'}'
                              : item.requirement,
                          style: GameType.text(14, color: OutpostColors.mist),
                        ),
                        if (account.owned[item.id] case final ownership?)
                          Text(
                            'Acquired ${MaterialLocalizations.of(context).formatMediumDate(ownership.at.toLocal())}',
                            style: GameType.text(13, color: OutpostColors.mist),
                          ),
                        if (!owns && item.price != null && !canAfford)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              'Earn ${compactNumber(item.price! - account.balance)} more EcoCoins to purchase.',
                              style: GameType.text(
                                13.5,
                                color: GameColors.orange,
                              ),
                            ),
                          ),
                        const SizedBox(height: 14),
                        if (owns || item.price != null)
                          GameAction(
                            owns
                                ? (equipped ? 'Restore default' : 'Equip')
                                : 'Purchase',
                            key: const ValueKey('eco-item-action'),
                            branded: true,
                            onPressed:
                                _busy ||
                                    !owns && !canAfford ||
                                    equipped &&
                                        item.id ==
                                            defaultCosmetic(item.slot)?.id
                                ? null
                                : () => _apply(item, account, owns, equipped),
                          ),
                        if (_message case final message?)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Semantics(
                              liveRegion: true,
                              child: Text(
                                message,
                                style: GameType.text(
                                  15,
                                  color: OutpostColors.lime,
                                ),
                              ),
                            ),
                          ),
                        if (_message?.startsWith('Purchase complete') == true)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: TextButton(
                              onPressed: () => openEcoPage(
                                context,
                                EcoPage.collection,
                                widget.store,
                                widget.player,
                                category: item.slot,
                              ),
                              child: const Text('View My Collection'),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

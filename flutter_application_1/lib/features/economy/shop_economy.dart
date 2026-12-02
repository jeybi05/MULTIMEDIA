part of '../../main.dart';

const _economyRecordKinds = {
  'purchase': 'Shop purchase',
  'daily': 'Daily challenge',
  'bonus': 'Daily completion bonus',
  'achievement': 'Achievement reward',
  'firstClear': 'First clear',
  'star': 'New star',
  'perfect': 'Flawless clear',
  'stage': 'Stage completion',
  'level': 'Level up',
  'replay': 'Campaign replay',
  'adjustment': 'Wallet adjustment',
};

String _economyPlayerLabel(Object? id, Object? name) {
  if (name is String && name.trim().isNotEmpty) return name.trim();
  if (id is! String || id.isEmpty) return 'Player unavailable';
  return 'Player ${id.length > 8 ? id.substring(0, 8) : id}';
}

class _EconomyPlayerReference extends StatelessWidget {
  const _EconomyPlayerReference(this.id, {this.name});
  final Object? id, name;

  @override
  Widget build(BuildContext context) {
    final label = Text(
      _economyPlayerLabel(id, name),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.bodySmall,
    );
    if (id case final String value when value.isNotEmpty) {
      return Tooltip(message: 'Player ID: $value', child: label);
    }
    return label;
  }
}

const _shopCategories = {
  'catcherBinSkin': 'Waste Catcher bin skins',
  'catcherBackground': 'Waste Catcher backgrounds',
  'mazeTheme': 'Maze themes',
  'mascotOutfit': 'Mascot outfits',
  'playerAvatar': 'Player avatars',
  'avatarBorder': 'Avatar borders',
  'profileBanner': 'Profile banners',
  'playerTitle': 'Player titles',
};

class _ShopEconomyPanel extends StatefulWidget {
  const _ShopEconomyPanel({
    super.key,
    required this.client,
    required this.section,
    this.catalog = false,
  });

  final SupabaseClient client;
  final String section;
  final bool catalog;

  @override
  State<_ShopEconomyPanel> createState() => _ShopEconomyPanelState();
}

class _ShopEconomyPanelState extends State<_ShopEconomyPanel> {
  late Future<_GameJson> _data = _load();
  String _category = '';

  Future<_GameJson> _load() async {
    final catalog = widget.client
        .rpc('ecosort_eco_admin_catalog')
        .timeout(const Duration(seconds: 12));
    if (widget.catalog) return {'catalog': await catalog as List};
    final results = await Future.wait([
      widget.client
          .rpc('ecosort_eco_admin_monitor')
          .timeout(const Duration(seconds: 12)),
      catalog,
    ]);
    return {...results.first as _GameJson, 'catalog': results.last as List};
  }

  void _refresh() {
    final request = _load();
    setState(() {
      _data = request;
    });
  }

  Future<void> _edit(_GameJson offer, {bool creating = false}) async {
    final workbench =
        !creating &&
        (offer['id'] as String).startsWith('custom-') &&
        (offer['status'] == 'draft' || offer['asset_manifest'] != null);
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => workbench
          ? _CosmeticDraftWorkbench(client: widget.client, offer: offer)
          : _ShopOfferEditor(
              client: widget.client,
              offer: offer,
              creating: creating,
            ),
    );
    if (saved == true && mounted) _refresh();
  }

  Future<void> _createOffer(Iterable<_GameJson> candidates) async {
    final item = await showDialog<_GameJson>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Choose a compatible cosmetic'),
        children: [
          for (final row in candidates)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, row),
              child: Row(
                children: [
                  _ShopArtwork(client: widget.client, offer: row, size: 40),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      '${row['name']} · ${_shopCategories[row['category']]}',
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
    if (item != null && mounted) {
      await _edit(item, creating: true);
    }
  }

  @override
  Widget build(BuildContext context) => _PlayerSurface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          leading: Icon(
            widget.catalog
                ? Icons.storefront_outlined
                : Icons.account_balance_wallet_outlined,
          ),
          title: Text(
            widget.section,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          subtitle: Text(
            widget.catalog
                ? 'Manage offers for cosmetics supported by Android.'
                : 'Confirmed EcoCoins and collection activity.',
          ),
          trailing: IconButton(
            onPressed: _refresh,
            tooltip: 'Refresh economy',
            icon: const Icon(Icons.refresh),
          ),
        ),
        FutureBuilder<_GameJson>(
          future: _data,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const LinearProgressIndicator();
            }
            if (snapshot.hasError) {
              final message = switch (snapshot.error) {
                PostgrestException(code: 'PGRST202') =>
                  'Apply the Phase 18F economy migration to load this workspace.',
                _ => 'Economy data could not load. Refresh to try again.',
              };
              return Padding(
                padding: const EdgeInsets.all(16),
                child: Text(message),
              );
            }
            final data = snapshot.data!;
            return widget.catalog ? _catalog(data) : _monitor(data);
          },
        ),
      ],
    ),
  );

  Widget _catalog(_GameJson data) {
    final all = (data['catalog'] as List).map(_gameObject);
    final candidates = all.where(
      (row) =>
          row['included'] != true &&
          row['asset_manifest'] == null &&
          (row['status'] != 'published' || row['price'] == null),
    );
    final rows = all.where(
      (row) =>
          (_category.isEmpty || row['category'] == _category) &&
          (widget.section != 'Featured Items' ||
              row['status'] == 'published' && row['available'] == true),
    );
    final visible = rows.toList();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF0F7F3),
              border: Border.all(color: const Color(0xFFDAE9DF)),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 16,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FilledButton.icon(
                      onPressed: () => _edit({
                        'id': 'custom-${_adminOperationId()}',
                        'revision': 0,
                        'status': 'draft',
                        'category': 'playerAvatar',
                        'available': true,
                        'min_level': 1,
                        if (all.any((row) => row.containsKey('asset_manifest')))
                          'asset_manifest': null,
                      }),
                      icon: const Icon(Icons.add),
                      label: const Text('Create custom item'),
                    ),
                    OutlinedButton.icon(
                      onPressed: candidates.isEmpty
                          ? null
                          : () => _createOffer(candidates),
                      icon: const Icon(Icons.add),
                      label: const Text('Create offer'),
                    ),
                    Text(
                      '${visible.length} ${visible.length == 1 ? 'item' : 'items'}',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final entry in {
                      '': 'All categories',
                      ..._shopCategories,
                    }.entries)
                      ChoiceChip(
                        label: Text(entry.value),
                        avatar: entry.key == 'avatarBorder'
                            ? const Icon(Icons.filter_frames_outlined, size: 16)
                            : null,
                        selected: _category == entry.key,
                        onSelected: (_) =>
                            setState(() => _category = entry.key),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (visible.isEmpty)
            const ListTile(title: Text('No cosmetics match this view.'))
          else
            _ShopGrid(
              count: visible.length,
              cardHeight: 310,
              itemBuilder: (context, index) {
                final row = visible[index];
                return _ShopOfferCard(
                  client: widget.client,
                  offer: row,
                  onEdit: () => _edit(row),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _monitor(_GameJson data) {
    final kind = switch (widget.section) {
      'Transactions' => 'transactions',
      'Ownership' || 'Entitlements' => 'collections',
      'Equipment' => 'equipment',
      _ => 'wallets',
    };
    final rows = (data[kind] as List).map(_gameObject).toList();
    final catalog = {
      for (final row in (data['catalog'] as List).map(_gameObject))
        row['id']: row,
    };
    final playerNames = {
      for (final wallet in _contentRows(data['wallets']))
        wallet['player_id']: wallet['name'],
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: const LinearGradient(
                colors: [Color(0xFF093A33), Color(0xFF0C6252)],
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 28,
                runSpacing: 12,
                children: [
                  _ShopCoinTotal(
                    client: widget.client,
                    label: 'EcoCoins issued',
                    value: data['issued'],
                  ),
                  _ShopCoinTotal(
                    client: widget.client,
                    label: 'EcoCoins spent in the Shop',
                    value: data['spent'],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (rows.isEmpty)
            const ListTile(title: Text('No records yet.'))
          else
            _ShopGrid(
              count: rows.length,
              cardHeight: 166,
              itemBuilder: (context, index) {
                final row = rows[index];
                final offer =
                    catalog[row['item_id'] ?? row['related_id']] ??
                    catalog[row['source']];
                return _ShopRecordCard(
                  client: widget.client,
                  row: row,
                  kind: kind,
                  offer: offer,
                  playerName: playerNames[row['player_id']],
                );
              },
            ),
        ],
      ),
    );
  }
}

class _ShopGrid extends StatelessWidget {
  const _ShopGrid({
    required this.count,
    required this.cardHeight,
    required this.itemBuilder,
  });

  final int count;
  final double cardHeight;
  final IndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const gap = 14.0;
      final columns = ((constraints.maxWidth + gap) / (240 + gap))
          .floor()
          .clamp(1, 5)
          .toInt();
      final extraHeight = MediaQuery.textScalerOf(context).scale(100) - 100;
      return GridView.builder(
        primary: false,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          mainAxisExtent: cardHeight + extraHeight.clamp(0, 200),
          mainAxisSpacing: gap,
          crossAxisSpacing: gap,
        ),
        itemCount: count,
        itemBuilder: itemBuilder,
      );
    },
  );
}

class _ShopOfferCard extends StatelessWidget {
  const _ShopOfferCard({
    required this.client,
    required this.offer,
    required this.onEdit,
  });

  final SupabaseClient client;
  final _GameJson offer;
  final VoidCallback onEdit;

  static const _borderAccents = {
    'border-classic': Color(0xFFF3B750),
    'border-emerald': Color(0xFF62E6A3),
    'border-sapphire': Color(0xFF71C5FF),
    'border-amethyst': Color(0xFFD29CFF),
    'border-golden': Color(0xFFFFD565),
    'border-legendary': Color(0xFFF5E1A5),
    'border-explorer': Color(0xFF8BCBFF),
    'border-aurora': Color(0xFF83F2D3),
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final accents = switch (offer['category']) {
      'avatarBorder' => _borderAccents[offer['id']] ?? const Color(0xFF92CFAD),
      'mascotOutfit' || 'playerTitle' => const Color(0xFFF0C777),
      'playerAvatar' => const Color(0xFFD4B6FF),
      'mazeTheme' || 'catcherBackground' => const Color(0xFF83DAE6),
      _ => const Color(0xFF8ADFAD),
    };
    final (status, background, foreground) = switch (offer['status']) {
      'draft' => ('Draft', const Color(0xFFFFEFCC), const Color(0xFF694000)),
      'retired' => (
        'Retired',
        const Color(0xFFECE8F0),
        const Color(0xFF584B61),
      ),
      _ when offer['available'] == false => (
        'Unavailable',
        const Color(0xFFFCE6E1),
        const Color(0xFF842F26),
      ),
      _ => ('Published', const Color(0xFFE0F5E8), const Color(0xFF17583B)),
    };
    final name = offer['name'] as String;
    final price = offer['price'];
    return _PlayerPanelSurface(
      tint: accents,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 160,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, .25),
                  radius: .84,
                  colors: [
                    Color.alphaBlend(
                      accents.withValues(alpha: .42),
                      const Color(0xFF092E2C),
                    ),
                    const Color(0xFF072822),
                  ],
                ),
                border: Border(
                  bottom: BorderSide(color: accents.withValues(alpha: .8)),
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    top: 10,
                    child: Center(
                      child: _ShopArtwork(
                        client: client,
                        offer: offer,
                        size: 140,
                        showcase: true,
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    top: 10,
                    start: 10,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: background,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        child: Text(
                          status,
                          style: theme.labelSmall?.copyWith(
                            color: foreground,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    top: 8,
                    end: 8,
                    child: IconButton.filledTonal(
                      tooltip: 'Edit $name',
                      onPressed: onEdit,
                      style: IconButton.styleFrom(
                        backgroundColor: const Color(0xFFE7F6EF),
                        foregroundColor: const Color(0xFF123F34),
                      ),
                      icon: const Icon(Icons.edit_outlined, size: 19),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 10, 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _shopCategories[offer['category']] ??
                        offer['category'].toString(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.labelMedium,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  const Divider(height: 14),
                  Row(
                    children: [
                      if (price is int) ...[
                        _ShopArtwork(client: client, coin: true, size: 25),
                        const SizedBox(width: 6),
                      ],
                      Expanded(
                        child: Text(
                          offer['included'] == true
                              ? 'Included'
                              : price is int
                              ? '$price EcoCoins'
                              : 'No sale price',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.labelLarge?.copyWith(
                            color: const Color(0xFF126047),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShopCoinTotal extends StatelessWidget {
  const _ShopCoinTotal({
    required this.client,
    required this.label,
    required this.value,
  });

  final SupabaseClient client;
  final String label;
  final Object? value;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      _ShopArtwork(client: client, coin: true, size: 42),
      const SizedBox(width: 9),
      Flexible(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: Color(0xFFCBEAE1))),
            Text(
              value?.toString() ?? '—',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 23,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _ShopRecordCard extends StatelessWidget {
  const _ShopRecordCard({
    required this.client,
    required this.row,
    required this.kind,
    required this.offer,
    required this.playerName,
  });

  final SupabaseClient client;
  final _GameJson row;
  final String kind;
  final _GameJson? offer;
  final Object? playerName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final purchase = kind == 'transactions' && row['kind'] == 'purchase';
    final coin = kind == 'wallets' || (kind == 'transactions' && !purchase);
    final id = row['player_id'];
    final title = switch (kind) {
      'wallets' => _economyPlayerLabel(id, playerName),
      'transactions' => row['description'] ?? 'EcoCoin transaction',
      _ => offer?['name'] ?? 'Cosmetic item',
    };
    final category = switch (kind) {
      'transactions' => _economyRecordKinds[row['kind']] ?? 'Transaction',
      'wallets' => null,
      _ => _shopCategories[row['category'] ?? offer?['category']],
    };
    final amount = row['amount'] ?? row['balance'];
    final date = _adminManilaDate(
      context,
      row['recorded_at'] ?? row['acquired_at'] ?? row['equipped_at'],
    );
    final heading = Text(
      title.toString(),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: theme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
    );
    return _PlayerPanelSurface(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xFFE6F3ED),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: _ShopArtwork(client: client, offer: offer, coin: coin),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (kind == 'wallets' && id is String && id.isNotEmpty)
                        Tooltip(message: 'Player ID: $id', child: heading)
                      else
                        heading,
                      if (amount is num)
                        Text(
                          '$amount EcoCoins',
                          style: theme.labelLarge?.copyWith(color: _playerJade),
                        ),
                    ],
                  ),
                ),
                if (purchase)
                  _ShopArtwork(client: client, coin: true, size: 24),
              ],
            ),
            const Spacer(),
            if (category != null)
              Text(
                category,
                style: theme.labelMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            if (kind != 'wallets') _EconomyPlayerReference(id, name: playerName),
            if (date != null)
              Text(
                date,
                style: theme.bodySmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ),
      ),
    );
  }
}

class _ShopArtwork extends StatelessWidget {
  const _ShopArtwork({
    required this.client,
    this.offer,
    this.coin = false,
    this.size = 52,
    this.showcase = false,
  });

  final SupabaseClient client;
  final _GameJson? offer;
  final bool coin;
  final double size;
  final bool showcase;

  @override
  Widget build(BuildContext context) {
    final id = coin ? 'ecocoin' : offer?['id'];
    final placeholder = Icon(
      Icons.image_outlined,
      color: showcase ? const Color(0xFFBFE6D8) : const Color(0xFF466E60),
    );
    final asset = id is String && RegExp(r'^[a-z0-9-]+$').hasMatch(id)
        ? Image.asset(
            'assets/expedition/shop/$id.png',
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => placeholder,
          )
        : placeholder;
    final bundled = showcase && offer?['category'] == 'avatarBorder'
        ? Transform.scale(scale: 1.27, child: asset)
        : asset;
    final row = offer;
    final path = row != null && row['asset_manifest'] != null
        ? CosmeticManifest.fromCatalogRow(row)?.thumbnail?.path
        : row?['art'];
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox.square(
        dimension: size,
        child: !coin && path is String && path.isNotEmpty
            ? Image.network(
                client.storage.from('eco-shop-art').getPublicUrl(path),
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => bundled,
              )
            : bundled,
      ),
    );
  }
}

class _ShopOfferEditor extends StatefulWidget {
  const _ShopOfferEditor({
    required this.client,
    required this.offer,
    required this.creating,
  });
  final SupabaseClient client;
  final _GameJson offer;
  final bool creating;

  @override
  State<_ShopOfferEditor> createState() => _ShopOfferEditorState();
}

class _ShopOfferEditorState extends State<_ShopOfferEditor> {
  late final _draft = {...widget.offer, if (widget.creating) 'status': 'draft'};
  late final _custom = (_draft['id'] as String).startsWith('custom-');
  late final _newCustom = _custom && widget.offer['revision'] == 0;
  late final _equipment = <String, dynamic>{
    if (_draft['equipment_art'] case final Map<String, dynamic> art) ...art,
  };
  final _binUploads = <String, String>{};
  final _artErrors = <String, String>{};
  static const _cover = 'cover';
  bool _reviewed = false;
  bool _singleBin = false;
  String _binCategory = 'green';
  String get _mascotMode =>
      _equipment['mascot_mode'] as String? ??
      (_newCustom ? 'overlay' : 'sprite');
  Iterable<String> get _activeBins => _singleBin ? [_binCategory] : _bins.keys;
  bool get _binSkin => _custom && _draft['category'] == 'catcherBinSkin';
  bool get _useBinAsCover => _binSkin && _singleBin;
  String get _artRequirement {
    if (!_custom) return 'PNG, JPEG, or WebP. Up to 3 MB.';
    return switch (_draft['category']) {
      'playerAvatar' =>
        'Square portrait, at least 256 × 256. For example, a 512 × 512 PNG.',
      'avatarBorder' => 'Square transparent PNG, at least 256 × 256. Keep the center clear for the avatar.',
      'mascotOutfit' when _mascotMode == 'overlay' => 'Transparent PNG, exactly 980 × 1220. Export only the outfit layer and leave Shelly’s eyes and mouth clear.',
      'mascotOutfit' => 'Full-body mascot on a transparent PNG, at least 256 × 320. Use a portrait canvas.',
      'catcherBackground' || 'mazeTheme' || 'profileBanner' => 'PNG, JPEG, or WebP, at least 320 pixels on each side. Check the in-game crop in the preview.',
      'catcherBinSkin' =>
        'Upload a cover that shows the full set. Use PNG, JPEG, or WebP.',
      _ => 'Upload the artwork for the Shop card. Use PNG, JPEG, or WebP.',
    };
  }

  static const _bins = {
    'green': 'Biodegradable bin',
    'blue': 'Recyclable bin',
    'amber': 'Residual bin',
    'red': 'Special Waste bin',
  };
  final _form = GlobalKey<FormState>();
  String? _upload;
  String? _message;
  bool _busy = false;
  bool _choosing = false;
  bool _uploadedArtwork = false;

  @override
  void initState() {
    super.initState();
    final installed = _bins.keys.where(_equipment.containsKey).toList();
    _singleBin = installed.length == 1;
    if (_singleBin) _binCategory = installed.single;
  }

  Future<String?> _validateArt(String image, String? bin) async {
    if (!_matchesImageFormat(image)) {
      return 'Choose a PNG, JPEG, or WebP image.';
    }
    return validateShopArtwork(
      base64Decode(image.substring(image.indexOf(',') + 1)),
      png: image.startsWith('data:image/png;'),
      type: _custom ? _draft['category'] as String : null,
      binSprite: bin != null,
      mascotOverlay: _mascotMode == 'overlay',
    );
  }

  bool get _requiresArtwork {
    final original = widget.offer;
    if (widget.creating || _custom) return true;
    if (_draft['included'] == true) return original['included'] != true;
    final priced = int.tryParse(_draft['price']?.toString() ?? '') != null;
    final startsNewDraft =
        _draft['status'] == 'draft' && original['status'] != 'draft';
    final reactivatesOffer =
        _draft['status'] == 'published' &&
        (original['status'] != 'published' ||
            (_draft['available'] == true && original['available'] == false));
    return (original['price'] == null && (priced || startsNewDraft)) ||
        (priced && reactivatesOffer);
  }

  Future<void> _chooseArt([String? bin]) async {
    final field = bin ?? _cover;
    setState(() => _choosing = true);
    try {
      final image = await pickWasteImage();
      if (image == null) return;
      final error = await _validateArt(image, bin);
      if (!mounted) return;
      setState(() {
        _reviewed = false;
        if (error == null) {
          _artErrors.remove(field);
          if (bin == null) {
            _upload = image;
          } else {
            _binUploads[bin] = image;
          }
        } else {
          _artErrors[field] = error;
        }
        _message = null;
      });
    } on FormatException catch (error) {
      if (mounted) _showArtError(field, error.message);
    } on Object {
      if (mounted) {
        _showArtError(
          field,
          'This image could not be read. Re-export it as a PNG and choose it again.',
        );
      }
    } finally {
      if (mounted) setState(() => _choosing = false);
    }
  }

  void _showArtError(String field, String message) => setState(() {
    _artErrors[field] = message;
    _message = null;
    _reviewed = false;
  });

  Widget _uploadFeedback(
    String field, {
    required bool hasPending,
    required bool hasSaved,
  }) {
    final error = _artErrors[field];
    if (error == null && !hasPending && !hasSaved) {
      return const SizedBox.shrink();
    }
    final color = error == null
        ? const Color(0xFF126047)
        : const Color(0xFF9A292D);
    final label = hasPending
        ? 'Image ready. It will upload when you save.'
        : 'Saved image';
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Semantics(
        liveRegion: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (error != null)
              Text(
                error,
                style: TextStyle(color: color, fontWeight: FontWeight.w700),
              ),
            if (hasPending || hasSaved)
              Text(
                error == null ? label : 'The previous image is still selected.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ),
      ),
    );
  }

  Future<String> _uploadImage(String image) async {
    final user = widget.client.auth.currentUser?.id;
    if (user == null) throw const FormatException('Sign in again.');
    final mime = image.substring(5, image.indexOf(';'));
    final extension = mime == 'image/jpeg' ? 'jpg' : mime.split('/').last;
    final path = '$user/${_adminOperationId()}.$extension';
    await widget.client.storage
        .from('eco-shop-art')
        .uploadBinary(
          path,
          base64Decode(image.substring(image.indexOf(',') + 1)),
          fileOptions: FileOptions(contentType: mime),
        )
        .timeout(const Duration(seconds: 20));
    return path;
  }

  Future<void> _save() async {
    if (_busy || _choosing || !_form.currentState!.validate()) return;
    if (_draft['asset_manifest'] != null && _draft['status'] != 'draft') {
      setState(
        () => _message = 'Versioned artwork is available for drafts only.',
      );
      return;
    }
    final hasArtwork =
        _upload != null ||
        (widget.creating ? _uploadedArtwork : _draft['art'] != null);
    if (_requiresArtwork && !hasArtwork && !_useBinAsCover) {
      setState(
        () => _message = _artErrors[_cover] == null
            ? 'Upload a Shop image before saving this offer.'
            : 'Choose a replacement image that meets the requirements shown above.',
      );
      return;
    }
    final binSkin = _binSkin;
    if (binSkin &&
        !_activeBins.every(
          (key) => _binUploads.containsKey(key) || _equipment[key] is String,
        )) {
      setState(
        () => _message = _activeBins.any(_artErrors.containsKey)
            ? 'Replace the rejected bin image using the requirements shown above.'
            : 'Upload an image for each selected bin.',
      );
      return;
    }
    if (_custom && _draft['status'] == 'published' && !_reviewed) {
      setState(
        () => _message = 'Review the in-game preview before publishing.',
      );
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      if (!_useBinAsCover && _upload != null) {
        final image = _upload!;
        _draft['art'] = await _uploadImage(image);
        _uploadedArtwork = true;
        _upload = null;
      }
      if (binSkin) {
        for (final key in _activeBins.where(_binUploads.containsKey).toList()) {
          _equipment[key] = await _uploadImage(_binUploads[key]!);
          _binUploads.remove(key);
        }
        if (_useBinAsCover) _draft['art'] = _equipment[_binCategory];
      }
      final included = _draft['included'] == true;
      final category = CosmeticCategory.parse(_draft['category']);
      final equipment = _custom && category != null
          ? LegacyCosmeticAssets.read(
              category: category,
              bundled: false,
              art: _draft['art'],
              equipment: {
                if (category == CosmeticCategory.mazeTheme)
                  'accent': _equipment['accent'],
                if (binSkin)
                  for (final key in _activeBins) key: _equipment[key],
                if (category == CosmeticCategory.mascotOutfit)
                  'mascot_mode': _mascotMode,
              },
            )
          : null;
      if (_custom && equipment == null) {
        throw const FormatException(
          'The image slots do not match this cosmetic type.',
        );
      }
      await widget.client
          .rpc(
            _custom
                ? 'ecosort_eco_admin_custom_item'
                : 'ecosort_eco_admin_offer',
            params: {
              if (_custom)
                'item_key': (_draft['id'] as String).substring(7)
              else
                'cosmetic_id': _draft['id'],
              'expected_revision': widget.offer['revision'],
              'offer': {
                if (_custom) 'category': _draft['category'],
                if (equipment != null)
                  'equipment_art': equipment.toEquipmentArt(
                    reviewed: _reviewed,
                  ),
                'name': _draft['name'],
                'description': _draft['description'],
                'art': _draft['art'],
                'price': included
                    ? null
                    : int.tryParse(_draft['price']?.toString() ?? ''),
                'min_level': included
                    ? 1
                    : int.parse(_draft['min_level'].toString()),
                'available': included || _draft['available'] == true,
                'status': included ? 'published' : _draft['status'],
                'included': included,
              },
            },
          )
          .timeout(const Duration(seconds: 12));
      if (mounted) Navigator.pop(context, true);
    } on Exception catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _message = switch (error) {
            PostgrestException(code: '40001') =>
              'This offer was updated. Close and refresh before editing again.',
            PostgrestException(code: 'PGRST202') when _custom =>
              'Custom items require the Custom Shop Items migration.',
            PostgrestException(code: '22023', :final message) => message,
            FormatException(:final message) => message,
            _ => 'The offer could not be saved. Try again.',
          };
        });
      }
    }
  }

  Widget _text(
    String key,
    String label, {
    String? Function(String?)? validator,
    int lines = 1,
  }) => TextFormField(
    initialValue: _draft[key]?.toString() ?? '',
    enabled: !_busy,
    maxLines: lines,
    decoration: InputDecoration(labelText: label),
    onChanged: (value) {
      _draft[key] = value;
      if (key == 'price') setState(() {});
    },
    validator: validator,
  );

  Widget _previewImage({String? bin, BoxFit fit = BoxFit.contain}) {
    final pending = bin == null ? _upload : _binUploads[bin];
    final saved = bin == null ? _draft['art'] : _equipment[bin];
    if (pending != null) {
      return Image.memory(
        base64Decode(pending.substring(pending.indexOf(',') + 1)),
        fit: fit,
        alignment: Alignment.topCenter,
      );
    }
    if (saved is String) {
      return Image.network(
        widget.client.storage.from('eco-shop-art').getPublicUrl(saved),
        fit: fit,
        alignment: Alignment.topCenter,
        errorBuilder: (_, _, _) =>
            const Icon(Icons.broken_image_outlined, color: Colors.white70),
      );
    }
    if (bin != null) {
      return Image.asset('assets/expedition/games/bins/bin_$bin.png', fit: fit);
    }
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.image_outlined, color: Colors.white70),
          SizedBox(height: 6),
          Text(
            'Choose an image to preview it here',
            style: TextStyle(color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _runtimePreview() {
    final type = _draft['category'];
    final geometry =
        type == 'catcherBackground' ||
        type == 'mazeTheme' ||
        type == 'profileBanner' ||
        _binSkin;
    final content = switch (type) {
      'mascotOutfit' => Center(
        child: AspectRatio(
          aspectRatio: 980 / 1220,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (_mascotMode == 'overlay')
                Image.asset(
                  'assets/expedition/shelly.png',
                  fit: BoxFit.contain,
                ),
              if (_upload != null || _draft['art'] != null) _previewImage(),
            ],
          ),
        ),
      ),
      'avatarBorder' => Center(
        child: AspectRatio(
          aspectRatio: 1,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  'assets/expedition/shop/mika.png',
                  fit: BoxFit.cover,
                ),
                if (_upload != null || _draft['art'] != null)
                  _previewImage(fit: BoxFit.fill),
              ],
            ),
          ),
        ),
      ),
      'catcherBackground' || 'catcherBinSkin' => Stack(
        fit: StackFit.expand,
        children: [
          if (type == 'catcherBackground' &&
              (_upload != null || _draft['art'] != null))
            _previewImage(fit: BoxFit.cover)
          else
            Image.asset(
              'assets/expedition/games/catcher.jpg',
              fit: BoxFit.cover,
            ),
          const ColoredBox(color: Color(0x44061D26)),
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  for (final bin in _bins.entries)
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            height: 56,
                            child: _binSkin && _activeBins.contains(bin.key)
                                ? _previewImage(bin: bin.key)
                                : Image.asset(
                                    'assets/expedition/games/bins/bin_${bin.key}.png',
                                  ),
                          ),
                          Text(
                            bin.value.replaceFirst(' bin', ''),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              shadows: [
                                Shadow(color: Colors.black, blurRadius: 5),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
      _ => _previewImage(fit: geometry ? BoxFit.cover : BoxFit.contain),
    };
    return _PlayerPanelSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Text(
              'Placement preview',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          SizedBox(
            height: 156,
            child: ColoredBox(color: const Color(0xFF103C34), child: content),
          ),
          if (_draft['status'] == 'published')
            CheckboxListTile(
              value: _reviewed,
              onChanged: _busy
                  ? null
                  : (value) => setState(() => _reviewed = value == true),
              title: const Text('I checked the artwork and its placement'),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final included = _draft['included'] == true;
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        scrollable: true,
        title: Text(
          _newCustom ? 'Create custom item' : 'Edit ${widget.offer['name']}',
        ),
        content: SizedBox(
          width: 520,
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                if (_newCustom)
                  DropdownButtonFormField<String>(
                    initialValue: _draft['category'] as String,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Cosmetic type',
                    ),
                    items: [
                      for (final type in _shopCategories.entries)
                        DropdownMenuItem(
                          value: type.key,
                          child: Text(type.value),
                        ),
                    ],
                    onChanged: _busy || _choosing
                        ? null
                        : (value) => setState(() {
                            _draft['category'] = value;
                            _upload = null;
                            _artErrors.clear();
                            _draft['art'] = null;
                            _reviewed = false;
                            _message = null;
                          }),
                  )
                else
                  Text(
                    '${_draft['id']} · ${_shopCategories[_draft['category']]}',
                  ),
                if (_custom)
                  Text(switch (_draft['category']) {
                    'avatarBorder' => 'Use a PNG frame with a transparent center around the avatar.',
                    'mascotOutfit' => 'Use a transparent PNG for the Shelly outfit layer or full mascot sprite.',
                    'catcherBinSkin' =>
                      'Use a transparent PNG for each selected waste bin.',
                    'mazeTheme' => 'Choose the hedge accent. The uploaded image appears as artwork around the maze board.',
                    'playerTitle' => 'The display name is the title players equip. Upload an image for the Shop card.',
                    _ => 'The uploaded image is used in the Shop and when the player equips it.',
                  }),
                if (_custom && _draft['category'] == 'mascotOutfit') ...[
                  DropdownButtonFormField<String>(
                    initialValue: _mascotMode,
                    decoration: const InputDecoration(
                      labelText: 'Mascot artwork type',
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'overlay',
                        child: Text('Outfit layer on Shelly'),
                      ),
                      DropdownMenuItem(
                        value: 'sprite',
                        child: Text('Full mascot sprite'),
                      ),
                    ],
                    onChanged: _busy || _choosing
                        ? null
                        : (mode) => setState(() {
                            _equipment['mascot_mode'] = mode;
                            _upload = null;
                            _artErrors.remove(_cover);
                            _draft['art'] = null;
                            _reviewed = false;
                          }),
                  ),
                  if (_mascotMode == 'overlay')
                    TextButton.icon(
                      onPressed: () => launchUrl(
                        Uri.base.resolve('assets/assets/expedition/shelly.png'),
                      ),
                      icon: const Icon(Icons.open_in_new),
                      label: const Text('Open Shelly alignment template'),
                    ),
                ],
                if (_binSkin) ...[
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: false, label: Text('Full bin set')),
                      ButtonSegment(
                        value: true,
                        label: Text('Single bin skin'),
                      ),
                    ],
                    selected: {_singleBin},
                    onSelectionChanged: _busy || _choosing
                        ? null
                        : (values) => setState(() {
                            _singleBin = values.single;
                            _reviewed = false;
                          }),
                  ),
                  if (_singleBin)
                    DropdownButtonFormField<String>(
                      initialValue: _binCategory,
                      decoration: const InputDecoration(
                        labelText: 'Waste category',
                      ),
                      items: [
                        for (final bin in _bins.entries)
                          DropdownMenuItem(
                            value: bin.key,
                            child: Text(bin.value),
                          ),
                      ],
                      onChanged: _busy || _choosing
                          ? null
                          : (category) => setState(() {
                              _binCategory = category!;
                              _reviewed = false;
                            }),
                    ),
                ],
                if (_custom && _draft['category'] == 'mazeTheme')
                  TextFormField(
                    initialValue:
                        (_equipment['accent'] ??= '#507659') as String,
                    enabled: !_busy,
                    decoration: const InputDecoration(
                      labelText: 'Hedge accent',
                      helperText: 'Use a six-digit hex color such as #507659.',
                    ),
                    onChanged: (value) => setState(() {
                      _equipment['accent'] = value.trim();
                      _reviewed = false;
                    }),
                    validator: (value) =>
                        RegExp(r'^#[0-9a-fA-F]{6}$')
                            .hasMatch(value?.trim() ?? '')
                        ? null
                        : 'Enter a color such as #507659.',
                  ),
                _text(
                  'name',
                  'Display name',
                  validator: (value) =>
                      value == null ||
                          value.trim().isEmpty ||
                          value.length > 120
                      ? 'Enter a name up to 120 characters.'
                      : null,
                ),
                _text(
                  'description',
                  'Shop description',
                  lines: 3,
                  validator: (value) => (value?.length ?? 0) > 1500
                      ? 'Use up to 1,500 characters.'
                      : null,
                ),
                if (!included) ...[
                  _text(
                    'price',
                    _custom
                        ? 'EcoCoins price'
                        : 'EcoCoins price (blank for reward only)',
                    validator: (text) {
                      if (!_custom && (text == null || text.trim().isEmpty)) {
                        return null;
                      }
                      final value = int.tryParse(text?.trim() ?? '');
                      return value == null || value < 1 || value > 100000
                          ? 'Enter 1 to 100,000 EcoCoins.'
                          : null;
                    },
                  ),
                  _text(
                    'min_level',
                    'Minimum campaign player level',
                    validator: (text) {
                      final value = int.tryParse(text ?? '');
                      return value == null || value < 1 || value > 100
                          ? 'Enter a level from 1 to 100.'
                          : null;
                    },
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: _draft['status'] as String,
                    decoration: const InputDecoration(
                      labelText: 'Publication status',
                    ),
                    onChanged: _busy
                        ? null
                        : (value) => setState(() {
                            _draft['status'] = value;
                            _reviewed = false;
                          }),
                    items: const [
                      DropdownMenuItem(value: 'draft', child: Text('Draft')),
                      DropdownMenuItem(
                        value: 'published',
                        child: Text('Published'),
                      ),
                      DropdownMenuItem(
                        value: 'retired',
                        child: Text('Retired'),
                      ),
                    ],
                  ),
                  SwitchListTile(
                    title: const Text('Available'),
                    value: _draft['available'] == true,
                    onChanged: _busy
                        ? null
                        : (value) =>
                              setState(() => _draft['available'] = value),
                  ),
                ],
                if (!_custom)
                  CheckboxListTile(
                    title: const Text('Include for all players'),
                    subtitle: const Text(
                      'Once saved, included items remain available to every player.',
                    ),
                    value: included,
                    onChanged: _busy || widget.offer['included'] == true
                        ? null
                        : (value) => setState(
                            () => _draft['included'] = value ?? false,
                          ),
                  ),
                if (_binSkin) ...[
                  Text(
                    _useBinAsCover
                        ? 'Choose one transparent PNG, at least 160 × 160. This image will also be the Shop cover.'
                        : 'Each bin needs a transparent PNG, at least 160 × 160. Match the artwork to its waste category.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  for (final bin in _bins.entries.where(
                    (bin) => _activeBins.contains(bin.key),
                  )) ...[
                    Row(
                      children: [
                        if (_binUploads[bin.key] case final image?)
                          Image.memory(
                            base64Decode(
                              image.substring(image.indexOf(',') + 1),
                            ),
                            width: 44,
                            height: 44,
                            fit: BoxFit.contain,
                          )
                        else if (_equipment[bin.key] case final String path)
                          Image.network(
                            widget.client.storage
                                .from('eco-shop-art')
                                .getPublicUrl(path),
                            width: 44,
                            height: 44,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) =>
                                const Icon(Icons.image_outlined),
                          )
                        else
                          const SizedBox(
                            width: 44,
                            child: Icon(Icons.image_outlined),
                          ),
                        const SizedBox(width: 10),
                        Flexible(
                          child: OutlinedButton.icon(
                            onPressed: _busy || _choosing
                                ? null
                                : () => _chooseArt(bin.key),
                            icon: const Icon(Icons.upload_outlined),
                            label: Text(bin.value),
                          ),
                        ),
                      ],
                    ),
                    _uploadFeedback(
                      bin.key,
                      hasPending: _binUploads.containsKey(bin.key),
                      hasSaved: _equipment[bin.key] is String,
                    ),
                  ],
                ],
                if (!_useBinAsCover)
                  Row(
                    children: [
                      if (_upload case final image?)
                        Image.memory(
                          base64Decode(image.substring(image.indexOf(',') + 1)),
                          width: 80,
                          height: 80,
                          fit: BoxFit.contain,
                        )
                      else
                        _ShopArtwork(
                          client: widget.client,
                          offer: _draft,
                          size: 80,
                        ),
                      const SizedBox(width: 12),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _requiresArtwork
                                  ? 'Shop image (required)'
                                  : 'Shop image',
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _artRequirement,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            if (_custom)
                              Text(
                                'Up to 3 MB and 4096 pixels per side.',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                if (!_useBinAsCover)
                  Wrap(
                    spacing: 12,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _busy || _choosing ? null : _chooseArt,
                        icon: const Icon(Icons.upload_outlined),
                        label: const Text('Upload Shop image'),
                      ),
                      if (_upload != null)
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => setState(() {
                                  _upload = null;
                                  _artErrors.remove(_cover);
                                  _reviewed = false;
                                  _message = null;
                                }),
                          child: const Text('Discard selected image'),
                        ),
                    ],
                  ),
                if (!_useBinAsCover)
                  _uploadFeedback(
                    _cover,
                    hasPending: _upload != null,
                    hasSaved: _draft['art'] != null,
                  ),
                if (_choosing)
                  Semantics(
                    liveRegion: true,
                    child: const Text(
                      'Waiting for the image or checking the selected file…',
                    ),
                  ),
                if (_custom) _runtimePreview(),
                if (_message case final message?) Text(message),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: _busy || _choosing ? null : _save,
            child: Text(_busy ? 'Saving…' : 'Save offer'),
          ),
        ],
      ),
    );
  }
}

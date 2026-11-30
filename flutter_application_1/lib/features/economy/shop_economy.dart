part of '../../main.dart';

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
    final result = await widget.client
        .rpc(
          widget.catalog
              ? 'ecosort_eco_admin_catalog'
              : 'ecosort_eco_admin_monitor',
        )
        .timeout(const Duration(seconds: 12));
    return widget.catalog ? {'catalog': result as List} : result as _GameJson;
  }

  void _refresh() {
    final request = _load();
    setState(() {
      _data = request;
    });
  }

  Future<void> _edit(_GameJson offer) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _ShopOfferEditor(client: widget.client, offer: offer),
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
              child: Text(
                '${row['name']} · ${_shopCategories[row['category']]}',
              ),
            ),
        ],
      ),
    );
    if (item != null && mounted) {
      await _edit({...item, 'status': 'draft'});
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
        if (widget.section == 'Reward Rules')
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Validated campaign rewards award 50 per first clear, 20 per new star, 30 per first flawless clear, 250 per stage, and 100 per player level. Replays award 10 up to 50 per Manila day.',
            ),
          )
        else
          FutureBuilder<_GameJson>(
            future: _data,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const LinearProgressIndicator();
              }
              if (snapshot.hasError) {
                final message = switch (snapshot.error) {
                  PostgrestException(code: 'PGRST202') => 'Apply the Phase 18F economy migration to load this workspace.',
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
          (row['status'] != 'published' || row['price'] == null),
    );
    final rows = all.where(
      (row) =>
          (_category.isEmpty || row['category'] == _category) &&
          (widget.section != 'Featured Items' ||
              row['status'] == 'published' && row['available'] == true),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: FilledButton.icon(
            onPressed: candidates.isEmpty
                ? null
                : () => _createOffer(candidates),
            icon: const Icon(Icons.add),
            label: const Text('Create offer'),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: DropdownButton<String>(
            value: _category,
            onChanged: (value) => setState(() => _category = value ?? ''),
            items: [
              const DropdownMenuItem(value: '', child: Text('All categories')),
              for (final category in _shopCategories.entries)
                DropdownMenuItem(
                  value: category.key,
                  child: Text(category.value),
                ),
            ],
          ),
        ),
        if (rows.isEmpty)
          const ListTile(title: Text('No cosmetics match this view.')),
        for (final row in rows)
          ListTile(
            title: Text(row['name'] as String),
            subtitle: Text(
              [
                _shopCategories[row['category']] ?? row['category'].toString(),
                row['status'].toString(),
                if (row['included'] == true)
                  'Included'
                else if (row['price'] case final int price)
                  '$price EcoCoins'
                else
                  'No sale price',
                if (row['available'] == false) 'Unavailable',
              ].join(' · '),
            ),
            trailing: IconButton(
              tooltip: 'Edit ${row['name']}',
              onPressed: () => _edit(row),
              icon: const Icon(Icons.edit_outlined),
            ),
          ),
      ],
    );
  }

  Widget _monitor(_GameJson data) {
    final kind = switch (widget.section) {
      'Transactions' => 'transactions',
      'Ownership' || 'Entitlements' => 'collections',
      'Equipment' => 'equipment',
      _ => 'wallets',
    };
    final rows = (data[kind] as List).map(_gameObject);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          title: Text(
            '${data['issued']} EcoCoins issued · ${data['spent']} spent in the Shop',
          ),
          subtitle: const Text('Showing up to 200 records for this view.'),
        ),
        if (rows.isEmpty) const ListTile(title: Text('No records yet.')),
        for (final row in rows)
          ListTile(
            title: Text(switch (kind) {
              'wallets' =>
                '${row['name'] ?? row['player_id']} · ${row['balance']} EcoCoins',
              'transactions' =>
                '${row['amount']} EcoCoins · ${row['description']}',
              _ => row['item_id'].toString(),
            }),
            subtitle: Text(
              [
                row['player_id'].toString(),
                if (row['kind'] != null) row['kind'].toString(),
                if (row['category'] != null) row['category'].toString(),
                if (row['source'] != null) row['source'].toString(),
                if (row['recorded_at'] ?? row['acquired_at']
                    case final String date)
                  DateTime.tryParse(date)
                          ?.toLocal()
                          .toString()
                          .split('.')
                          .first ??
                      date,
              ].join(' · '),
            ),
          ),
      ],
    );
  }
}

class _ShopOfferEditor extends StatefulWidget {
  const _ShopOfferEditor({required this.client, required this.offer});
  final SupabaseClient client;
  final _GameJson offer;

  @override
  State<_ShopOfferEditor> createState() => _ShopOfferEditorState();
}

class _ShopOfferEditorState extends State<_ShopOfferEditor> {
  late final _draft = {...widget.offer};
  final _form = GlobalKey<FormState>();
  String? _upload;
  String? _message;
  bool _busy = false;

  Future<void> _chooseArt() async {
    try {
      final image = await pickWasteImage();
      if (image == null) return;
      final valid = await _verifyWasteImage(image);
      if (!mounted) return;
      setState(() {
        if (valid) _upload = image;
        _message = valid
            ? 'Artwork selected.'
            : 'Choose a PNG, JPEG, or WebP image up to 3 MB.';
      });
    } on Exception {
      if (mounted) setState(() => _message = 'Artwork could not be selected.');
    }
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      if (_upload case final String image) {
        final user = widget.client.auth.currentUser!.id;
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
        _draft['art'] = path;
        _upload = null;
      }
      final included = _draft['included'] == true;
      await widget.client
          .rpc(
            'ecosort_eco_admin_offer',
            params: {
              'cosmetic_id': _draft['id'],
              'expected_revision': widget.offer['revision'],
              'offer': {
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
          _message = error is PostgrestException && error.code == '40001'
              ? 'This offer was updated. Close and refresh before editing again.'
              : 'The offer could not be saved. Refresh before retrying.';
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
    onChanged: (value) => _draft[key] = value,
    validator: validator,
  );

  @override
  Widget build(BuildContext context) {
    final included = _draft['included'] == true;
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        scrollable: true,
        title: Text('Edit ${widget.offer['name']}'),
        content: SizedBox(
          width: 520,
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                Text(
                  '${_draft['id']} · ${_shopCategories[_draft['category']]}',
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
                    'EcoCoins price (blank for reward only)',
                    validator: (text) {
                      if (text == null || text.trim().isEmpty) return null;
                      final value = int.tryParse(text);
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
                        : (value) => _draft['status'] = value,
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
                CheckboxListTile(
                  title: const Text('Include for all players'),
                  subtitle: const Text(
                    'Once saved, included items remain available to every player.',
                  ),
                  value: included,
                  onChanged: _busy || widget.offer['included'] == true
                      ? null
                      : (value) =>
                            setState(() => _draft['included'] = value ?? false),
                ),
                Wrap(
                  spacing: 12,
                  children: [
                    OutlinedButton(
                      onPressed: _busy ? null : _chooseArt,
                      child: const Text('Upload shop artwork'),
                    ),
                    if (_draft['art'] != null || _upload != null)
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => setState(() {
                                _draft['art'] = null;
                                _upload = null;
                              }),
                        child: const Text('Use bundled artwork'),
                      ),
                  ],
                ),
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
            onPressed: _busy ? null : _save,
            child: Text(_busy ? 'Saving…' : 'Save offer'),
          ),
        ],
      ),
    );
  }
}

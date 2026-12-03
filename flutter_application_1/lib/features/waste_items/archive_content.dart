part of '../../main.dart';

enum _ArchiveKind {
  specimen('Specimen education', 'specimens', Icons.eco_outlined),
  classification('Classification Guide', 'classifications', Icons.recycling),
  article('Learning Articles', 'articles', Icons.article_outlined);

  const _ArchiveKind(this.label, this.feedKey, this.icon);
  final String label;
  final String feedKey;
  final IconData icon;
}

Future<_GameJson?> _loadArchiveContent(
  SupabaseClient? client,
  _ArchiveKind kind,
) async {
  if (client == null) return null;
  try {
    final result = await client
        .rpc('ecosort_archive_content')
        .timeout(const Duration(seconds: 10));
    if (result is! _GameJson || result[kind.feedKey] is! _GameJson) {
      throw const FormatException('Invalid Eco Archive content feed.');
    }
    return _gameObject(result[kind.feedKey]);
  } on PostgrestException catch (error) {
    if (error.code == 'PGRST202') return null;
    rethrow;
  }
}

class _ArchiveContentPanel extends StatefulWidget {
  const _ArchiveContentPanel({
    super.key,
    required this.client,
    required this.kind,
    this.items = const [],
    this.onPreview,
  });

  final SupabaseClient? client;
  final _ArchiveKind kind;
  final List<_WasteItem> items;
  final ValueChanged<_WasteItem>? onPreview;

  @override
  State<_ArchiveContentPanel> createState() => _ArchiveContentPanelState();
}

class _ArchiveContentPanelState extends State<_ArchiveContentPanel> {
  late Future<_GameJson?> _feed = _load();

  Future<_GameJson?> _load() => _loadArchiveContent(widget.client, widget.kind);

  void _refresh() {
    final feed = _load();
    setState(() {
      _feed = feed;
    });
  }

  Future<void> _edit(String? id, String title, _GameJson values) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _ArchiveContentEditor(
        client: widget.client!,
        kind: widget.kind,
        id: id,
        title: title,
        values: values,
      ),
    );
    if (saved != true || !mounted) return;
    _refresh();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Eco Archive content published.')),
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<_GameJson?>(
    future: _feed,
    builder: (context, snapshot) {
      final kind = widget.kind;
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const LinearProgressIndicator();
      }
      if (!snapshot.hasError &&
          !snapshot.hasData &&
          kind == _ArchiveKind.specimen) {
        return _ArchiveGuidanceList(
          client: widget.client,
          items: widget.items,
          onPreview: widget.onPreview!,
        );
      }
      final feed = snapshot.data;
      return _PlayerSurface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              leading: Icon(kind.icon, color: _adminRailSelected),
              title: Text(
                kind.label,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              subtitle: const Text(
                'Published changes appear in the mobile Eco Archive.',
              ),
              trailing: widget.client == null
                  ? null
                  : IconButton(
                      tooltip: 'Refresh Eco Archive content',
                      onPressed: _refresh,
                      icon: const Icon(Icons.refresh),
                    ),
            ),
            if (feed == null)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  snapshot.hasError
                      ? 'Eco Archive content could not load. Try refreshing.'
                      : 'Connect Supabase and apply the Eco Archive content migration to publish here.',
                ),
              )
            else ...[
              const Divider(height: 1),
              if (kind == _ArchiveKind.specimen)
                _ArchiveSpecimenGrid(
                  children: [
                    for (final item in widget.items)
                      Builder(
                        builder: (context) {
                          final published = _gameObject(feed[item.id]);
                          final values = <String, Object?>{
                            'guidance': item.text('guidance'),
                            ...published,
                          };
                          final artwork =
                              published['image'] as String? ??
                              item.text('image');
                          return _ArchiveSpecimenTile(
                            artwork: artwork,
                            name: item.name,
                            category: item.category,
                            onTap: () => widget.onPreview?.call(
                              _WasteItem({
                                ...item.values,
                                ...values,
                                if (published['sources']
                                    case final String sources)
                                  'reference': sources,
                              }),
                            ),
                            trailing: IconButton(
                              tooltip:
                                  'Edit educational content for ${item.name}',
                              onPressed: () => _edit(item.id, item.name, {
                                '_bundledImage': item.text('image'),
                                ...values,
                              }),
                              icon: const Icon(Icons.edit_outlined),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              if (kind == _ArchiveKind.classification)
                for (final category in _wasteCategories.entries)
                  _entry(
                    category.key,
                    category.value,
                    _gameObject(feed[category.key]),
                  ),
              if (kind == _ArchiveKind.article) ...[
                if (feed.isEmpty)
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Text(
                      'No learning articles have been published yet.',
                    ),
                  ),
                for (final id in feed.keys.toList()..sort())
                  _entry(
                    id,
                    _gameObject(feed[id])['title'] as String? ?? id,
                    _gameObject(feed[id]),
                  ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.icon(
                      onPressed: () => _edit(null, 'New learning article', {}),
                      icon: const Icon(Icons.add),
                      label: const Text('Add article'),
                    ),
                  ),
                ),
              ],
            ],
          ],
        ),
      );
    },
  );

  Widget _entry(String id, String title, _GameJson values) => ListTile(
    title: Text(title),
    subtitle: Text(values['revision'] == null ? 'Bundled guide' : 'Published'),
    trailing: IconButton(
      tooltip: 'Edit $title',
      onPressed: () => _edit(id, title, values),
      icon: const Icon(Icons.edit_outlined),
    ),
  );
}

class _ArchiveContentEditor extends StatefulWidget {
  const _ArchiveContentEditor({
    required this.client,
    required this.kind,
    required this.id,
    required this.title,
    required this.values,
  });
  final SupabaseClient client;
  final _ArchiveKind kind;
  final String? id;
  final String title;
  final _GameJson values;

  @override
  State<_ArchiveContentEditor> createState() => _ArchiveContentEditorState();
}

class _ArchiveContentEditorState extends State<_ArchiveContentEditor> {
  final _form = GlobalKey<FormState>();
  late final _fields = switch (widget.kind) {
    _ArchiveKind.specimen => {
      'description': 'Specimen description',
      'image': 'Image URL (HTTPS)',
      'guidance': 'Disposal instructions',
      'safety': 'Safety reminders',
      'sources': 'Educational sources',
    },
    _ArchiveKind.classification => {
      'description': 'Classification description',
      'examples': 'Examples that belong (one per line)',
      'nonexamples': 'Examples that belong elsewhere (one per line)',
      'preparation': 'Handling and preparation',
      'guidance': 'Disposal instructions',
      'safety': 'Safety reminders',
      'sources': 'Educational sources',
    },
    _ArchiveKind.article => {
      'title': 'Article title',
      'body': 'Article body',
      'sources': 'Educational sources',
    },
  };
  late final _controllers = {
    for (final key in _fields.keys)
      key: TextEditingController(text: widget.values[key] as String?),
  };
  // Retain the ID if a request times out and the administrator retries.
  late final _id =
      widget.id ?? 'article-${DateTime.now().microsecondsSinceEpoch}';
  bool _saving = false;
  String? _error;
  bool _preparing = false;
  _EducationArtwork? _specimenArtwork;
  Uint8List? _original;
  ProcessedCosmeticImage? _art;
  ProcessedCosmeticImage? _thumb;
  String? _artPath;
  String? _thumbPath;
  double _zoom = 1, _focusX = .5, _focusY = .5;
  bool get _category => widget.kind == _ArchiveKind.classification;
  bool get _dirty =>
      _specimenArtwork != null ||
      (_category &&
          (_original != null ||
              _controllers.entries.any(
                (entry) => entry.value.text != (widget.values[entry.key] ?? ''),
              )));

  Future<void> _pickCategoryImage() async {
    try {
      final image = await pickWasteImage(maxBytes: cosmeticSourceLimit);
      if (mounted && image != null) {
        await _prepareCategoryImage(base64Decode(image.split(',').last));
      }
    } on Exception {
      if (mounted) {
        setState(
          () => _error = 'Choose a still PNG, JPEG, or WebP up to 8 MB.',
        );
      }
    }
  }

  Future<void> _prepareCategoryImage(
    Uint8List bytes, {
    bool isolate = false,
  }) async {
    if (_preparing || _saving) return;
    setState(() {
      _preparing = true;
      _error = null;
    });
    try {
      inspectCosmeticSource(bytes);
      Uint8List? cutout;
      if (isolate) {
        cutout = await showDialog<Uint8List>(
          context: context,
          builder: (_) => WasteSpriteWorkbench(
            photo: bytes,
            info: inspectCosmeticSource(bytes),
            database: widget.client,
          ),
        );
        if (!mounted || cutout == null) return;
      }
      final source = cutout ?? bytes;
      final focus = Offset(_focusX, _focusY);
      final artwork = await processCosmeticImage(
        source,
        CosmeticMode.banner,
        educationalScene: true,
        cropRatio: cutout == null ? 2 : null,
        focus: focus,
        zoom: _zoom,
      );
      final thumb = await processCosmeticImage(
        source,
        CosmeticMode.banner,
        educationalScene: true,
        thumbnail: true,
        cropRatio: cutout == null ? 1 : null,
        focus: focus,
        zoom: _zoom,
      );
      if (!mounted) return;
      setState(() {
        _original = bytes;
        _art = artwork;
        _thumb = thumb;
        _artPath = _thumbPath = null;
      });
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on Exception {
      if (mounted) {
        setState(() => _error = 'Artwork could not be prepared. Try again.');
      }
    } finally {
      if (mounted) setState(() => _preparing = false);
    }
  }

  Future<void> _cancel() async {
    if (_dirty) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Discard unsaved changes?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Keep editing'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Discard'),
            ),
          ],
        ),
      );
      if (discard != true || !mounted) return;
    }
    Navigator.of(context).pop();
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _publish() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (_art case final artwork?) {
        _artPath ??= await _uploadEducationArtwork(widget.client, artwork);
        _thumbPath ??= await _uploadEducationArtwork(widget.client, _thumb!);
      }
      final specimenUrl = await _specimenArtwork?.upload(widget.client);
      if (!mounted) return;
      await widget.client
          .rpc(
            'ecosort_archive_publish_content',
            params: {
              'entry_kind': widget.kind.name,
              'entry_id': _id,
              'entry_content': {
                if (_category)
                  for (final key in ['artwork', 'thumbnail'])
                    if (widget.values[key] case final String path) key: path,
                if (_artPath != null && _thumbPath != null) ...{
                  'artwork': _artPath,
                  'thumbnail': _thumbPath,
                },
                for (final entry in _controllers.entries)
                  if (entry.value.text.trim().isNotEmpty)
                    if (entry.key != 'preparation' ||
                        entry.value.text.trim() !=
                            widget.values['_bundledPreparation'])
                      entry.key: entry.value.text.trim(),
                'image': ?specimenUrl,
              },
              'expected_revision': widget.values['revision'],
            },
          )
          .timeout(const Duration(seconds: 10));
      if (mounted) Navigator.of(context).pop(true);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error is PostgrestException && error.code == '40001'
            ? 'This entry changed. Close, refresh, and reopen it.'
            : error is PostgrestException && error.code == '22023' && _category
            ? 'The server rejected a category field or artwork reference. The category artwork migration must be applied before publishing new artwork.'
            : 'Publication could not be confirmed. Check your connection and retry.';
      });
    }
  }

  Widget _artworkEditor() {
    final current = _categoryArtworkUrl(
      widget.client,
      widget.values['artwork'],
    );
    final fallback = _categoryBundledArt(_id);
    Widget preview(String label, Widget image, double ratio) => Column(
      spacing: 6,
      children: [
        Text(label),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: AspectRatio(aspectRatio: ratio, child: image),
        ),
      ],
    );
    Widget published() => current == null
        ? Image.asset(fallback, fit: BoxFit.cover)
        : Image.network(
            current,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Image.asset(fallback, fit: BoxFit.cover),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        const Text('Educational artwork'),
        const Text(
          'Category illustrations appear in learning screens. Gameplay bins keep their own artwork.',
        ),
        preview('Published artwork', published(), 2),
        if (_original case final original?) ...[
          preview(
            'Original image',
            Image.memory(original, fit: BoxFit.contain),
            2,
          ),
          preview(
            'Eco Archive and Learning Guide',
            Image.memory(_art!.bytes, fit: BoxFit.cover),
            2,
          ),
          Center(
            child: SizedBox(
              width: 110,
              child: preview(
                'Admin thumbnail',
                Image.memory(_thumb!.bytes, fit: BoxFit.contain),
                1,
              ),
            ),
          ),
          if (!_saving && !_preparing) ...[
            Text('Zoom ${_zoom.toStringAsFixed(1)}×'),
            Slider(
              value: _zoom,
              min: 1,
              max: 3,
              onChanged: (value) => setState(() => _zoom = value),
              onChangeEnd: (_) => _prepareCategoryImage(original),
            ),
            const Text('Horizontal focus'),
            Slider(
              value: _focusX,
              onChanged: (value) => setState(() => _focusX = value),
              onChangeEnd: (_) => _prepareCategoryImage(original),
            ),
            const Text('Vertical focus'),
            Slider(
              value: _focusY,
              onChanged: (value) => setState(() => _focusY = value),
              onChangeEnd: (_) => _prepareCategoryImage(original),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                TextButton(
                  onPressed: () =>
                      _prepareCategoryImage(original, isolate: true),
                  child: const Text('Isolate object'),
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _zoom = 1;
                      _focusX = _focusY = .5;
                    });
                    _prepareCategoryImage(original);
                  },
                  child: const Text('Reset adjustments'),
                ),
                TextButton(
                  onPressed: () => setState(() {
                    _original = null;
                    _art = _thumb = null;
                    _artPath = _thumbPath = null;
                    _zoom = 1;
                    _focusX = _focusY = .5;
                  }),
                  child: const Text('Keep published artwork'),
                ),
              ],
            ),
          ],
        ],
        if (_preparing || _saving)
          LinearProgressIndicator(
            semanticsLabel: _preparing
                ? 'Preparing artwork'
                : 'Publishing guidance',
          ),
        OutlinedButton.icon(
          onPressed: _preparing || _saving ? null : _pickCategoryImage,
          icon: const Icon(Icons.upload_outlined),
          label: Text(_original == null ? 'Upload artwork' : 'Replace image'),
        ),
        if (!_preparing && !_saving)
          cosmeticDropTarget(
            maxBytes: cosmeticSourceLimit,
            onDrop: (bytes) => unawaited(_prepareCategoryImage(bytes)),
            onError: (message) => setState(() => _error = message),
          ),
      ],
    );
  }

  Widget _field(String key, String label) {
    final limit = switch (key) {
      'body' => 12000,
      'title' => 160,
      _ => 2000,
    };
    final singleLine = key == 'title' || key == 'image';
    final required =
        key == 'title' ||
        key == 'body' ||
        (key == 'guidance' && widget.kind == _ArchiveKind.specimen);
    return TextFormField(
      controller: _controllers[key],
      onChanged: (_) {
        if (_category) setState(() {});
      },
      enabled: !_saving,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      minLines: singleLine ? 1 : 2,
      maxLines: singleLine ? 1 : 6,
      validator: (input) {
        final value = input?.trim() ?? '';
        if (required && value.isEmpty) return 'Enter $label'.trim();
        if (value.runes.length > limit) return 'Use up to $limit characters.';
        if (key == 'image' &&
            value.isNotEmpty &&
            !RegExp(r'^https://[a-zA-Z0-9.-]+(:[0-9]+)?/[^\s]+$')
                .hasMatch(value)) {
          return 'Enter an HTTPS URL that points to an image.';
        }
        return null;
      },
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving && !_preparing && !_dirty,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop && !_saving && !_preparing) unawaited(_cancel());
    },
    child: AlertDialog(
      scrollable: true,
      title: Text(widget.title),
      content: SizedBox(
        width: 550,
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              if (widget.kind != _ArchiveKind.article)
                const Text(
                  'Blank optional fields use the content bundled with the app.',
                ),
              for (final field in _fields.entries)
                if (field.key == 'image') ...[
                  _EducationArtworkField(
                    client: widget.client,
                    role: _EducationArtworkRole.specimen,
                    current: _controllers['image']!.text.trim().isNotEmpty
                        ? _controllers['image']!.text.trim()
                        : widget.values['_bundledImage'] as String? ?? '',
                    staged: _specimenArtwork,
                    enabled: !_saving,
                    onChange: (image) =>
                        setState(() => _specimenArtwork = image),
                  ),
                  if (_specimenArtwork == null) _field(field.key, field.value),
                ] else
                  _field(field.key, field.value),
              if (_category) _artworkEditor(),
              if (_error case final message?)
                Text(
                  message,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving || _preparing ? null : _cancel,
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving || _preparing ? null : _publish,
          child: Text(_saving ? 'Publishing…' : 'Publish to Eco Archive'),
        ),
      ],
    ),
  );
}

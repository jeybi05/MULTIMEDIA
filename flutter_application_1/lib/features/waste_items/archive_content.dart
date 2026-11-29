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
                              onPressed: () =>
                                  _edit(item.id, item.name, values),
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
      await widget.client
          .rpc(
            'ecosort_archive_publish_content',
            params: {
              'entry_kind': widget.kind.name,
              'entry_id': _id,
              'entry_content': {
                for (final entry in _controllers.entries)
                  if (entry.value.text.trim().isNotEmpty)
                    entry.key: entry.value.text.trim(),
              },
              'expected_revision': widget.values['revision'],
            },
          )
          .timeout(const Duration(seconds: 10));
      if (mounted) Navigator.of(context).pop(true);
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error is PostgrestException && error.code == '40001'
            ? 'This entry changed. Close, refresh, and reopen it.'
            : 'Publication could not be confirmed. Refresh before retrying.';
      });
    }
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
    canPop: !_saving,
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
                _field(field.key, field.value),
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
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _publish,
          child: Text(_saving ? 'Publishing…' : 'Publish to Eco Archive'),
        ),
      ],
    ),
  );
}

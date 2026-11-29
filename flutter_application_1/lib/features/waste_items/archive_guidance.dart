part of '../../main.dart';

class _ArchiveSpecimenGrid extends StatelessWidget {
  const _ArchiveSpecimenGrid({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(12),
    child: _AdminBalancedGrid(
      desktopColumns: 3,
      desktopWidth: 1050,
      tabletWidth: 640,
      gap: 9,
      children: children,
    ),
  );
}

class _ArchiveSpecimenTile extends StatelessWidget {
  const _ArchiveSpecimenTile({
    required this.name,
    required this.category,
    required this.artwork,
    required this.onTap,
    this.trailing,
  });
  final String name, category, artwork;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => _AdminSurface(
    child: ListTile(
      contentPadding: const EdgeInsets.fromLTRB(10, 3, 6, 3),
      leading: _WasteThumbnail(path: artwork),
      title: Text(name, style: Theme.of(context).textTheme.titleSmall),
      subtitle: Text(category, style: Theme.of(context).textTheme.bodySmall),
      onTap: onTap,
      trailing: trailing,
    ),
  );
}

class _ArchiveGuidanceList extends StatefulWidget {
  const _ArchiveGuidanceList({
    required this.client,
    required this.items,
    required this.onPreview,
  });

  final SupabaseClient? client;
  final List<_WasteItem> items;
  final ValueChanged<_WasteItem> onPreview;

  @override
  State<_ArchiveGuidanceList> createState() => _ArchiveGuidanceListState();
}

class _ArchiveGuidanceListState extends State<_ArchiveGuidanceList> {
  late Future<_GameJson> _feed = _load();

  Future<_GameJson> _load() async {
    final client = widget.client;
    if (client == null) return {};
    final result = await client
        .rpc('ecosort_archive_guidance')
        .timeout(const Duration(seconds: 10));
    if (result is! _GameJson) {
      throw const FormatException('Invalid Archive guidance feed.');
    }
    return result;
  }

  void _refresh() {
    final nextFeed = _load();
    setState(() {
      _feed = nextFeed;
    });
  }

  Future<void> _edit(_WasteItem item, _GameJson published) async {
    final result = await showDialog<String>(
      context: context,
      builder: (_) => _ArchiveGuidanceEditor(
        client: widget.client!,
        item: item,
        published: published,
      ),
    );
    if (result == null || !mounted) return;
    _refresh();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Disposal guidance published.')),
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<_GameJson>(
    future: _feed,
    builder: (context, snapshot) => _PlayerSurface(
      child: Column(
        children: [
          if (widget.client != null)
            ListTile(
              title: Text(
                snapshot.hasError
                    ? 'Archive guidance could not load'
                    : 'Mobile disposal guidance',
              ),
              subtitle: const Text(
                'Publish guidance for the mobile Eco Archive.',
              ),
              trailing: IconButton(
                tooltip: 'Refresh Archive guidance',
                onPressed: _refresh,
                icon: const Icon(Icons.refresh),
              ),
            ),
          if (snapshot.connectionState == ConnectionState.waiting)
            const LinearProgressIndicator(),
          _ArchiveSpecimenGrid(
            children: [
              for (final item in widget.items)
                Builder(
                  builder: (context) {
                    final published = _gameObject(snapshot.data?[item.id]);
                    final current = _WasteItem({
                      ...item.values,
                      if (published['guidance'] case final String guidance)
                        'guidance': guidance,
                    });
                    return _ArchiveSpecimenTile(
                      artwork: item.text('image'),
                      name: item.name,
                      category: item.category,
                      onTap: () => widget.onPreview(current),
                      trailing:
                          widget.client != null &&
                              snapshot.hasData &&
                              snapshot.connectionState == ConnectionState.done
                          ? IconButton(
                              tooltip:
                                  'Edit disposal guidance for ${item.name}',
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () => _edit(current, published),
                            )
                          : null,
                    );
                  },
                ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _ArchiveGuidanceEditor extends StatefulWidget {
  const _ArchiveGuidanceEditor({
    required this.client,
    required this.item,
    required this.published,
  });
  final SupabaseClient client;
  final _WasteItem item;
  final _GameJson published;

  @override
  State<_ArchiveGuidanceEditor> createState() => _ArchiveGuidanceEditorState();
}

class _ArchiveGuidanceEditorState extends State<_ArchiveGuidanceEditor> {
  late final _guidance = TextEditingController(
    text: widget.item.text('guidance'),
  );
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _guidance.dispose();
    super.dispose();
  }

  Future<void> _publish() async {
    final guidance = _guidance.text.trim();
    if (guidance.isEmpty || guidance.length > 2000) {
      setState(
        () => _error = 'Enter disposal guidance of up to 2,000 characters.',
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.client
          .rpc(
            'ecosort_archive_publish_guidance',
            params: {
              'item_id': widget.item.id,
              'disposal_guidance': guidance,
              'expected_revision': widget.published['revision'],
            },
          )
          .timeout(const Duration(seconds: 10));
      if (mounted) Navigator.of(context).pop(guidance);
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error is PostgrestException && error.code == '40001'
            ? 'This guidance changed. Close, refresh, and try again.'
            : 'Could not publish guidance. Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: AlertDialog(
      title: Text('Disposal guidance · ${widget.item.name}'),
      content: SizedBox(
        width: 480,
        child: TextField(
          controller: _guidance,
          enabled: !_saving,
          maxLength: 2000,
          minLines: 3,
          maxLines: 6,
          decoration: InputDecoration(
            labelText: 'Disposal guidance',
            errorText: _error,
            errorMaxLines: 3,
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
          child: Text(_saving ? 'Publishing…' : 'Publish guidance'),
        ),
      ],
    ),
  );
}

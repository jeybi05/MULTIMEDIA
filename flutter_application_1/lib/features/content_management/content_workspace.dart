part of '../../main.dart';

const _mediaCategories = {
  'images': 'Images',
  'artwork': 'Artwork',
  'icons': 'Icons',
  'game_assets': 'Game Assets',
};

const _contentBucket = 'ecosort-content-images';

Future<_GameJson> _contentRpc(
  SupabaseClient client,
  String name, [
  _GameJson? params,
]) async => _dashboardObject(
  await client.rpc(name, params: params).timeout(const Duration(seconds: 12)),
);

List<_GameJson> _contentRows(Object? value) =>
    _gameList(value).map(_gameObject).toList();

String _contentLabel(Object? value) => switch (value) {
  final String text => text,
  _ => '',
};

String _contentTime(Object? value) {
  final time = DateTime.tryParse(_contentLabel(value));
  return time == null
      ? ''
      : time.toUtc().toIso8601String().substring(0, 16).replaceFirst('T', ' ');
}

Uri? _contentLink(Object? value) {
  final uri = Uri.tryParse(_contentLabel(value));
  return uri != null &&
          uri.scheme == 'https' &&
          uri.host.isNotEmpty &&
          uri.userInfo.isEmpty &&
          !uri.hasFragment
      ? uri
      : null;
}

class _ContentImage extends StatefulWidget {
  const _ContentImage(this.client, this.path, {required this.height});
  final SupabaseClient client;
  final String path;
  final double height;

  @override
  State<_ContentImage> createState() => _ContentImageState();
}

class _ContentImageState extends State<_ContentImage> {
  late Future<Uint8List> _bytes = _load();

  Future<Uint8List> _load() => widget.client.storage
      .from(_contentBucket)
      .download(widget.path)
      .timeout(const Duration(seconds: 12));

  @override
  void didUpdateWidget(covariant _ContentImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path || oldWidget.client != widget.client) {
      _bytes = _load();
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List>(
    future: _bytes,
    builder: (context, snapshot) {
      final bytes = snapshot.connectionState == ConnectionState.done
          ? snapshot.data
          : null;
      return bytes == null
          ? const SizedBox.shrink()
          : ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.memory(
                bytes,
                height: widget.height,
                fit: BoxFit.contain,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            );
    },
  );
}

class _ContentWorkspace extends StatefulWidget {
  const _ContentWorkspace({
    super.key,
    required this.client,
    required this.module,
    required this.section,
  });
  final SupabaseClient client;
  final _AdminModule module;
  final String? section;

  @override
  State<_ContentWorkspace> createState() => _ContentWorkspaceState();
}

class _ContentWorkspaceState extends State<_ContentWorkspace> {
  late Future<_GameJson> _request = _read();
  bool _busy = false;
  bool get _media => widget.module == _AdminModule.media;
  String? get _mediaCategory => _mediaCategories.entries
      .where((category) => category.value == widget.section)
      .firstOrNull
      ?.key;
  bool get _mobile => widget.section == 'Mobile Home';
  bool get _scheduled => widget.section == 'Scheduled Announcements';
  bool get _announcements =>
      widget.module == _AdminModule.announcements || _mobile;
  String get _kind => _announcements
      ? 'announcement'
      : widget.section == 'Downloads'
      ? 'download'
      : 'website';

  Future<_GameJson> _read() =>
      _contentRpc(widget.client, 'ecosort_content_admin');

  void _refresh() {
    final request = _read();
    setState(() {
      _request = request;
    });
  }

  Future<void> _edit(_GameJson entry, List<_GameJson> media) async {
    final changed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ContentEditor(
        client: widget.client,
        kind: _kind,
        entry: entry,
        media: media,
        defaultPlatform: _mobile ? 'mobile' : 'both',
        section: widget.section,
      ),
    );
    if (mounted && changed == true) _refresh();
  }

  Future<void> _upload(bool categoriesAvailable) async {
    final uploaded = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ContentUpload(
        client: widget.client,
        initialCategory: _mediaCategory ?? 'images',
        categoriesAvailable: categoriesAvailable,
      ),
    );
    if (mounted && uploaded == true) _refresh();
  }

  Future<void> _updateImage(String path, {String? category}) async {
    setState(() => _busy = true);
    try {
      await widget.client
          .rpc(
            category == null
                ? 'ecosort_content_media_save'
                : 'ecosort_content_media_categorize',
            params: {
              'object_path': path,
              'image_label': null,
              if (category == null)
                'archive': true
              else
                'media_category': category,
            },
          )
          .timeout(const Duration(seconds: 12));
      if (mounted) _refresh();
    } on Exception catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(_contentError(error))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _status(_GameJson entry) {
    if (entry['archived'] == true) return 'Archived';
    if (entry['published'] == null) {
      return entry['draft'] == null ? 'Unpublished' : 'Draft';
    }
    final now = DateTime.now().toUtc();
    final start = DateTime.tryParse(_contentLabel(entry['starts_at']));
    final end = DateTime.tryParse(_contentLabel(entry['expires_at']));
    if (start != null && start.isAfter(now)) return 'Scheduled';
    if (end != null && !end.isAfter(now)) return 'Expired';
    return entry['draft'] == null ? 'Published' : 'Published · Draft pending';
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<_GameJson>(
    future: _request,
    builder: (context, snapshot) {
      final data = snapshot.data ?? const {};
      final categoriesAvailable = data['websiteSectionsVersion'] == 1;
      final requiresMigration = _media
          ? _mediaCategory != null && _mediaCategory != 'images'
          : _kind == 'website' &&
                const ['About', 'Games', 'FAQ'].contains(widget.section);
      final media = _contentRows(data['media']);
      final filteredMedia = media.where(
        (image) =>
            _mediaCategory == null ||
            (image['category'] ?? 'images') == _mediaCategory,
      );
      final entries = _contentRows(data['entries']).where((entry) {
        if (entry['kind'] != _kind) return false;
        if (_scheduled && _status(entry) != 'Scheduled') return false;
        if (!_mobile) return true;
        final content = _gameObject(entry['draft'] ?? entry['published']);
        return content['platform'] != 'website';
      }).toList();
      final title = _media
          ? _mediaCategories[_mediaCategory] ?? 'Media Library'
          : _announcements
          ? _scheduled
                ? 'Scheduled Announcements'
                : _mobile
                ? 'Mobile Home Notices'
                : 'Announcements'
          : _kind == 'download'
          ? 'Official Android Download'
          : 'Website ${widget.section ?? 'Home'}';
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          _AdminExpeditionHero(
            title: title,
            description: _media
                ? 'Upload and organize images stored in the Media Library.'
                : _announcements
                ? 'Publish and schedule notices for the website and Android home.'
                : 'Edit the approved content fields shown on the public website.',
            icon: _media ? Icons.perm_media_outlined : Icons.campaign_outlined,
            color: _playerJade,
            scene: _PlayerScene.records,
            mascotAsset: _media
                ? 'assets/expedition/shop/mascot-coastal.png'
                : _announcements
                ? 'assets/expedition/players/directory.webp'
                : 'assets/expedition/shelly.png',
          ),
          if (snapshot.connectionState != ConnectionState.done)
            const LinearProgressIndicator()
          else if (snapshot.hasError)
            _ReportUnavailable(
              'Content could not be loaded.',
              action: TextButton(
                onPressed: _refresh,
                child: const Text('Retry'),
              ),
            )
          else if (requiresMigration && !categoriesAvailable)
            _ReportUnavailable(
              'Apply the website sections and media migration to manage this section.',
              action: TextButton(
                onPressed: _refresh,
                child: const Text('Retry'),
              ),
            )
          else
            _PlayerPanelSurface(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      children: [
                        Text(title, style: _adminTheme.textTheme.titleLarge),
                        Wrap(
                          children: [
                            IconButton(
                              tooltip: 'Refresh content',
                              onPressed: _busy ? null : _refresh,
                              icon: const Icon(Icons.refresh_rounded),
                            ),
                            if (_media || _announcements)
                              FilledButton.icon(
                                onPressed: _busy
                                    ? null
                                    : _media
                                    ? () => _upload(categoriesAvailable)
                                    : () => _edit({}, media),
                                icon: const Icon(Icons.add),
                                label: Text(
                                  _media ? 'Upload Image' : 'New Announcement',
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                    if (_media && filteredMedia.isEmpty)
                      const ListTile(title: Text('No images uploaded.')),
                    if (!_media && entries.isEmpty)
                      const ListTile(title: Text('No matching content.')),
                    if (_media)
                      for (final image in filteredMedia)
                        ListTile(
                          leading: const _PlayerEmblem(
                            Icons.image_outlined,
                            _playerJade,
                            size: 42,
                          ),
                          title: Text(_contentLabel(image['label'])),
                          subtitle: Text(
                            '${_mediaCategories[image['category']] ?? 'Images'} · ${image['mime']} · ${image['size_bytes']} bytes${image['archived'] == true ? ' · Archived' : ''}',
                          ),
                          onTap: () => showDialog<void>(
                            context: context,
                            builder: (dialog) => AlertDialog(
                              title: Text(_contentLabel(image['label'])),
                              content: SizedBox(
                                width: 420,
                                child: _ContentImage(
                                  widget.client,
                                  _contentLabel(image['path']),
                                  height: 260,
                                ),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(dialog),
                                  child: const Text('Close'),
                                ),
                              ],
                            ),
                          ),
                          trailing: Wrap(
                            children: [
                              if (categoriesAvailable)
                                PopupMenuButton<String>(
                                  tooltip: 'Change image category',
                                  enabled: image['archived'] != true && !_busy,
                                  onSelected: (category) => _updateImage(
                                    _contentLabel(image['path']),
                                    category: category,
                                  ),
                                  itemBuilder: (context) => [
                                    for (final category
                                        in _mediaCategories.entries)
                                      PopupMenuItem(
                                        value: category.key,
                                        child: Text(category.value),
                                      ),
                                  ],
                                ),
                              IconButton(
                                tooltip: 'Archive image',
                                onPressed: image['archived'] == true || _busy
                                    ? null
                                    : () => _updateImage(
                                        _contentLabel(image['path']),
                                      ),
                                icon: const Icon(Icons.archive_outlined),
                              ),
                            ],
                          ),
                        )
                    else
                      for (final entry in entries)
                        ListTile(
                          title: Text(
                            _gameObject(
                                      entry['draft'] ?? entry['published'],
                                    )['title']
                                    as String? ??
                                (_announcements
                                    ? 'Untitled announcement'
                                    : title),
                          ),
                          subtitle: Text(
                            [
                              _status(entry),
                              if (entry['updated_by'] != null)
                                '${_contentTime(entry['updated_at'])} UTC',
                              if (_announcements) ...[
                                if (_gameObject(
                                      entry['published'] ?? entry['draft'],
                                    )['platform']
                                    case final String platform)
                                  platform,
                                if (_status(entry) == 'Scheduled')
                                  'Starts ${_contentTime(entry['starts_at'])} UTC',
                              ],
                            ].join(' · '),
                          ),
                          trailing: OutlinedButton(
                            onPressed: _busy ? null : () => _edit(entry, media),
                            child: Text(
                              entry['archived'] == true ? 'View' : 'Edit',
                            ),
                          ),
                        ),
                  ],
                ),
              ),
            ),
          if (snapshot.connectionState == ConnectionState.done &&
              data.isNotEmpty)
            _PlayerPanelSurface(
              child: ExpansionTile(
                title: const Text('Recent publishing activity'),
                children: [
                  if (_contentRows(data['activity']).isEmpty)
                    const ListTile(title: Text('No changes recorded yet.')),
                  for (final activity in _contentRows(data['activity']))
                    ListTile(
                      title: Text(_contentLabel(activity['action'])),
                      subtitle: Text(
                        '${_contentTime(activity['recorded_at'])} UTC · ${activity['actor']}',
                      ),
                    ),
                ],
              ),
            ),
        ],
      );
    },
  );
}

String _contentError(Exception error) => error is PostgrestException
    ? error.message
    : 'The change could not be saved. Please retry.';

class _ContentEditor extends StatefulWidget {
  const _ContentEditor({
    required this.client,
    required this.kind,
    required this.entry,
    required this.media,
    required this.defaultPlatform,
    this.section,
  });
  final SupabaseClient client;
  final String kind;
  final _GameJson entry;
  final List<_GameJson> media;
  final String defaultPlatform;
  final String? section;

  @override
  State<_ContentEditor> createState() => _ContentEditorState();
}

class _ContentEditorState extends State<_ContentEditor> {
  static const _philippineOffset = Duration(hours: 8);
  late final _entryId = widget.entry['id'] ?? _adminOperationId();
  late final _document = _gameObject(
    widget.entry['draft'] ?? widget.entry['published'],
  );
  late final _fields = switch (widget.kind) {
    'announcement' => const [
      ('title', 'Title', 100, 1),
      ('message', 'Message', 1000, 4),
      ('priority', 'Priority (0 to 100)', 3, 1),
    ],
    'download' => const [
      ('version', 'APK version', 40, 1),
      ('url', 'Official HTTPS download URL', 1000, 1),
      ('sha256', 'APK SHA-256 checksum', 64, 1),
      ('notes', 'Release notes', 1000, 4),
    ],
    'website' when widget.section == 'About' => const [
      ('aboutTitle', 'About page headline', 120, 2),
      ('aboutBody', 'About page introduction', 900, 5),
    ],
    'website' when widget.section == 'Games' => const [
      ('gamesIntro', 'Games introduction', 420, 3),
      ('catcherSummary', 'Waste Catcher description', 420, 3),
      ('mazeSummary', 'Maze Waste Sorting description', 420, 3),
      ('quizSummary', 'Eco Quiz description', 420, 3),
    ],
    'website' when widget.section == 'FAQ' => [
      for (var slot = 1; slot <= 5; slot++) ...[
        ('faqQuestion$slot', 'Question $slot', 120, 1),
        ('faqAnswer$slot', 'Answer $slot', 700, 3),
      ],
    ],
    _ => const [
      ('intro', 'Home introduction', 200, 2),
      ('education', 'Learn notice', 480, 3),
      ('contactText', 'Contact introduction', 260, 2),
      ('contactEmail', 'Public contact email', 160, 1),
      ('linkLabel', 'External link label', 50, 1),
      ('linkUrl', 'Approved HTTPS link', 1000, 1),
    ],
  };
  late final _controllers = {
    for (final (key, _, _, _) in _fields)
      key: TextEditingController(text: _contentLabel(_document[key])),
  };
  late DateTime? _startsAt = DateTime.tryParse(
    _contentLabel(_document['startsAt']),
  )?.toUtc();
  late DateTime? _expiresAt = DateTime.tryParse(
    _contentLabel(_document['expiresAt']),
  )?.toUtc();
  late var _platform =
      _document['platform'] as String? ?? widget.defaultPlatform;
  late var _audience = _document['audience'] as String? ?? 'everyone';
  late var _type = _document['type'] as String? ?? 'notice';
  late var _signed = _document['signedApproved'] == true;
  late String? _media = _document['media'] as String?;
  bool _busy = false;
  String? _error;
  bool get _archived => widget.entry['archived'] == true;

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  _GameJson _payload() {
    final result = <String, Object?>{
      if (widget.kind == 'website')
        for (final entry in _document.entries)
          if (!_controllers.containsKey(entry.key)) entry.key: entry.value,
      for (final field in _controllers.entries)
        if (field.value.text.trim().isNotEmpty)
          field.key: field.value.text.trim(),
    };
    if (widget.kind == 'announcement') {
      final start = _startsAt;
      final end = _expiresAt;
      if (start != null && end != null && !end.isAfter(start)) {
        throw const FormatException('Choose an expiration after the start.');
      }
      if (result['priority'] case final String value) {
        final priority = int.tryParse(value);
        if (priority == null || priority < 0 || priority > 100) {
          throw const FormatException('Enter a priority from 0 to 100.');
        }
        result['priority'] = priority;
      }
      result.addAll({
        'platform': _platform,
        'audience': _audience,
        'type': _type,
        'media': _media,
        if (start != null) 'startsAt': start.toIso8601String(),
        if (end != null) 'expiresAt': end.toIso8601String(),
      });
    }
    if (widget.kind == 'download') result['signedApproved'] = _signed;
    return result;
  }

  Future<void> _pickSchedule({required bool expiration}) async {
    final value = expiration ? _expiresAt : _startsAt;
    final now = DateTime.now().toUtc().add(_philippineOffset);
    final local = value?.add(_philippineOffset) ?? now;
    final initialDate = DateUtils.dateOnly(local);
    final earliest = DateTime(2000);
    final latest = DateTime(2100, 12, 31);
    final day = await showDatePicker(
      context: context,
      helpText: expiration ? 'Choose expiration date' : 'Choose start date',
      currentDate: DateUtils.dateOnly(now),
      initialDate: initialDate,
      firstDate: initialDate.isBefore(earliest) ? initialDate : earliest,
      lastDate: initialDate.isAfter(latest) ? initialDate : latest,
    );
    if (day == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      helpText: expiration
          ? 'Expiration time (Philippines)'
          : 'Start time (Philippines)',
      initialTime: expiration && value == null
          ? const TimeOfDay(hour: 23, minute: 59)
          : TimeOfDay.fromDateTime(local),
    );
    if (time == null || !mounted) return;
    final selected = DateTime.utc(
      day.year,
      day.month,
      day.day,
      time.hour,
      time.minute,
    ).subtract(_philippineOffset);
    setState(() {
      if (expiration) {
        _expiresAt = selected;
      } else {
        _startsAt = selected;
      }
      _error = null;
    });
  }

  String _scheduleLabel(BuildContext context, DateTime? time, String empty) {
    if (time == null) return empty;
    final label = MaterialLocalizations.of(context);
    final local = time.add(_philippineOffset);
    return '${label.formatMediumDate(local)} · ${label.formatTimeOfDay(TimeOfDay.fromDateTime(local))}';
  }

  Widget _scheduleField({required bool expiration}) {
    final value = expiration ? _expiresAt : _startsAt;
    final enabled = !_busy && !_archived;
    final label = expiration ? 'Expiration' : 'Start';
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        floatingLabelBehavior: FloatingLabelBehavior.always,
      ),
      child: Row(
        spacing: 4,
        children: [
          Expanded(
            child: TextButton.icon(
              key: ValueKey(
                'announcement-${expiration ? 'expiration' : 'start'}',
              ),
              style: TextButton.styleFrom(alignment: Alignment.centerLeft),
              onPressed: enabled
                  ? () => _pickSchedule(expiration: expiration)
                  : null,
              icon: const Icon(Icons.edit_calendar_outlined),
              label: Text(
                _scheduleLabel(
                  context,
                  value,
                  expiration ? 'No expiration' : 'Immediately on publish',
                ),
              ),
            ),
          ),
          if (value != null && enabled)
            IconButton(
              tooltip: 'Clear ${label.toLowerCase()}',
              icon: const Icon(Icons.close),
              onPressed: () => setState(() {
                if (expiration) {
                  _expiresAt = null;
                } else {
                  _startsAt = null;
                }
                _error = null;
              }),
            ),
        ],
      ),
    );
  }

  Future<void> _save(String operation) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _contentRpc(widget.client, 'ecosort_content_save', {
        'entry_kind': widget.kind,
        'entry_id': _entryId,
        'expected_revision': widget.entry['revision'],
        'operation': operation,
        'payload': operation == 'draft' || operation == 'publish'
            ? _payload()
            : {},
      });
      if (mounted) Navigator.pop(context, true);
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on Exception catch (error) {
      if (mounted) setState(() => _error = _contentError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _preview() => showDialog<void>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: const Text('Content Preview'),
      content: SizedBox(
        width: 410,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              if (_media case final path?)
                _ContentImage(widget.client, path, height: 140),
              for (final (key, label, _, _) in _fields)
                if (_controllers[key]!.text.trim().isNotEmpty)
                  if (key == 'title' || key == 'message')
                    Text(_controllers[key]!.text)
                  else
                    Text('$label — ${_controllers[key]!.text}'),
              if (widget.kind == 'announcement') ...[
                Text(
                  'Start · ${_scheduleLabel(context, _startsAt, 'Immediately on publish')}',
                ),
                Text(
                  'Expiration · ${_scheduleLabel(context, _expiresAt, 'No expiration')}',
                ),
                const Text('Philippine time (UTC+8)'),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog),
          child: const Text('Close'),
        ),
      ],
    ),
  );

  Widget _choice(
    String label,
    String value,
    Map<String, String> options,
    ValueChanged<String> onChanged,
  ) => DropdownButtonFormField<String>(
    initialValue: value,
    decoration: InputDecoration(labelText: label),
    items: [
      for (final item in options.entries)
        DropdownMenuItem(value: item.key, child: Text(item.value)),
    ],
    onChanged: _busy || _archived
        ? null
        : (next) {
            if (next != null) setState(() => onChanged(next));
          },
  );

  @override
  Widget build(BuildContext context) {
    final images = {
      for (final image in widget.media)
        if (image['archived'] != true || image['path'] == _media)
          _contentLabel(image['path']): _contentLabel(image['label']),
    };
    return AlertDialog(
      title: Text(switch (widget.kind) {
        'announcement' => 'Announcement',
        'download' => 'Android Release',
        _ => 'Website ${widget.section ?? 'Home'}',
      }),
      content: SizedBox(
        width: 510,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              if (widget.entry['published'] != null)
                const Text(
                  'A published version is live or scheduled. Save Draft keeps that version in place.',
                ),
              if (widget.kind == 'website')
                const Text(
                  'Website sections share one draft and publish together.',
                ),
              if (widget.kind == 'announcement') ...[
                _choice(
                  'Platform',
                  _platform,
                  const {
                    'mobile': 'Android',
                    'website': 'Website',
                    'both': 'Android and website',
                  },
                  (value) {
                    _platform = value;
                    if (value != 'mobile') _audience = 'everyone';
                  },
                ),
                if (_platform == 'mobile')
                  _choice('Audience', _audience, const {
                    'everyone': 'Everyone',
                    'players': 'Signed-in players',
                  }, (value) => _audience = value),
                _choice('Announcement type', _type, const {
                  'notice': 'Notice',
                  'education': 'Educational',
                  'maintenance': 'Maintenance',
                  'release': 'Release',
                }, (value) => _type = value),
                _choice(
                  'Optional image',
                  images.containsKey(_media) ? _media! : '',
                  {'': 'No image', ...images},
                  (value) => _media = value.isEmpty ? null : value,
                ),
                if (_media case final path?)
                  _ContentImage(widget.client, path, height: 115),
              ],
              for (final (key, label, max, lines) in _fields)
                TextField(
                  controller: _controllers[key],
                  enabled: !_busy && !_archived,
                  maxLength: max,
                  maxLines: lines,
                  decoration: InputDecoration(labelText: label),
                ),
              if (widget.kind == 'announcement') ...[
                const Text('Schedule · Philippine time (UTC+8)'),
                _scheduleField(expiration: false),
                _scheduleField(expiration: true),
              ],
              if (widget.kind == 'download')
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _signed,
                  title: const Text(
                    'I approved the signed APK and verified this release URL and checksum.',
                  ),
                  onChanged: _busy
                      ? null
                      : (value) => setState(() => _signed = value == true),
                ),
              if (_error case final error?)
                Text(
                  error,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              if (_busy) const LinearProgressIndicator(),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('Close'),
        ),
        TextButton(
          onPressed: _busy ? null : _preview,
          child: const Text('Preview'),
        ),
        if (!_archived) ...[
          if (widget.kind == 'announcement' && widget.entry['id'] != null)
            TextButton(
              onPressed: _busy ? null : () => _save('archive'),
              child: const Text('Archive'),
            ),
          if (widget.entry['published'] != null)
            TextButton(
              onPressed: _busy ? null : () => _save('unpublish'),
              child: const Text('Unpublish'),
            ),
          OutlinedButton(
            onPressed: _busy ? null : () => _save('draft'),
            child: const Text('Save Draft'),
          ),
          FilledButton(
            onPressed: _busy ? null : () => _save('publish'),
            child: const Text('Publish'),
          ),
        ],
      ],
    );
  }
}

class _ContentUpload extends StatefulWidget {
  const _ContentUpload({
    required this.client,
    required this.initialCategory,
    required this.categoriesAvailable,
  });
  final SupabaseClient client;
  final String initialCategory;
  final bool categoriesAvailable;

  @override
  State<_ContentUpload> createState() => _ContentUploadState();
}

class _ContentUploadState extends State<_ContentUpload> {
  final _label = TextEditingController();
  late String _category = widget.initialCategory;
  String? _pendingPath;
  String? _image;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    setState(() => _error = null);
    try {
      final image = await pickWasteImage();
      if (image == null || !mounted) return;
      final valid =
          _matchesImageFormat(image) && await _verifyWasteImage(image);
      if (!mounted) return;
      setState(() {
        if (valid) _image = image;
        if (!valid) {
          _error = 'Choose a valid PNG, JPEG, or WebP image up to 3 MB.';
        }
      });
    } on Exception {
      if (mounted) setState(() => _error = 'The image could not be opened.');
    }
  }

  Future<void> _save() async {
    final image = _image;
    final label = _label.text.trim();
    if (image == null || label.isEmpty) {
      setState(() => _error = 'Enter an image label and choose a file.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_pendingPath == null) {
        final mime = image.substring(5, image.indexOf(';'));
        final ext = mime == 'image/jpeg' ? 'jpg' : mime.split('/').last;
        final path = '${_adminOperationId()}.$ext';
        await widget.client.storage
            .from(_contentBucket)
            .uploadBinary(
              path,
              base64Decode(image.substring(image.indexOf(',') + 1)),
              fileOptions: FileOptions(contentType: mime, cacheControl: '0'),
            )
            .timeout(const Duration(seconds: 25));
        _pendingPath = path;
      }
      await widget.client
          .rpc(
            widget.categoriesAvailable
                ? 'ecosort_content_media_categorize'
                : 'ecosort_content_media_save',
            params: {
              'object_path': _pendingPath,
              'image_label': label,
              if (widget.categoriesAvailable)
                'media_category': _category
              else
                'archive': false,
            },
          )
          .timeout(const Duration(seconds: 12));
      if (mounted) Navigator.pop(context, true);
    } on Exception catch (error) {
      if (mounted) setState(() => _error = _contentError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Upload Image'),
    content: SizedBox(
      width: 420,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            TextField(
              controller: _label,
              maxLength: 100,
              enabled: !_busy,
              decoration: const InputDecoration(labelText: 'Image label'),
            ),
            if (widget.categoriesAvailable)
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(labelText: 'Media category'),
                items: [
                  for (final category in _mediaCategories.entries)
                    DropdownMenuItem(
                      value: category.key,
                      child: Text(category.value),
                    ),
                ],
                onChanged: _busy
                    ? null
                    : (value) => setState(() => _category = value!),
              ),
            OutlinedButton(
              onPressed: _busy || _pendingPath != null ? null : _pick,
              child: const Text('Choose PNG, JPEG, or WebP'),
            ),
            if (_image case final image?)
              Image.memory(
                base64Decode(image.substring(image.indexOf(',') + 1)),
                height: 120,
              ),
            if (_error case final message?)
              Text(
                message,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            if (_busy) const LinearProgressIndicator(),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _busy ? null : () => Navigator.pop(context),
        child: const Text('Close'),
      ),
      FilledButton(
        onPressed: _busy ? null : _save,
        child: const Text('Upload'),
      ),
    ],
  );
}

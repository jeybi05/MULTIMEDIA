part of '../../main.dart';

const _wasteCategories = {
  'biodegradable': 'Biodegradable',
  'recyclable': 'Recyclable',
  'residual': 'Residual',
  'special': 'Special Waste',
};
const _wasteMaterials = {
  'organic': 'Organic',
  'paper': 'Paper',
  'plastic': 'Plastic',
  'glass': 'Glass',
  'metal': 'Metal',
  'other': 'Other',
};
const _wasteDifficulties = {1: 'Easy', 2: 'Medium', 3: 'Hard'};
const _wasteStatuses = ['Draft', 'Published', 'Archived'];

String _wasteTimestamp(Object? value) {
  final date = DateTime.tryParse(value?.toString() ?? '');
  return date == null
      ? ''
      : '${date.toUtc().toIso8601String().substring(0, 16).replaceFirst('T', ' ')} UTC';
}

class _WasteItem {
  const _WasteItem(this.values);
  final _GameJson values;

  String text(String key) => values[key]?.toString() ?? '';
  String get id => text('id');
  String get name => text('name');
  String get category => _wasteCategories[text('category')] ?? text('category');
  String get material => _wasteMaterials[text('material')] ?? text('material');
  String get difficulty => _wasteDifficulties[values['difficulty']] ?? '—';
  String get status => values['live'] == false && text('status') == 'Published'
      ? 'Draft'
      : text('status');
  bool get active => status == 'Published';
  bool get live => active || values['live'] == true;
  bool get catcher => values['catcher'] == true;
  bool get maze =>
      values['maze'] == true &&
      text('mazeBin') == text('material') &&
      text('material') != 'other' &&
      _wasteMaterials.containsKey(text('mazeBin')) &&
      (text('material') == 'organic'
          ? text('category') == 'biodegradable'
          : text('category') == 'recyclable');
  bool eligible(_ManagedGame game) => switch (game) {
    _ManagedGame.catcher => catcher,
    _ManagedGame.maze => maze,
    _ManagedGame.quiz => false,
  };
}

class _WasteLibrary {
  _WasteLibrary(
    this.items,
    this.categories,
    this.canEdit,
    this.connected, {
    this.publishedItems,
    this.catalogVersion,
    this.levelAssignments = const {},
  });
  final Map<String, _WasteItem> items;
  final Map<String, _GameJson> categories;
  final bool canEdit;
  final bool connected;
  final Map<String, _WasteItem>? publishedItems;
  final _GameJson levelAssignments;
  final int? catalogVersion;

  Iterable<_WasteItem> get published =>
      (publishedItems ?? items).values.where((item) => item.active);

  List<_GameJson> gameItems(_ManagedGame game) => [
    for (final item in published)
      if (item.eligible(game))
        {
          'id': item.id,
          'name': item.name,
          'material': item.text('mazeBin'),
          'category': item.text('category'),
        },
  ];
}

class _WasteItemCatalog {
  String appliedSearch = '';
  String categorySelection = 'All Categories';
  String appliedCategory = 'All Categories';
  String materialSelection = 'All Materials';
  String appliedMaterial = 'All Materials';
  String difficultySelection = 'All Difficulties';
  String appliedDifficulty = 'All Difficulties';
  String statusSelection = 'All Statuses';
  String appliedStatus = 'All Statuses';
  int page = 0;

  void resetFilters() {
    appliedSearch = '';
    categorySelection = appliedCategory = 'All Categories';
    materialSelection = appliedMaterial = 'All Materials';
    difficultySelection = appliedDifficulty = 'All Difficulties';
    statusSelection = appliedStatus = 'All Statuses';
    page = 0;
  }
}

extension _WasteLibraryData on _AdminDashboardState {
  Future<_WasteLibrary?> get _wasteLibrary => _wasteRequest ??= _loadWaste();

  Uri? get _wasteEndpoint => widget.wasteApiUrl.trim().isEmpty
      ? null
      : Uri.base.resolve(widget.wasteApiUrl.trim());

  SupabaseClient? get _wasteDatabase =>
      _wasteEndpoint == null ? widget.supabase : null;

  Future<_WasteLibrary?> _loadWaste() async {
    try {
      final seed = await rootBundle.load(
        'assets/expedition/games/waste_library.json',
      );
      final bundled = _gameList(
        jsonDecode(utf8.decode(Uint8List.sublistView(seed))),
      );
      final records = <String, _WasteItem>{
        for (final raw in bundled)
          if (_gameObject(raw) case {'id': final String id})
            id: _WasteItem(_gameObject(raw)),
      };
      final endpoint = _wasteEndpoint;
      _GameJson? remote;
      if (_wasteDatabase case final database?) {
        try {
          final response = await database
              .rpc('ecosort_waste_admin_library')
              .timeout(const Duration(seconds: 12));
          if (response is _GameJson) remote = response;
        } on Exception {
          // The bundled catalog is available for read-only reference.
        }
      } else if (endpoint != null) {
        try {
          final response = await (widget.wasteClient?.get ?? http.get)(
            endpoint,
            headers: const {'Accept': 'application/json'},
          ).timeout(const Duration(seconds: 15));
          if (response.statusCode == 200) {
            final data = jsonDecode(utf8.decode(response.bodyBytes));
            if (data is _GameJson) remote = data;
          }
        } on Exception {
          // The bundled catalog is available for read-only reference.
        }
      }
      for (final entry in _gameObject(remote?['items']).entries) {
        records[entry.key] = _WasteItem({
          ...?records[entry.key]?.values,
          ..._gameObject(entry.value),
          'id': entry.key,
        });
      }
      if (_wasteDatabase != null && remote != null) {
        return _WasteLibrary(
          records,
          {},
          remote['canEdit'] == true,
          true,
          publishedItems: _gameObject(remote['publishedItems'])
              .map((id, value) => MapEntry(id, _WasteItem(_gameObject(value)))),
          levelAssignments: _gameObject(remote['levels']),
          catalogVersion: remote['catalogVersion'] as int?,
        );
      }
      final preview = endpoint == null && _wasteDatabase == null;
      return _WasteLibrary(
        records,
        _gameObject(remote?['categories'])
            .map((key, value) => MapEntry(key, _gameObject(value))),
        preview || remote?['canEdit'] == true,
        preview || remote != null,
      );
    } on Exception {
      return null;
    } on FlutterError {
      return null;
    }
  }

  Future<bool> _saveWaste(_GameJson patch, VoidCallback applyDemo) async {
    if (_savingWaste) return false;
    final endpoint = _wasteEndpoint;
    if (endpoint == null) {
      if (_wasteDatabase != null) return false;
      _update(applyDemo);
      return true;
    }
    _update(() => _savingWaste = true);
    try {
      final response = await (widget.wasteClient?.patch ?? http.patch)(
        endpoint,
        headers: const {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(patch),
      ).timeout(const Duration(seconds: 15));
      if (!mounted || response.statusCode < 200 || response.statusCode >= 300) {
        return false;
      }
      _update(_reloadWaste);
      return true;
    } on Exception {
      return false;
    } finally {
      if (mounted) _update(() => _savingWaste = false);
    }
  }

  Future<String?> _saveHostedWasteItem(
    SupabaseClient database,
    _WasteItem item,
    int? revision,
    String operation,
    List<String> levels,
  ) async {
    if (_savingWaste) return 'Another change is being saved.';
    _update(() => _savingWaste = true);
    try {
      var image = item.text('image');
      if (_isWasteUpload(image)) {
        if (!await _verifyWasteImage(image)) {
          return 'Choose a valid image up to 3 MB.';
        }
        final userId = database.auth.currentUser?.id;
        if (userId == null) return 'Sign in again before uploading.';
        final separator = image.indexOf(',');
        final mime = image.substring(5, image.indexOf(';'));
        final extension = mime == 'image/jpeg' ? 'jpg' : mime.split('/').last;
        final object = '$userId/${_adminOperationId()}.$extension';
        final bucket = database.storage.from('waste-catalog-images');
        await bucket
            .uploadBinary(
              object,
              base64Decode(image.substring(separator + 1)),
              fileOptions: FileOptions(contentType: mime, upsert: false),
            )
            .timeout(const Duration(seconds: 20));
        image = bucket.getPublicUrl(object);
      }
      await database
          .rpc(
            'ecosort_waste_admin_save',
            params: {
              'item_id': item.id,
              'expected_revision': revision,
              'operation': operation,
              'item_record': {
                for (final key in [
                  'name',
                  'description',
                  'guidance',
                  'notes',
                  'reference',
                  'category',
                  'material',
                  'difficulty',
                  'catcher',
                  'maze',
                  'mazeBin',
                  'guide',
                ])
                  if (item.values.containsKey(key)) key: item.values[key],
                'image': image,
                'levelIds': levels,
              },
            },
          )
          .timeout(const Duration(seconds: 15));
      if (mounted) _update(_reloadWaste);
      return null;
    } on PostgrestException catch (error) {
      return switch (error.code) {
        '22023' || '40001' => error.message,
        _ => 'The catalog change could not be saved. Check the connection and your permissions.',
      };
    } on StorageException {
      return 'The image could not be uploaded. Check the file and Storage permissions.';
    } on Exception {
      return 'The catalog change could not be saved. Check the connection and try again.';
    } finally {
      if (mounted) _update(() => _savingWaste = false);
    }
  }

  void _reloadWaste() {
    _categoryGuidance = null;
    _wasteRequest = null;
    _libraryGameRequest = null;
    _campaignRequest = null;
    _gameRemote.clear();
    _gameOverviewRequest = null;
  }

  Future<_GameCatalog?> _loadLibraryGameCatalog() async {
    final base = await _gameCatalog;
    final library = await _wasteLibrary;
    final quiz = await _quizBank;
    return base == null ? null : _GameCatalog(base.data, library, quiz);
  }
}

bool _isWasteUpload(String path) => const [
  'data:image/png;base64,',
  'data:image/jpeg;base64,',
  'data:image/webp;base64,',
].any(path.startsWith);

bool _matchesImageFormat(String image) {
  final separator = image.indexOf(',');
  if (separator < 0 || image.length < separator + 17) return false;
  final header = base64Decode(image.substring(separator + 1, separator + 17));
  return switch (image.substring(0, separator)) {
    'data:image/png;base64' =>
      String.fromCharCodes(header.take(8)) == '\x89PNG\r\n\x1a\n',
    'data:image/jpeg;base64' =>
      header[0] == 0xff && header[1] == 0xd8 && header[2] == 0xff,
    'data:image/webp;base64' =>
      String.fromCharCodes(header.take(4)) == 'RIFF' &&
          String.fromCharCodes(header.skip(8)) == 'WEBP',
    _ => false,
  };
}

Future<bool> _verifyWasteImage(String path, {int? maxDimension}) async {
  if (!_isWasteUpload(path)) return _campaignArtworkAvailable(path);
  try {
    final bytes = base64Decode(path.substring(path.indexOf(',') + 1));
    if (bytes.length > 3 * 1024 * 1024) return false;
    final source = inspectCosmeticSource(bytes);
    if (maxDimension != null &&
        (source.size.width > maxDimension ||
            source.size.height > maxDimension)) {
      return false;
    }
    final codec = await instantiateImageCodec(bytes, targetWidth: 64);
    try {
      if (codec.frameCount != 1) return false;
      (await codec.getNextFrame()).image.dispose();
      return true;
    } finally {
      codec.dispose();
    }
  } on Exception {
    return false;
  }
}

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

class _WasteItem {
  const _WasteItem(this.values);
  final _GameJson values;

  String text(String key) => values[key]?.toString() ?? '';
  String get id => text('id');
  String get name => text('name');
  String get category => _wasteCategories[text('category')] ?? text('category');
  String get material => _wasteMaterials[text('material')] ?? text('material');
  String get difficulty => _wasteDifficulties[values['difficulty']] ?? '—';
  String get status => text('status');
  bool get active => status == 'Published';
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
  _WasteLibrary(this.items, this.categories, this.canEdit, this.connected);
  final Map<String, _WasteItem> items;
  final Map<String, _GameJson> categories;
  final bool canEdit;
  final bool connected;

  List<_GameJson> gameItems(_ManagedGame game) => [
    for (final item in items.values)
      if (item.active && item.eligible(game))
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
      if (endpoint != null) {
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
      return _WasteLibrary(
        records,
        _gameObject(remote?['categories'])
            .map((key, value) => MapEntry(key, _gameObject(value))),
        endpoint == null || remote?['canEdit'] == true,
        endpoint == null || remote != null,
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

  void _reloadWaste() {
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

Future<bool> _verifyWasteImage(String path) async {
  if (!_isWasteUpload(path)) return _campaignArtworkAvailable(path);
  try {
    final bytes = base64Decode(path.substring(path.indexOf(',') + 1));
    if (bytes.length > 3 * 1024 * 1024) return false;
    final buffer = await ImmutableBuffer.fromUint8List(bytes);
    try {
      final descriptor = await ImageDescriptor.encoded(buffer);
      descriptor.dispose();
      return true;
    } finally {
      buffer.dispose();
    }
  } on Exception {
    return false;
  }
}

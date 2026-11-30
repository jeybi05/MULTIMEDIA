part of '../../main.dart';

class _CampaignStageRecord {
  _CampaignStageRecord(this.game, this.id, this.values, this.canEdit);

  final _ManagedGame game;
  final String id;
  final bool canEdit;
  _GameJson values;
  String get name => values['name'].toString();
  bool get published => values['published'] == true;
}

class _CampaignLevelRecord {
  _CampaignLevelRecord({
    required this.game,
    required this.id,
    required this.number,
    required this.maxStars,
    required this.current,
    required this.status,
    required this.version,
    required this.canEdit,
    required this.history,
    this.draft,
    this.completionRate,
  });

  final _ManagedGame game;
  final String id;
  final int number;
  final int maxStars;
  final bool canEdit;
  final num? completionRate;
  _GameJson current;
  _GameJson? draft;
  String status;
  int version;
  final List<_GameJson> history;

  _GameJson get working => {
    ...current, ...?draft,
    'settings': {..._gameObject(current['settings']), ..._gameObject(draft?['settings'])},
  };
  String get title => working['title'].toString();
  _GameJson get settings => _gameObject(working['settings']);
  String get stageId => working['stageId'].toString();
}

class _CampaignStore {
  _CampaignStore(
    this.catalog,
    this.stages,
    this.levels,
    this.artworkItems,
    this.artworkQuestions,
  );

  final _GameCatalog catalog;
  final List<_CampaignStageRecord> stages;
  final List<_CampaignLevelRecord> levels;
  final Set<String> artworkItems;
  final List<_GameJson> artworkQuestions;

  _CampaignStageRecord? stage(String id) =>
      stages.where((stage) => stage.id == id).firstOrNull;
  _CampaignLevelRecord? level(String id) =>
      levels.where((level) => level.id == id).firstOrNull;
}

List<String> _campaignIds(Object? value) =>
    _gameList(value).whereType<String>().toList();

extension _CampaignData on _AdminDashboardState {
  Future<_CampaignStore?> _loadCampaign() async {
    try {
      final catalog = await (_libraryGameRequest ??= _loadLibraryGameCatalog());
      if (catalog == null) return null;
      final bytes = await rootBundle.load(
        'assets/expedition/games/campaign_index.json',
      );
      final index = _gameObject(
        jsonDecode(utf8.decode(Uint8List.sublistView(bytes))),
      );
      final service = _gameService;
      final response = await Future.wait([
        for (final game in _ManagedGame.values)
          service == null
              ? Future<_GameJson?>.value(null)
              : _gameRemote.putIfAbsent(game, () => service.fetch(game)),
      ]);
      final stages = <_CampaignStageRecord>[];
      final levels = <_CampaignLevelRecord>[];
      for (final (i, game) in _ManagedGame.values.indexed) {
        final data = _gameObject(index[game.name]);
        final remote = response[i];
        final canEdit = service == null || remote?['canEdit'] == true;
        for (final dataStage in _gameList(data['stages']).map(_gameObject)) {
          final id = dataStage['id'] as String;
          stages.add(
            _CampaignStageRecord(game, id, {
              'published': true,
              ...dataStage,
              ..._gameObject(_gameObject(remote?['stages'])[id]),
            }, canEdit),
          );
        }
        for (final (number, level) in catalog.levels(game).indexed) {
          final source = _gameObject(_gameObject(data['levels'])[level.id]);
          final imported = _gameObject(
            _gameObject(remote?['levels'])[level.id],
          );
          final campaign = _gameObject(imported['campaign']);
          final current = <String, Object?>{
            ...source,
            'title': level.title,
            ...campaign,
            'settings': {
              ...level.settings,
              ..._gameObject(campaign['settings']),
              ..._gameObject(imported['settings']),
              if (service == null) ...?_gameLevelEdits[(game, level.id)],
              if (catalog.wasteLibrary?.levelAssignments[level.id]
                  case final List<Object?> assigned
                  when _gameObject(imported['settings'])['itemIds'] == null)
                'itemIds': assigned,
            },
          };
          final version = (imported['version'] as int?) ?? 1;
          final status =
              (imported['status'] as String?) ??
              ((imported['published'] ?? level.published) == true
                  ? 'Published'
                  : 'Unpublished');
          levels.add(
            _CampaignLevelRecord(
              game: game,
              id: level.id,
              number: number + 1,
              maxStars: (source['maxStars'] as int?) ?? 3,
              current: current,
              status: status,
              version: version,
              canEdit: canEdit,
              completionRate: imported['completionRate'] as num?,
              draft: imported['draft'] is _GameJson
                  ? _gameObject(imported['draft'])
                  : null,
              history: [
                {'version': version, 'status': status, 'snapshot': current},
                ..._gameList(imported['history'])
                    .map(_gameObject)
                    .where((entry) => entry['version'] != version),
                if (service?.database != null && version > 1)
                  {'version': 1, 'status': 'Published', 'snapshot': {
                    ...source, 'title': level.title, 'settings': level.settings,
                  }},
              ],
            ),
          );
        }
      }
      return _CampaignStore(
        catalog,
        stages,
        levels,
        _campaignIds(index['wasteItemsWithArtwork']).toSet(),
        _gameList(index['quizQuestionsWithArtwork']).map(_gameObject).toList(),
      );
    } on Exception {
      return null;
    } on FlutterError {
      return null;
    } on TypeError {
      return null;
    }
  }

  Future<bool> _writeCampaign(_ManagedGame game, _GameJson payload) async {
    final service = _gameService;
    if (service == null) return true;
    final saved = await service.save(game, payload);
    if (mounted && saved) _update(() => _reloadManagedGame(game, service));
    return saved;
  }
}

bool _campaignArtworkSyntax(String path) {
  if (path.startsWith('assets/expedition/games/')) return true;
  final uri = Uri.tryParse(path);
  return uri != null &&
      uri.scheme == 'https' &&
      uri.host.isNotEmpty &&
      uri.userInfo.isEmpty;
}

Future<bool> _campaignArtworkAvailable(String path) async {
  if (!_campaignArtworkSyntax(path)) return false;
  try {
    if (path.startsWith('assets/')) {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      return manifest.listAssets().contains(path);
    }
    final response = await http
        .head(Uri.parse(path))
        .timeout(const Duration(seconds: 5));
    return response.statusCode >= 200 &&
        response.statusCode < 300 &&
        (response.headers['content-type']?.startsWith('image/') ?? false);
  } on Exception {
    return false;
  } on FlutterError {
    return false;
  }
}

Future<List<String>> _validateCampaignLevel(
  _CampaignStore store,
  _CampaignLevelRecord level,
  _GameJson candidate,
) async {
  final errors = <String>[];
  final stage = store.stage(candidate['stageId'].toString());
  final settings = _gameObject(candidate['settings']);
  if (candidate['title']?.toString().trim().isNotEmpty != true ||
      candidate['description']?.toString().trim().isNotEmpty != true ||
      candidate['instructions']?.toString().trim().isNotEmpty != true) {
    errors.add('Complete the name, description, and instructions.');
  }
  if ((candidate['title']?.toString().runes.length ?? 0) > 120) {
    errors.add('Use a level name of 120 characters or fewer.');
  }
  if (stage == null || stage.game != level.game || !stage.published) {
    errors.add('Assign the level to a published stage in this game.');
  } else if (!await _campaignArtworkAvailable(
    stage.values['banner']?.toString() ?? '',
  )) {
    errors.add('The stage banner is missing or could not be verified.');
  }

  final activeIds = <String>{};
  final visited = <String>{};
  bool canUnlock(_CampaignLevelRecord node) {
    if (visited.contains(node.id)) return true;
    if (!activeIds.add(node.id)) return false;
    final entry = node.id == level.id ? candidate : node.current;
    final nodeStage = store.stage(entry['stageId'].toString());
    final dependencies = {
      ..._campaignIds(entry['prerequisiteIds']),
      ..._campaignIds(nodeStage?.values['prerequisiteIds']),
    };
    final valid =
        nodeStage?.published == true &&
        dependencies.every((id) {
          final prerequisite = store.level(id);
          return prerequisite != null &&
              prerequisite.game == level.game &&
              (prerequisite.id == level.id ||
                  prerequisite.status == 'Published') &&
              canUnlock(prerequisite);
        });
    activeIds.remove(node.id);
    if (valid) visited.add(node.id);
    return valid;
  }

  if (!canUnlock(level)) {
    errors.add(
      'Unlock conditions must lead to published levels in this game without cycles.',
    );
  }

  bool inRange(String key, num min, [num? max]) {
    final value = settings[key];
    return value is num &&
        value.isFinite &&
        value >= min &&
        (max == null || value <= max);
  }

  if (!inRange('correctPoints', 1) ||
      !inRange('incorrectPenalty', 0) ||
      !inRange('targetScore', 0) ||
      !inRange('minimumAccuracy', 0, 100) ||
      ((level.game != _ManagedGame.quiz || settings['seconds'] != null) &&
          !inRange('seconds', 1))) {
    errors.add('Check the timer, scoring, and completion settings.');
  }
  final xp = candidate['xpReward'];
  if (xp is! int || xp < 0) errors.add('Use a nonnegative XP reward.');

  if (level.game == _ManagedGame.quiz) {
    final slots = _gameList(settings['slots']).map(_gameObject).toList();
    final minimum = settings['minimumCorrect'];
    final target = settings['targetScore'];
    final points = settings['correctPoints'];
    if (slots.isEmpty ||
        minimum is! int ||
        minimum < 1 ||
        minimum > slots.length ||
        target is! num ||
        points is! num ||
        target > points * slots.length ||
        !_hasEligibleQuizQuestions(
          store.catalog,
          slots,
          (stage?.values['order'] as int?) ?? 1,
          levelId: level.id,
          eligibleQuestions: store.catalog.quizBank == null
              ? store.artworkQuestions
              : null,
        )) {
      errors.add(
        'Use supported formats and enough distinct eligible questions for the completion target.',
      );
    }
  } else {
    final ids = _campaignIds(settings['itemIds']);
    final items = store.catalog
        .itemsFor(level.game)
        .where((item) => ids.contains(item['id']))
        .toList();
    if (items.isEmpty || items.length != ids.toSet().length) {
      errors.add('Assign valid waste catalog items.');
    }
    final library = store.catalog.wasteLibrary;
    final artwork = await Future.wait([
      for (final id in ids.toSet())
        if (library?.items[id] case final specimen?)
          _verifyWasteImage(specimen.text('image'))
        else
          Future.value(store.artworkItems.contains(id)),
    ]);
    if (artwork.contains(false)) {
      errors.add(
        'One or more assigned waste items are missing mobile artwork.',
      );
    }
    if (level.game == _ManagedGame.catcher) {
      if (!inRange('lives', 1) ||
          !inRange('fallingSpeed', .001) ||
          !inRange('spawnIntervalMs', 1) ||
          !inRange('minimumProcessed', 1) ||
          !inRange('missedPenalty', 0) ||
          _gameObject(settings['comboMultipliers']).values
              .any((value) => value is! num || !value.isFinite || value < 1)) {
        errors.add(
          'Check lives, falling speed, spawn interval, combos, and processed items.',
        );
      }
    } else {
      final template = store.catalog
          .levels(_ManagedGame.maze)
          .where((entry) => entry.id == settings['templateId'])
          .firstOrNull;
      if (template == null ||
          _campaignIds(template.settings['materials']).any(
            (material) => !items.any((item) => item['material'] == material),
          ) ||
          items.any(
            (item) =>
                !_campaignIds(template.settings['materials'])
                    .contains(item['material']),
          )) {
        errors.add(
          'Use a tested maze template and assign items for every destination.',
        );
      }
      if (!inRange('requiredMatches', 1) ||
          !store.catalog.themes.containsKey(settings['theme'])) {
        errors.add(
          'Choose a supported maze theme and at least one required match.',
        );
      }
    }

    final thresholds = _gameList(candidate['starThresholds'])
        .map(_gameObject)
        .toList();
    final valid =
        thresholds.length == level.maxStars &&
        thresholds.every((row) {
          final score = row['score'];
          final accuracy = row['accuracy'];
          final lives = row['lives'];
          return score is int &&
              score >= 0 &&
              accuracy is num &&
              accuracy.isFinite &&
              accuracy >= 0 &&
              accuracy <= 100 &&
              lives is int &&
              lives >= 0;
        });
    if (!valid) {
      errors.add(
        'Complete all star thresholds with valid score, accuracy, and lives values.',
      );
    }
  }
  return errors;
}

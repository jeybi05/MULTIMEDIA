part of '../../main.dart';

const _quizFormats = {
  'visual': 'Visual Identification',
  'material': 'Material Classification',
  'truth': 'True or False',
  'scenario': 'Scenario-Based',
  'matching': 'Matching',
  'sequence': 'Sequencing',
};
const _quizTopics = {
  'sorting': 'Waste segregation',
  'materials': 'Material recovery',
  'organics': 'Organics',
  'special': 'Special waste',
  'prevention': 'Waste prevention',
  'coast': 'Waterways & cleanup',
  'collection': 'Collection systems',
};
const _quizBoolChoices = [
  {'id': 'true', 'label': 'True'},
  {'id': 'false', 'label': 'False'},
];

class _QuizBank {
  _QuizBank(this.records, this.canEdit, this.connected);
  final Map<String, _GameJson> records;
  final bool canEdit;
  final bool connected;

  List<_GameJson> get published => records.values
      .where((question) => question['status'] == 'Published')
      .toList();
}

String _quizText(_GameJson question, String key) =>
    question[key]?.toString() ?? '';
List<_GameJson> _quizOptions(Object? source) =>
    _gameList(source).map(_gameObject).toList();

extension _QuizBankData on _AdminDashboardState {
  Uri? get _quizEndpoint => widget.quizApiUrl.trim().isEmpty
      ? null
      : Uri.base.resolve(widget.quizApiUrl.trim());
  Future<_QuizBank?> get _quizBank => _quizRequest ??= _loadQuizBank();
  bool get _hasQuizService => widget.supabase != null || _quizEndpoint != null;

  Future<_QuizBank?> _loadQuizBank() async {
    try {
      final supabase = widget.supabase;
      if (supabase != null) {
        try {
          final result = _gameObject(
            await supabase
                .rpc('ecosort_quiz_admin_bank')
                .timeout(const Duration(seconds: 15)),
          );
          if (result['canEdit'] == true && result['questions'] is _GameJson) {
            return _QuizBank(
              _gameObject(result['questions']).map(
                (id, record) =>
                    MapEntry(id, {..._gameObject(record), 'id': id}),
              ),
              true,
              true,
            );
          }
        } on Exception {
          // A failed connection uses the read-only practice bank below.
        }
      }
      final seed = _quizOptions(jsonDecode(_bundledQuizBankJson));
      final records = {
        for (final question in seed) _quizText(question, 'id'): question,
      };
      final endpoint = _quizEndpoint;
      if (supabase != null) return _QuizBank(records, false, false);
      if (endpoint == null) return _QuizBank(records, true, true);
      try {
        final response = await (widget.quizClient?.get ?? http.get)(
          endpoint,
          headers: const {'Accept': 'application/json'},
        ).timeout(const Duration(seconds: 15));
        if (response.statusCode == 200) {
          final remote = _gameObject(
            jsonDecode(utf8.decode(response.bodyBytes)),
          );
          if (remote['questions'] is _GameJson) {
            for (final entry in _gameObject(remote['questions']).entries) {
              records[entry.key] = {
                ...?records[entry.key],
                ..._gameObject(entry.value),
                'id': entry.key,
              };
            }
            return _QuizBank(records, remote['canEdit'] == true, true);
          }
        }
      } on Exception {
        // The bundled bank is available as a read-only reference when disconnected.
      }
      return _QuizBank(records, false, false);
    } on FlutterError {
      return null;
    } on Exception {
      return null;
    }
  }

  void _reloadQuizBank() {
    _quizRequest = null;
    _libraryGameRequest = null;
    _campaignRequest = null;
  }

  Future<String?> _saveQuizRecord(
    _QuizBank bank,
    _CampaignStore? campaign,
    _WasteLibrary? waste,
    _GameJson candidate,
    _GameJson? original, {
    _EducationArtwork? artwork,
  }) async {
    if (_savingQuiz || !bank.canEdit) return 'Editing is unavailable.';
    final id = _quizText(candidate, 'id');
    if (!RegExp(r'^[a-z0-9][a-z0-9_-]{0,79}$').hasMatch(id) ||
        (original == null && bank.records.containsKey(id))) {
      return 'Enter a unique ID using lowercase letters, numbers, hyphens, or underscores.';
    }
    if (_quizText(candidate, 'prompt').isEmpty) {
      return 'Enter a question prompt.';
    }
    _update(() => _savingQuiz = true);
    try {
      if (candidate['status'] == 'Published') {
        final error = await _validateQuizRecord(
          candidate,
          campaign,
          waste,
          hasPreparedImage: artwork != null,
        );
        if (error != null) return error;
      }
      if (!mounted) return 'The console was closed.';
      final record = {
        ...?original,
        ...candidate,
        'version': ((original?['version'] as int?) ?? 0) + 1,
      };
      // Analytics are maintained independently by the service.
      final publication = {...record}..remove('analytics');
      if (campaign != null &&
          (candidate['status'] == 'Published' ||
              original?['status'] == 'Published')) {
        final before = bank.published;
        final after = [
          for (final entry in before)
            if (entry['id'] != id) entry,
          if (candidate['status'] == 'Published') candidate,
        ];
        final usableBefore = campaign.catalog.usableQuizQuestions(before);
        final usableAfter = campaign.catalog.usableQuizQuestions(after);
        for (final level in campaign.levels.where(
          (level) =>
              level.game == _ManagedGame.quiz && level.status == 'Published',
        )) {
          final slots = _quizOptions(_wasteLevelRules(level)['slots']);
          final stage =
              campaign
                      .stage(_quizText(level.current, 'stageId'))
                      ?.values['order']
                  as int? ??
              1;
          if (!_hasEligibleQuizQuestions(
                campaign.catalog,
                slots,
                stage,
                levelId: level.id,
                eligibleQuestions: usableAfter,
              ) &&
              _hasEligibleQuizQuestions(
                campaign.catalog,
                slots,
                stage,
                levelId: level.id,
                eligibleQuestions: usableBefore,
              )) {
            return '${level.title} would have too few eligible published questions.';
          }
        }
      }
      final endpoint = _quizEndpoint;
      final supabase = widget.supabase;
      if (supabase != null) {
        if (artwork != null) {
          try {
            publication['image'] = await artwork.upload(supabase);
          } on Exception {
            return 'The image could not be uploaded. Try saving again.';
          }
        }
        await supabase
            .rpc(
              'ecosort_quiz_save',
              params: {
                'question_id': id,
                'expected_version': original?['version'],
                'question': publication,
              },
            )
            .timeout(const Duration(seconds: 15));
        if (mounted) _update(_reloadQuizBank);
      } else if (endpoint != null) {
        final response = await (widget.quizClient?.patch ?? http.patch)(
          endpoint,
          headers: const {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'questions': {
              id: {
                'expectedVersion': original?['version'],
                'record': publication,
              },
            },
          }),
        ).timeout(const Duration(seconds: 15));
        if (response.statusCode < 200 || response.statusCode >= 300) {
          return 'The service rejected the change. Refresh the question bank before retrying.';
        }
        if (mounted) _update(_reloadQuizBank);
      } else {
        _update(() => bank.records[id] = record);
      }
      return null;
    } on PostgrestException catch (failure) {
      return switch (failure.code) {
        '40001' => 'This question changed. Refresh the question bank before saving again.',
        '42501' => 'Your account does not have permission to save questions.',
        '22023' => failure.message,
        _ => 'The question could not be saved. Try again.',
      };
    } on Exception {
      return 'The question could not be saved. Try again.';
    } finally {
      if (mounted) _update(() => _savingQuiz = false);
    }
  }
}

Future<String?> _validateQuizRecord(
  _GameJson record,
  _CampaignStore? campaign,
  _WasteLibrary? waste, {
  bool hasPreparedImage = false,
}) async {
  final kind = _quizText(record, 'kind');
  final task = _gameObject(record['task']);
  final options = _quizOptions(task['options']);
  final optionIds = options.map((option) => option['id']).toSet();
  final image = _quizText(record, 'image');
  final item = waste?.items[record['itemId']];
  final specimen = item?.active == true && item!.text('image').isNotEmpty;
  if (!_quizFormats.containsKey(kind) ||
      !_quizTopics.containsKey(record['topic']) ||
      !_wasteDifficulties.containsKey(record['difficulty']) ||
      _quizText(record, 'explanation').isEmpty) {
    return 'Select a supported format, topic, and difficulty, and enter an explanation.';
  }
  if (!hasPreparedImage &&
      image.isNotEmpty &&
      !await _verifyWasteImage(image)) {
    return 'Provide a supported question image.';
  }
  if (kind == 'visual' && image.isEmpty && !specimen && !hasPreparedImage) {
    return 'Select a published specimen with an image or provide question artwork.';
  }
  if (kind == 'material' && !specimen) {
    return 'Select a published waste specimen.';
  }
  if (kind == 'material') {
    final category = item!.text('category');
    final material = item.text('material');
    final matchesCategory =
        task['answer'] == category &&
        optionIds.every(_wasteCategories.containsKey);
    final matchesMaterial =
        task['answer'] == material &&
        optionIds.every(_wasteMaterials.containsKey);
    if (!matchesCategory && !matchesMaterial) {
      return 'Use official category or material choices and match the selected specimen.';
    }
  }
  if (kind == 'matching') {
    final answers = _gameObject(task['answers']);
    if (answers.length < 2 ||
        answers.entries.any(
          (entry) =>
              waste?.items[entry.key]?.active != true ||
              waste!.items[entry.key]!.text('image').isEmpty ||
              !optionIds.contains(entry.value),
        )) {
      return 'Match at least two published specimens to supported destinations.';
    }
    final materials = task['materials'] == true;
    if (answers.entries.any(
      (entry) =>
          waste!.items[entry.key]!.text(materials ? 'material' : 'category') !=
          entry.value,
    )) {
      return 'Each destination must match its specimen’s classification.';
    }
  } else if (kind == 'sequence') {
    final steps = _quizOptions(task['steps']);
    final ids = steps.map((step) => step['id']).toSet();
    final orders = _gameList(task['acceptedOrders']);
    if (steps.length < 2 ||
        ids.length != steps.length ||
        orders.isEmpty ||
        orders.any((value) {
          final order = _gameList(value);
          return order.length != ids.length || !order.toSet().containsAll(ids);
        })) {
      return 'Add at least two steps and put each step in the correct order.';
    }
  } else if (options.length < 2 ||
      optionIds.length != options.length ||
      !optionIds.contains(task['answer'])) {
    return 'Enter at least two choices and select the correct answer.';
  }
  final assigned = _campaignIds(record['levelIds']);
  if (assigned.isNotEmpty &&
      (campaign == null ||
          assigned.any((id) {
            final level = campaign.level(id);
            if (level == null || level.game != _ManagedGame.quiz) return true;
            final stage =
                campaign
                        .stage(_quizText(level.current, 'stageId'))
                        ?.values['order']
                    as int? ??
                1;
            return !_quizOptions(
              _gameObject(level.current['settings'])['slots'],
            ).any((slot) => _slotMatchesQuestion(slot, record, stage));
          }))) {
    return 'Assign this question only to levels with a compatible quiz slot.';
  }
  return null;
}

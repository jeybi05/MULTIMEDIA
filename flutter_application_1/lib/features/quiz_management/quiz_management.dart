part of '../../main.dart';

extension _QuizManagementPage on _AdminDashboardState {
  Widget _quizManagementModule(String? section) =>
      FutureBuilder<_CampaignStore?>(
        future: _campaignRequest ??= _loadCampaign(),
        builder: (context, campaignSnapshot) => FutureBuilder<_QuizBank?>(
          future: _quizBank,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting ||
                campaignSnapshot.connectionState == ConnectionState.waiting) {
              return const LinearProgressIndicator(
                semanticsLabel: 'Loading question bank',
              );
            }
            final bank = snapshot.data;
            if (bank == null) {
              return _quizBanner(
                'Question bank unavailable',
                'The question bank could not be loaded.',
                actions: [
                  OutlinedButton.icon(
                    onPressed: () => _update(_reloadQuizBank),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Try again'),
                  ),
                ],
              );
            }
            final campaign = campaignSnapshot.data;
            return switch (section) {
              'Topics' => _quizTopicView(bank),
              'Level Assignments' => _quizLevelView(bank, campaign),
              _ => _quizRoster(bank, campaign),
            };
          },
        ),
      );

  Widget _quizBanner(
    String title,
    String subtitle, {
    List<Widget> actions = const [],
  }) => _PlayerSurface(
    child: Container(
      padding: const EdgeInsets.all(22),
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [Colors.white, Color(0xFFE8F5EB)]),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 18,
        runSpacing: 12,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 7,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.w800,
                  color: _adminRail,
                ),
              ),
              Text(subtitle, style: const TextStyle(color: _adminRailSelected)),
            ],
          ),
          if (actions.isNotEmpty)
            Wrap(spacing: 10, runSpacing: 8, children: actions),
        ],
      ),
    ),
  );

  Widget _quizRoster(_QuizBank bank, _CampaignStore? campaign) {
    const pageSize = 10;
    final query = _quizSearch.text.trim().toLowerCase();
    final questions = bank.records.values
        .where(
          (question) =>
              (_quizTopic == null || question['topic'] == _quizTopic) &&
              (_quizFormat == null || question['kind'] == _quizFormat) &&
              (_quizStatus == null || question['status'] == _quizStatus) &&
              [
                question['id'],
                question['prompt'],
                question['explanation'],
                campaign?.catalog.wasteLibrary?.items[question['itemId']]?.name,
              ].nonNulls.join(' ').toLowerCase().contains(query),
        )
        .toList();
    final page = _quizPage.clamp(
      0,
      questions.isEmpty ? 0 : (questions.length - 1) ~/ pageSize,
    );
    final subset = questions.skip(page * pageSize).take(pageSize);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 15,
      children: [
        _quizBanner(
          'Eco Quiz question bank',
          '${bank.records.length} questions · ${bank.published.length} published · ${_quizFormats.length} formats',
          actions: [
            if (_hasQuizService)
              OutlinedButton.icon(
                onPressed: _savingQuiz ? null : () => _update(_reloadQuizBank),
                icon: const Icon(Icons.refresh),
                label: const Text('Refresh'),
              ),
            FilledButton.icon(
              onPressed: bank.canEdit && !_savingQuiz
                  ? () => _editQuizQuestion()
                  : null,
              icon: const Icon(Icons.add),
              label: const Text('Add Question'),
            ),
          ],
        ),
        if (!_hasQuizService)
          const Text('Demo changes stay in this console session.')
        else if (!bank.connected)
          const Text(
            'The quiz service is unavailable. Showing the bundled reference.',
          ),
        if (_savingQuiz)
          const LinearProgressIndicator(semanticsLabel: 'Saving question'),
        _PlayerSurface(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Wrap(
              spacing: 12,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 260,
                  child: TextField(
                    key: const ValueKey('quiz-search'),
                    controller: _quizSearch,
                    onChanged: (_) => _update(() => _quizPage = 0),
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      labelText: 'Search questions or IDs',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                _quizFilter(
                  'All topics',
                  _quizTopic,
                  _quizTopics,
                  (value) => _quizTopic = value,
                ),
                _quizFilter(
                  'All formats',
                  _quizFormat,
                  _quizFormats,
                  (value) => _quizFormat = value,
                ),
                _quizFilter('All statuses', _quizStatus, {
                  for (final status in _wasteStatuses) status: status,
                }, (value) => _quizStatus = value),
                TextButton(
                  onPressed: () => _update(() {
                    _quizSearch.clear();
                    _quizTopic = _quizFormat = _quizStatus = null;
                    _quizPage = 0;
                  }),
                  child: const Text('Clear filters'),
                ),
              ],
            ),
          ),
        ),
        _PlayerSurface(
          child: Column(
            children: [
              if (questions.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(26),
                  child: Text('No questions match these filters.'),
                ),
              for (final (index, question) in subset.indexed) ...[
                if (index > 0) const Divider(height: 1, color: _border),
                _quizRow(bank, campaign, question),
              ],
            ],
          ),
        ),
        if (questions.isNotEmpty)
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                '${page * pageSize + 1}–${page * pageSize + subset.length} of ${questions.length}',
              ),
              IconButton(
                tooltip: 'Previous questions',
                onPressed: page == 0
                    ? null
                    : () => _update(() => _quizPage = page - 1),
                icon: const Icon(Icons.chevron_left),
              ),
              IconButton(
                tooltip: 'Next questions',
                onPressed: (page + 1) * pageSize >= questions.length
                    ? null
                    : () => _update(() => _quizPage = page + 1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
      ],
    );
  }

  Widget _quizFilter(
    String label,
    String? current,
    Map<String, String> entries,
    ValueChanged<String?> change,
  ) => SizedBox(
    width: 170,
    child: DropdownButtonFormField<String>(
      key: ValueKey((label, current)),
      initialValue: current ?? '',
      isExpanded: true,
      decoration: const InputDecoration(
        border: OutlineInputBorder(),
        isDense: true,
      ),
      items: [
        DropdownMenuItem(value: '', child: Text(label)),
        for (final entry in entries.entries)
          DropdownMenuItem(
            value: entry.key,
            child: Text(entry.value, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (value) => _update(() {
        change(value == '' ? null : value);
        _quizPage = 0;
      }),
    ),
  );

  String _questionImage(_GameJson question, _WasteLibrary? waste) {
    final image = _quizText(question, 'image');
    return image.isNotEmpty
        ? image
        : waste?.items[question['itemId']]?.text('image') ?? '';
  }

  Widget _quizRow(
    _QuizBank bank,
    _CampaignStore? campaign,
    _GameJson question,
  ) {
    final id = _quizText(question, 'id');
    final image = _questionImage(question, campaign?.catalog.wasteLibrary);
    final canEdit = bank.canEdit && !_savingQuiz;
    final status = _quizText(question, 'status');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
      child: Row(
        spacing: 8,
        children: [
          if (image.isNotEmpty)
            _WasteThumbnail(path: image, size: 44)
          else
            const Padding(
              padding: EdgeInsets.all(8),
              child: Icon(
                Icons.quiz_outlined,
                color: _adminRailSelected,
                size: 24,
              ),
            ),
          Expanded(
            child: InkWell(
              onTap: () => _quizInspect(question, campaign),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 5,
                children: [
                  Text(
                    _quizText(question, 'prompt'),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _adminRail,
                    ),
                  ),
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      Text(id),
                      Text(_quizFormats[question['kind']] ?? 'Unknown format'),
                      Text(_quizTopics[question['topic']] ?? 'Unknown topic'),
                      Text(_wasteDifficulties[question['difficulty']] ?? '—'),
                      _WasteStatusBadge(status: status),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (canEdit)
            IconButton(
              tooltip: 'Edit $id',
              onPressed: () => _editQuizQuestion(question),
              icon: const Icon(Icons.edit_outlined, size: 20),
            ),
          PopupMenuButton<String>(
            tooltip: 'Actions for $id',
            onSelected: (action) =>
                _quizAction(action, bank, campaign, question),
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'preview', child: Text('Preview')),
              const PopupMenuItem(
                value: 'performance',
                child: Text('Inspect performance'),
              ),
              if (canEdit) ...[
                const PopupMenuItem(
                  value: 'duplicate',
                  child: Text('Duplicate'),
                ),
                const PopupMenuItem(
                  value: 'assign',
                  child: Text('Edit level assignments'),
                ),
                if (status != 'Published')
                  const PopupMenuItem(value: 'publish', child: Text('Publish')),
                if (status == 'Published')
                  const PopupMenuItem(
                    value: 'unpublish',
                    child: Text('Unpublish'),
                  ),
                if (status != 'Archived')
                  const PopupMenuItem(value: 'archive', child: Text('Archive')),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _editQuizQuestion([_GameJson? source, String? action]) async {
    final bank = await _quizBank;
    final campaign = await (_campaignRequest ??= _loadCampaign());
    final waste = await _wasteLibrary;
    if (!mounted || bank?.canEdit != true || _savingQuiz) return;
    final duplicate = action == 'duplicate';
    final original = duplicate ? null : source;
    await showDialog<void>(
      context: context,
      builder: (_) => _QuizQuestionEditor(
        initial: {
          ...?source,
          if (duplicate) ...{'id': '', 'status': 'Draft'},
          if (action == 'publish') 'status': 'Published',
        }..remove('analytics'),
        existing: original != null,
        campaign: campaign,
        waste: waste,
        initialTab: action == 'assign' ? 2 : 0,
        onSave: (candidate) =>
            _saveQuizRecord(bank!, campaign, waste, candidate, original),
      ),
    );
  }

  Future<void> _quizAction(
    String action,
    _QuizBank bank,
    _CampaignStore? campaign,
    _GameJson question,
  ) async {
    switch (action) {
      case 'preview':
      case 'performance':
        await _quizInspect(
          question,
          campaign,
          analytics: action == 'performance',
        );
      case 'assign':
      case 'duplicate':
      case 'publish':
        await _editQuizQuestion(question, action);
      case 'unpublish':
      case 'archive':
        final title = action == 'archive'
            ? 'Archive question'
            : 'Unpublish question';
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(title),
            content: Text(_quizText(question, 'prompt')),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(title),
              ),
            ],
          ),
        );
        if (!mounted || confirmed != true) return;
        final error = await _saveQuizRecord(
          bank,
          campaign,
          campaign?.catalog.wasteLibrary,
          {...question, 'status': action == 'archive' ? 'Archived' : 'Draft'},
          question,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(error ?? 'Question status updated.')),
          );
        }
    }
  }

  Future<void> _quizInspect(
    _GameJson question,
    _CampaignStore? campaign, {
    bool analytics = false,
  }) => showDialog<void>(
    context: context,
    builder: (context) {
      final waste = campaign?.catalog.wasteLibrary;
      final task = _gameObject(question['task']);
      final data = _gameObject(question['analytics']);
      final attempts = data['attempts'] as int?;
      final correct = data['correct'] as int?;
      final incorrect = data['incorrect'] as int?;
      final image = _questionImage(question, waste);
      final options = {
        for (final option in _quizOptions(task['options']))
          _quizText(option, 'id'): _quizText(option, 'label'),
      };
      final steps = {
        for (final step in _quizOptions(task['steps']))
          _quizText(step, 'id'): _quizText(step, 'label'),
      };
      return AlertDialog(
        title: Text(analytics ? 'Question performance' : 'Question preview'),
        content: SizedBox(
          width: 540,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [
                Text(
                  _quizText(question, 'prompt'),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                if (analytics) ...[
                  if (attempts == null)
                    const Text(
                      'No verified attempt data is available for this question.',
                    )
                  else ...[
                    Text(
                      '$attempts attempts · ${correct ?? '—'} correct · ${incorrect ?? '—'} incorrect',
                    ),
                    if (attempts > 0 && correct != null)
                      Text(
                        '${(correct / attempts * 100).toStringAsFixed(1)}% accuracy',
                      ),
                    const Text(
                      'Common incorrect responses',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    if (_gameList(data['incorrectResponses']).isEmpty)
                      const Text('No response breakdown available.'),
                    for (final row in _quizOptions(data['incorrectResponses']))
                      Text('${row['label']} · ${row['count']}'),
                  ],
                ] else ...[
                  if (image.isNotEmpty) _WasteThumbnail(path: image, size: 104),
                  if (task['answers'] is _GameJson)
                    for (final entry in _gameObject(task['answers']).entries)
                      Text(
                        '${waste?.items[entry.key]?.name ?? entry.key} → ${options[entry.value] ?? 'Unassigned'}',
                      )
                  else if (steps.isNotEmpty)
                    for (final order in _gameList(task['acceptedOrders']))
                      Text(
                        _campaignIds(order)
                            .map((id) => steps[id] ?? id)
                            .join(' → '),
                      )
                  else
                    for (final entry in options.entries)
                      Row(
                        spacing: 8,
                        children: [
                          Icon(
                            entry.key == task['answer']
                                ? Icons.check_circle_outline
                                : Icons.circle_outlined,
                            size: 18,
                            color: entry.key == task['answer']
                                ? _accent
                                : _muted,
                          ),
                          Expanded(child: Text(entry.value)),
                        ],
                      ),
                  if (_quizText(question, 'explanation').isNotEmpty)
                    _WasteCell(
                      title: 'Explanation',
                      detail: _quizText(question, 'explanation'),
                    ),
                  if (_quizText(question, 'reference').isNotEmpty)
                    _WasteCell(
                      title: 'Educational reference',
                      detail: _quizText(question, 'reference'),
                    ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      );
    },
  );

  Widget _quizTopicView(_QuizBank bank) {
    final missed =
        bank.records.values
            .where(
              (question) =>
                  (_gameObject(question['analytics'])['incorrect'] as int? ??
                      0) >
                  0,
            )
            .toList()
          ..sort(
            (a, b) => (_gameObject(b['analytics'])['incorrect'] as int)
                .compareTo(_gameObject(a['analytics'])['incorrect'] as int),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 15,
      children: [
        _quizBanner(
          'Quiz topics',
          'Browse the question bank by learning topic.',
        ),
        _PlayerSurface(
          child: Column(
            children: [
              for (final topic in _quizTopics.entries)
                ListTile(
                  title: Text(topic.value),
                  subtitle: Text(
                    '${bank.published.where((question) => question['topic'] == topic.key).length} published questions',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    _quizSearch.clear();
                    _quizTopic = topic.key;
                    _quizFormat = _quizStatus = null;
                    _quizPage = 0;
                    _openAdminSection(_AdminModule.quiz, 'Question Bank');
                  },
                ),
            ],
          ),
        ),
        _PlayerSurface(
          child: Column(
            children: [
              const ListTile(title: Text('Frequently missed questions')),
              if (missed.isEmpty)
                const ListTile(
                  subtitle: Text(
                    'No verified incorrect-answer records are available.',
                  ),
                ),
              for (final question in missed.take(5))
                ListTile(
                  title: Text(_quizText(question, 'prompt')),
                  subtitle: Text(
                    '${_gameObject(question['analytics'])['incorrect']} incorrect attempts',
                  ),
                  onTap: () => _quizInspect(question, null, analytics: true),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _quizLevelView(_QuizBank bank, _CampaignStore? campaign) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 15,
    children: [
      _quizBanner(
        'Quiz level assignments',
        'Review the published questions eligible for each level.',
      ),
      if (campaign == null)
        const Text('The campaign is unavailable.')
      else
        _PlayerSurface(
          child: Column(
            children: [
              for (final level in campaign.levels.where(
                (level) => level.game == _ManagedGame.quiz,
              ))
                _quizLevelAssignments(bank, campaign, level),
            ],
          ),
        ),
    ],
  );

  Widget _quizLevelAssignments(
    _QuizBank bank,
    _CampaignStore campaign,
    _CampaignLevelRecord level,
  ) {
    final stage =
        campaign.stage(_quizText(level.current, 'stageId'))?.values['order']
            as int? ??
        1;
    final slots = _quizOptions(_wasteLevelRules(level)['slots']);
    final eligible = campaign.catalog
        .usableQuizQuestions(bank.published)
        .where(
          (question) =>
              _quizAssigned(question, level.id) &&
              slots.any((slot) => _slotMatchesQuestion(slot, question, stage)),
        )
        .toList();
    return ExpansionTile(
      title: Text('${level.number}. ${level.title}'),
      subtitle: Text(
        '${eligible.length} eligible published questions · ${slots.length} round slots',
      ),
      children: [
        if (eligible.isEmpty)
          const ListTile(title: Text('No eligible published questions.')),
        for (final question in eligible) _quizRow(bank, campaign, question),
      ],
    );
  }
}

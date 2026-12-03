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
    List<(String, String)> metrics = const [],
    String mascotAsset = 'assets/expedition/games/mascot-scientist.png',
  }) => _GameCinematicHero(
    eyebrow: 'ECO QUIZ EDUCATIONAL REPOSITORY',
    title: title,
    description: subtitle,
    gradientColors: _GameThemeSpec.of(_ManagedGame.quiz).gradientColors,
    accent: _GameThemeSpec.of(_ManagedGame.quiz).accent,
    backdropAsset: 'assets/expedition/games/quiz-lab.jpg',
    mascotAsset: mascotAsset,
    bannerArt: 'assets/expedition/games/quiz-lab.jpg',
    badges: [
      _GameSourceBadge(
        label: _hasQuizService
            ? 'Quiz service configured'
            : 'Bundled mobile bank · Session-local edits',
        color: _adminGold,
        icon: _hasQuizService ? Icons.cloud_done_outlined : Icons.laptop_mac_rounded,
      ),
    ],
    metrics: metrics,
    actions: actions,
  );

  static IconData _quizFormatIcon(String kind) => switch (kind) {
    'visual' => Icons.image_search_rounded,
    'material' => Icons.category_rounded,
    'truth' => Icons.rule_rounded,
    'scenario' => Icons.explore_rounded,
    'matching' => Icons.compare_arrows_rounded,
    'sequence' => Icons.format_list_numbered_rounded,
    _ => Icons.quiz_outlined,
  };

  static Color _quizFormatColor(String kind) => switch (kind) {
    'visual' => const Color(0xFF6541A2),
    'material' => const Color(0xFF0E7452),
    'truth' => const Color(0xFF2563EB),
    'scenario' => const Color(0xFFC2590A),
    'matching' => const Color(0xFF0891B2),
    'sequence' => const Color(0xFFB45309),
    _ => _playerViolet,
  };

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
      spacing: 16,
      children: [
        _quizBanner(
          'Eco Quiz question bank',
          '${bank.records.length} questions · ${bank.published.length} published · ${_quizFormats.length} formats',
          metrics: [
            ('Total questions', '${bank.records.length}'),
            ('Bundled published', '${bank.published.length}'),
            ('Formats', '${_quizFormats.length}'),
            ('Topics', '${_quizTopics.length}'),
          ],
          actions: [
            if (_hasQuizService)
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(color: Colors.white.withValues(alpha: .35)),
                ),
                onPressed: _savingQuiz ? null : () => _update(_reloadQuizBank),
                icon: const Icon(Icons.refresh),
                label: const Text('Refresh'),
              ),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: _adminGold,
                foregroundColor: const Color(0xFF1F1630),
              ),
              onPressed: bank.canEdit && !_savingQuiz
                  ? () => _editQuizQuestion()
                  : null,
              icon: const Icon(Icons.add),
              label: const Text(
                'Add Question',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        _GameEqualGrid(
          desktopColumns: 4,
          tabletColumns: 2,
          desktopBreakpoint: 960,
          tabletBreakpoint: 520,
          gap: 12,
          children: [
            _GameKpiCard(
              label: 'Total questions',
              value: '${bank.records.length}',
              icon: Icons.quiz_rounded,
              color: _playerViolet,
              subtitle: 'Bundled mobile catalog',
            ),
            _GameKpiCard(
              label: 'Published questions',
              value: '${bank.published.length}',
              icon: Icons.verified_rounded,
              color: _playerJade,
              subtitle: bank.connected && _hasQuizService
                  ? 'Remote service'
                  : 'Bundled active state',
            ),
            _GameKpiCard(
              label: 'Question formats',
              value: '${_quizFormats.length}',
              icon: Icons.category_rounded,
              color: _playerGold,
            ),
            _GameKpiCard(
              label: 'Learning topics',
              value: '${_quizTopics.length}',
              icon: Icons.menu_book_rounded,
              color: _playerTeal,
            ),
          ],
        ),
        if (!_hasQuizService)
          _gameNotice(
            icon: Icons.info_outline_rounded,
            child: const Text('Demo changes stay in this console session.'),
          )
        else if (!bank.connected)
          _gameNotice(
            icon: Icons.cloud_off_outlined,
            child: const Text(
              'The quiz service is unavailable. Showing the bundled reference.',
            ),
          ),
        if (_savingQuiz)
          const LinearProgressIndicator(semanticsLabel: 'Saving question'),
        _PlayerPanelSurface(
          tint: _playerViolet,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Wrap(
              spacing: 12,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 280,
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
                TextButton.icon(
                  onPressed: () => _update(() {
                    _quizSearch.clear();
                    _quizTopic = _quizFormat = _quizStatus = null;
                    _quizPage = 0;
                  }),
                  icon: const Icon(Icons.clear_all_rounded, size: 18),
                  label: const Text('Clear filters'),
                ),
                Text(
                  '${questions.length} matching',
                  style: const TextStyle(
                    color: _muted,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
        ),
        _PlayerPanelSurface(
          child: Column(
            children: [
              if (questions.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(28),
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
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: _muted,
                ),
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
    width: 175,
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
    final kind = _quizText(question, 'kind');
    final image = _questionImage(question, campaign?.catalog.wasteLibrary);
    final canEdit = bank.canEdit && !_savingQuiz;
    final status = _quizText(question, 'status');
    final kindColor = _quizFormatColor(kind);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        spacing: 12,
        children: [
          if (image.isNotEmpty)
            _WasteThumbnail(path: image, size: 50)
          else
            _PlayerEmblem(_quizFormatIcon(kind), kindColor, size: 42),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => _quizInspect(question, campaign),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  Text(
                    _quizText(question, 'prompt'),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _adminRail,
                      fontSize: 14.5,
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _GameSourceBadge(
                        label: id,
                        color: _muted,
                        icon: Icons.tag_rounded,
                      ),
                      _GameSourceBadge(
                        label: _quizFormats[kind] ?? 'Unknown format',
                        color: kindColor,
                        icon: _quizFormatIcon(kind),
                      ),
                      _GameSourceBadge(
                        label: _quizTopics[question['topic']] ?? 'Unknown topic',
                        color: _playerTeal,
                        icon: Icons.menu_book_outlined,
                      ),
                      Text(
                        _wasteDifficulties[question['difficulty']] ?? '—',
                        style: const TextStyle(
                          color: _muted,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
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
                if (widget.supabase != null)
                  const PopupMenuItem(value: 'history', child: Text('Version history')),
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
        database: widget.supabase,
        initialTab: action == 'assign' ? 2 : 0,
        onSave: (candidate, artwork) =>
            _saveQuizRecord(bank!, campaign, waste, candidate, original, artwork: artwork),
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
      case 'history':
        await _quizHistory(question, bank, campaign);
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
          {
            ...question,
            'status': action == 'archive' ? 'Archived' : 'Draft',
            if (action == 'unpublish' && widget.supabase != null) '_withdraw': true,
          },
          question,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(error ?? 'Question status updated.')),
          );
        }
    }
  }

  Future<void> _quizHistory(
    _GameJson question, _QuizBank bank, _CampaignStore? campaign,
  ) async {
    final database = widget.supabase;
    if (database == null) return;
    try {
      final versions = _quizOptions(await database.rpc('ecosort_quiz_admin_history', params: {
        'question_key': question['id'],
      }).timeout(const Duration(seconds: 15)));
      if (!mounted) return;
      final snapshot = await showDialog<_GameJson>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Published question versions'),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (versions.isEmpty) const Text('No publish history recorded yet.'),
                  for (final version in versions)
                    ListTile(
                      title: Text('Version ${version['version']}'),
                      subtitle: Text(_quizText(_gameObject(version['record']), 'prompt')),
                      trailing: TextButton(
                        onPressed: () => Navigator.pop(context, _gameObject(version['record'])),
                        child: const Text('Publish this version'),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
      if (snapshot == null || !mounted) return;
      final error = await _saveQuizRecord(bank, campaign, campaign?.catalog.wasteLibrary, {
        ...snapshot, 'id': question['id'], 'status': 'Published',
      }, question);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error ?? 'Question version restored as a new release.')),
        );
      }
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Question history could not be loaded.')),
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
      final kind = _quizText(question, 'kind');
      final options = {
        for (final option in _quizOptions(task['options']))
          _quizText(option, 'id'): _quizText(option, 'label'),
      };
      final steps = {
        for (final step in _quizOptions(task['steps']))
          _quizText(step, 'id'): _quizText(step, 'label'),
      };
      return AlertDialog(
        title: Row(
          spacing: 10,
          children: [
            _PlayerEmblem(
              analytics ? Icons.analytics_outlined : _quizFormatIcon(kind),
              _quizFormatColor(kind),
              size: 34,
            ),
            Expanded(
              child: Text(
                analytics ? 'Question performance' : 'Question preview',
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 580,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _GameSourceBadge(
                      label: _quizFormats[kind] ?? kind,
                      color: _quizFormatColor(kind),
                      icon: _quizFormatIcon(kind),
                    ),
                    _GameSourceBadge(
                      label: _quizTopics[question['topic']] ?? 'Topic',
                      color: _playerTeal,
                      icon: Icons.menu_book_outlined,
                    ),
                    _GameSourceBadge(
                      label: _quizText(question, 'id'),
                      color: _muted,
                      icon: Icons.tag_rounded,
                    ),
                  ],
                ),
                Text(
                  _quizText(question, 'prompt'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: _adminRail,
                  ),
                ),
                if (analytics) ...[
                  if (attempts == null)
                    const _GameUnavailableCard(
                      title: 'Performance data unavailable',
                      message:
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
                  if (image.isNotEmpty) _WasteThumbnail(path: image, size: 112),
                  if (task['answers'] is _GameJson)
                    for (final entry in _gameObject(task['answers']).entries)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF6F9F7),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: _border),
                        ),
                        child: Text(
                          '${waste?.items[entry.key]?.name ?? entry.key} → ${options[entry.value] ?? 'Unassigned'}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      )
                  else if (steps.isNotEmpty)
                    for (final order in _gameList(task['acceptedOrders']))
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF6F9F7),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: _border),
                        ),
                        child: Text(
                          _campaignIds(order)
                              .map((id) => steps[id] ?? id)
                              .join(' → '),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      )
                  else
                    for (final entry in options.entries)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: entry.key == task['answer']
                              ? const Color(0xFFEAF7EE)
                              : const Color(0xFFF7F9F8),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: entry.key == task['answer']
                                ? _accent.withValues(alpha: .45)
                                : _border,
                          ),
                        ),
                        child: Row(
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
                            Expanded(
                              child: Text(
                                entry.value,
                                style: TextStyle(
                                  fontWeight: entry.key == task['answer']
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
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
    const topicMeta = {
      'sorting': (
        Icons.delete_sweep_rounded,
        Color(0xFFC2590A),
        'Waste classification rules across Biodegradable, Recyclable, Residual, and Special Waste.',
      ),
      'materials': (
        Icons.recycling_rounded,
        Color(0xFF2563EB),
        'Recovery pathways for paper, plastic, glass, and metal streams.',
      ),
      'organics': (
        Icons.compost_rounded,
        Color(0xFF16A34A),
        'Composting, food scraps, garden trimmings, and organic decomposition.',
      ),
      'special': (
        Icons.battery_alert_rounded,
        Color(0xFFB33939),
        'Safe handling of batteries, electronics, bulbs, and hazardous household waste.',
      ),
      'prevention': (
        Icons.eco_rounded,
        Color(0xFF0E7452),
        'Source reduction, reusable containers, and avoiding single-use waste.',
      ),
      'coast': (
        Icons.water_rounded,
        Color(0xFF0891B2),
        'Coastal cleanup, waterway protection, and marine litter prevention.',
      ),
      'collection': (
        Icons.local_shipping_rounded,
        Color(0xFF6541A2),
        'Community collection systems, drop-off stations, and MRF sorting.',
      ),
    };
    final totalPublished = bank.published.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        _quizBanner(
          'Quiz topics',
          'Browse the question bank by learning topic.',
          mascotAsset: 'assets/expedition/players/records.webp',
          metrics: [
            ('Learning topics', '${_quizTopics.length}'),
            ('Published questions', '$totalPublished'),
          ],
        ),
        _GameEqualGrid(
          desktopColumns: 4,
          tabletColumns: 2,
          desktopBreakpoint: 1100,
          tabletBreakpoint: 580,
          gap: 14,
          children: [
            for (final topic in _quizTopics.entries)
              Builder(
                builder: (context) {
                  final (icon, color, desc) =
                      topicMeta[topic.key] ??
                      (Icons.menu_book_rounded, _playerTeal, '');
                  final count = bank.published
                      .where((question) => question['topic'] == topic.key)
                      .length;
                  return _PlayerPanelSurface(
                    tint: color,
                    child: Padding(
                      padding: const EdgeInsets.all(15),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 10,
                        children: [
                          Row(
                            spacing: 10,
                            children: [
                              _PlayerEmblem(icon, color, size: 38),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      topic.value,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: _adminRail,
                                        fontSize: 15,
                                      ),
                                    ),
                                    Text(
                                      '$count published questions',
                                      style: TextStyle(
                                        color: color,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          Text(
                            desc,
                            style: const TextStyle(
                              color: _muted,
                              fontSize: 12.5,
                              height: 1.4,
                            ),
                          ),
                          const _GameCardSpacer(),
                          OutlinedButton.icon(
                            onPressed: () {
                              _quizSearch.clear();
                              _quizTopic = topic.key;
                              _quizFormat = _quizStatus = null;
                              _quizPage = 0;
                              _openAdminSection(
                                _AdminModule.quiz,
                                'Question Bank',
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: color,
                              side: BorderSide(
                                color: color.withValues(alpha: .35),
                              ),
                            ),
                            icon: const Icon(Icons.chevron_right, size: 17),
                            label: const Text('View questions'),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
        _PlayerPanels([
          _PlayerAnalyticsPanel(
            title: const _PlayerPanelTitle(
              'Question distribution by topic',
              Icons.bar_chart_rounded,
              subtitle: 'Catalog composition (not player performance)',
              color: _playerViolet,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                for (final topic in _quizTopics.entries)
                  Builder(
                    builder: (context) {
                      final count = bank.published
                          .where((q) => q['topic'] == topic.key)
                          .length;
                      final ratio = totalPublished == 0
                          ? 0.0
                          : count / totalPublished;
                      final color = topicMeta[topic.key]?.$2 ?? _playerTeal;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 4,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                topic.value,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                '$count (${(ratio * 100).round()}%)',
                                style: const TextStyle(
                                  color: _muted,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: ratio,
                              minHeight: 8,
                              backgroundColor: const Color(0xFFEAF0EC),
                              color: color,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
              ],
            ),
          ),
          _PlayerAnalyticsPanel(
            title: const _PlayerPanelTitle(
              'Frequently missed questions',
              Icons.report_problem_outlined,
              subtitle: 'Requires verified online or synchronized attempt records',
              color: _playerRed,
            ),
            child: missed.isEmpty
                ? const _GameUnavailableCard(
                    title: 'No verified incorrect-answer records are available.',
                    message:
                        'Catalog definitions do not include player attempt history. Connect verified online quiz analytics to inspect common mistakes.',
                    icon: Icons.analytics_outlined,
                    accent: _playerViolet,
                  )
                : Column(
                    children: [
                      for (final question in missed.take(5))
                        ListTile(
                          title: Text(_quizText(question, 'prompt')),
                          subtitle: Text(
                            '${_gameObject(question['analytics'])['incorrect']} incorrect attempts',
                          ),
                          onTap: () =>
                              _quizInspect(question, null, analytics: true),
                        ),
                    ],
                  ),
          ),
        ], flex: const [3, 2]),
      ],
    );
  }

  Widget _quizLevelView(_QuizBank bank, _CampaignStore? campaign) {
    final quizLevels = campaign?.levels
        .where((level) => level.game == _ManagedGame.quiz)
        .toList() ??
        const [];
    final quizStages = campaign?.stages
        .where((stage) => stage.game == _ManagedGame.quiz)
        .toList() ??
        const [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        _quizBanner(
          'Quiz level assignments',
          'Review the published questions eligible for each level.',
          mascotAsset: 'assets/expedition/shop/mascot-rainforest.png',
          metrics: [
            ('Quiz stages', '${quizStages.length}'),
            ('Quiz levels', '${quizLevels.length}'),
            ('Unique questions', '${bank.published.length}'),
            ('Formats', '${_quizFormats.length}'),
          ],
        ),
        if (campaign == null)
          const Text('The campaign is unavailable.')
        else
          for (final stage in quizStages)
            _PlayerPanelSurface(
              tint: _playerViolet,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 10,
                  children: [
                    Row(
                      spacing: 12,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.asset(
                            stage.values['banner'].toString(),
                            width: 72,
                            height: 44,
                            fit: BoxFit.cover,
                            excludeFromSemantics: true,
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Stage ${stage.values['order']} · ${stage.name}',
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: _adminRail,
                                ),
                              ),
                              Text(
                                stage.values['description']?.toString() ?? '',
                                style: const TextStyle(
                                  color: _muted,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 1, color: _border),
                    for (final level in quizLevels.where(
                      (l) => l.stageId == stage.id,
                    ))
                      _quizLevelAssignments(bank, campaign, level),
                  ],
                ),
              ),
            ),
      ],
    );
  }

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
      title: Text(
        '${level.number}. ${level.title}',
        style: const TextStyle(fontWeight: FontWeight.w700, color: _adminRail),
      ),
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

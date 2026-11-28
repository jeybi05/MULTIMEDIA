part of '../../main.dart';

class _QuizQuestion {
  const _QuizQuestion({
    required this.id,
    required this.prompt,
    required this.reasoning,
    required this.type,
    required this.topic,
    required this.answer,
    required this.difficulty,
    required this.status,
  });

  final int id;
  final String prompt;
  final String reasoning;
  final String type;
  final String topic;
  final String answer;
  final String difficulty;
  final String status;
}

class _QuizQuestionBank {
  final List<_QuizQuestion> questions = [
    const _QuizQuestion(
      id: 6,
      prompt: 'During a community clean-up, you discover a broken fluorescent tube light. What safety protocol should you follow?',
      reasoning: 'Fluorescent bulbs contain toxic mercury vapor and require careful handling.',
      type: 'Scenario-Based',
      topic: 'Hazardous Waste',
      answer: 'Key: B',
      difficulty: 'Hard',
      status: 'Published',
    ),
    const _QuizQuestion(
      id: 5,
      prompt: 'Multi-layer metallic sachet wrappers (such as coffee 3-in-1 packets) can be easily melted down in standard plastic recycling facilities.',
      reasoning: 'False. Multi-material sachets combine bonded plastic and foil layers.',
      type: 'True or False',
      topic: 'Material Literacy',
      answer: 'Key: B',
      difficulty: 'Medium',
      status: 'Published',
    ),
    const _QuizQuestion(
      id: 4,
      prompt: 'What is the most critical preparation step before placing plastic beverage bottles into the recycling bin?',
      reasoning: 'Rinsing removes beverage residue that can contaminate recycled material.',
      type: 'Multiple Choice',
      topic: 'Recycling Best Practice',
      answer: 'Key: A',
      difficulty: 'Easy',
      status: 'Published',
    ),
    const _QuizQuestion(
      id: 3,
      prompt: 'You just replaced the AA alkaline batteries in your television remote. What is the safest way to dispose of them?',
      reasoning: 'Batteries contain toxic heavy metals and should go to a special collection point.',
      type: 'Scenario-Based',
      topic: 'Special Waste',
      answer: 'Key: C',
      difficulty: 'Medium',
      status: 'Published',
    ),
    const _QuizQuestion(
      id: 2,
      prompt: 'A greasy pizza box soaked with melted cheese should be placed in the blue recyclable bin.',
      reasoning: 'Grease and oil severely contaminate paper recycling streams.',
      type: 'True or False',
      topic: 'Contamination',
      answer: 'Key: B',
      difficulty: 'Easy',
      status: 'Published',
    ),
    const _QuizQuestion(
      id: 1,
      prompt: 'Which bin color is universally designated in EcoSort for biodegradable organic waste?',
      reasoning:
          'The green bin is designated for compostable organic materials.',
      type: 'Multiple Choice',
      topic: 'Bin Standards',
      answer: 'Key: B',
      difficulty: 'Easy',
      status: 'Published',
    ),
  ];

  String searchInput = '';
  String appliedSearch = '';
  String typeSelection = 'All Question Types';
  String appliedType = 'All Question Types';
  String difficultySelection = 'All Difficulties';
  String appliedDifficulty = 'All Difficulties';
  String statusSelection = 'All Statuses';
  String appliedStatus = 'All Statuses';
  int nextId = 7;
}

extension _QuizManagementPage on _AdminDashboardState {
  Widget _quizManagementModule() {
    final bank = _quizQuestionBank;
    final query = bank.appliedSearch.trim().toLowerCase();
    final questions = bank.questions.where((question) {
      final matchesSearch =
          query.isEmpty ||
          '${question.prompt} ${question.reasoning} ${question.topic}'
              .toLowerCase()
              .contains(query);
      final matchesType =
          bank.appliedType == 'All Question Types' ||
          question.type == bank.appliedType;
      final matchesDifficulty =
          bank.appliedDifficulty == 'All Difficulties' ||
          question.difficulty == bank.appliedDifficulty;
      final matchesStatus =
          bank.appliedStatus == 'All Statuses' ||
          question.status == bank.appliedStatus;
      return matchesSearch && matchesType && matchesDifficulty && matchesStatus;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _quizHeader(),
        const SizedBox(height: 18),
        _quizMetrics(bank.questions),
        const SizedBox(height: 16),
        _quizFilters(),
        const SizedBox(height: 16),
        _quizTable(questions),
      ],
    );
  }

  Widget _quizHeader() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final title = const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.circle, size: 6, color: _accent),
                SizedBox(width: 6),
                Text(
                  'CONTENT · ECO QUIZ QUESTION BANK',
                  style: TextStyle(
                    color: _accent,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .6,
                  ),
                ),
              ],
            ),
            SizedBox(height: 7),
            Text(
              'Turn segregation knowledge into lasting habit.',
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
            ),
            SizedBox(height: 4),
            Text(
              'Manage multiple choice, true/false, and scenario challenges that test material literacy, contamination, and handling safety.',
              style: TextStyle(color: _muted, fontSize: 9),
            ),
          ],
        );
        final addButton = FilledButton.icon(
          onPressed: () => _editQuizQuestion(),
          icon: const Icon(Icons.add_rounded, size: 14),
          label: const Text('Add Question'),
          style: FilledButton.styleFrom(
            backgroundColor: _accent,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            textStyle: const TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
        );
        return constraints.maxWidth < 650
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [title, const SizedBox(height: 10), addButton],
              )
            : Row(
                children: [
                  Expanded(child: title),
                  addButton,
                ],
              );
      },
    );
  }

  Widget _quizMetrics(List<_QuizQuestion> questions) {
    final metrics = [
      _QuizSummaryMetric(
        value: '${questions.length}',
        label: 'Total Questions in Bank',
        tag: 'Total',
        icon: Icons.quiz_outlined,
        color: const Color(0xFF4382E8),
        background: const Color(0xFFEAF1FF),
      ),
      _QuizSummaryMetric(
        value: '${questions.where((q) => q.status == 'Published').length}',
        label: 'Published to Mobile App',
        tag: 'Active',
        icon: Icons.check_circle_rounded,
        color: _accent,
        background: const Color(0xFFE7F4E9),
      ),
      _QuizSummaryMetric(
        value: '${questions.where((q) => q.status == 'Draft').length}',
        label: 'Questions in Draft Review',
        tag: 'Drafts',
        icon: Icons.edit_note_rounded,
        color: const Color(0xFFF39A20),
        background: const Color(0xFFFFF2E3),
      ),
      _QuizSummaryMetric(
        value: '${questions.where((q) => q.type == 'Multiple Choice').length}',
        label: 'Multiple Choice Challenges',
        tag: 'Format',
        icon: Icons.checklist_rounded,
        color: const Color(0xFF9A62CF),
        background: const Color(0xFFF2EAFE),
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth < 600 ? 2 : 4;
        const spacing = 10.0;
        final width =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final metric in metrics)
              SizedBox(
                width: width,
                child: _QuizSummaryCard(metric: metric),
              ),
          ],
        );
      },
    );
  }

  Widget _quizFilters() {
    final bank = _quizQuestionBank;
    final search = TextField(
      key: const ValueKey('quiz-search'),
      onChanged: (value) => bank.searchInput = value,
      onSubmitted: (_) => _applyQuizFilters(),
      decoration: _featureSearchDecoration(
        'Search questions, topics, or explanations...',
      ),
    );
    final types = _FeatureFilterDropdown(
      key: const ValueKey('quiz-type-filter'),
      value: bank.typeSelection,
      items: const [
        'All Question Types',
        'Multiple Choice',
        'True or False',
        'Scenario-Based',
      ],
      onChanged: (value) => _update(() => bank.typeSelection = value),
    );
    final difficulties = _FeatureFilterDropdown(
      value: bank.difficultySelection,
      items: const ['All Difficulties', 'Easy', 'Medium', 'Hard'],
      onChanged: (value) => _update(() => bank.difficultySelection = value),
    );
    final statuses = _FeatureFilterDropdown(
      value: bank.statusSelection,
      items: const ['All Statuses', 'Published', 'Draft'],
      onChanged: (value) => _update(() => bank.statusSelection = value),
    );
    final filter = _featureFilterButton(_applyQuizFilters);

    return _featureFilterPanel(
      LayoutBuilder(
        builder: (context, constraints) => constraints.maxWidth < 1050
            ? Column(
                children: [
                  Row(
                    children: [
                      Expanded(flex: 3, child: search),
                      const SizedBox(width: 7),
                      Expanded(flex: 2, child: types),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      Expanded(child: difficulties),
                      const SizedBox(width: 7),
                      Expanded(child: statuses),
                      const SizedBox(width: 7),
                      SizedBox(width: 78, child: filter),
                    ],
                  ),
                ],
              )
            : Row(
                children: [
                  Expanded(flex: 4, child: search),
                  const SizedBox(width: 7),
                  Expanded(flex: 3, child: types),
                  const SizedBox(width: 7),
                  Expanded(flex: 2, child: difficulties),
                  const SizedBox(width: 7),
                  Expanded(flex: 2, child: statuses),
                  const SizedBox(width: 7),
                  SizedBox(width: 78, child: filter),
                ],
              ),
      ),
    );
  }

  Widget _quizTable(List<_QuizQuestion> questions) {
    return _featureTable(
      width: 1180,
      header: const _QuizTableHeader(),
      rows: [
        for (final question in questions)
          _QuizTableRow(
            question: question,
            onEdit: () => _editQuizQuestion(question),
            onDelete: () => _deleteQuizQuestion(question),
          ),
      ],
      isEmpty: questions.isEmpty,
    );
  }

  void _applyQuizFilters() {
    final bank = _quizQuestionBank;
    _update(() {
      bank.appliedSearch = bank.searchInput;
      bank.appliedType = bank.typeSelection;
      bank.appliedDifficulty = bank.difficultySelection;
      bank.appliedStatus = bank.statusSelection;
    });
  }

  Future<void> _editQuizQuestion([_QuizQuestion? existing]) async {
    final bank = _quizQuestionBank;
    var prompt = existing?.prompt ?? '';
    var reasoning = existing?.reasoning ?? '';
    var topic = existing?.topic ?? '';
    var type = existing?.type ?? 'Multiple Choice';
    var answer = existing?.answer ?? 'Key: A';
    var difficulty = existing?.difficulty ?? 'Easy';
    var status = existing?.status ?? 'Published';
    var validationMessage = '';
    final result = await showDialog<_QuizQuestion>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Add Quiz Question' : 'Edit Question'),
          content: SizedBox(
            width: 500,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    key: const ValueKey('quiz-question-prompt'),
                    initialValue: prompt,
                    onChanged: (value) => prompt = value,
                    minLines: 2,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Question prompt',
                      alignLabelWithHint: true,
                    ),
                  ),
                  TextFormField(
                    key: const ValueKey('quiz-question-reasoning'),
                    initialValue: reasoning,
                    onChanged: (value) => reasoning = value,
                    minLines: 2,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Answer explanation',
                      alignLabelWithHint: true,
                    ),
                  ),
                  TextFormField(
                    key: const ValueKey('quiz-question-topic'),
                    initialValue: topic,
                    onChanged: (value) => topic = value,
                    decoration: const InputDecoration(labelText: 'Topic'),
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: type,
                    decoration: const InputDecoration(
                      labelText: 'Question type',
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'Multiple Choice',
                        child: Text('Multiple Choice'),
                      ),
                      DropdownMenuItem(
                        value: 'True or False',
                        child: Text('True or False'),
                      ),
                      DropdownMenuItem(
                        value: 'Scenario-Based',
                        child: Text('Scenario-Based'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) setDialogState(() => type = value);
                    },
                  ),
                  TextFormField(
                    key: const ValueKey('quiz-question-answer'),
                    initialValue: answer,
                    onChanged: (value) => answer = value,
                    decoration: const InputDecoration(
                      labelText: 'Correct answer label',
                      hintText: 'Key: A',
                    ),
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: difficulty,
                    decoration: const InputDecoration(labelText: 'Difficulty'),
                    items: const [
                      DropdownMenuItem(value: 'Easy', child: Text('Easy')),
                      DropdownMenuItem(value: 'Medium', child: Text('Medium')),
                      DropdownMenuItem(value: 'Hard', child: Text('Hard')),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => difficulty = value);
                      }
                    },
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: status,
                    decoration: const InputDecoration(labelText: 'Status'),
                    items: const [
                      DropdownMenuItem(
                        value: 'Published',
                        child: Text('Published'),
                      ),
                      DropdownMenuItem(value: 'Draft', child: Text('Draft')),
                    ],
                    onChanged: (value) {
                      if (value != null) setDialogState(() => status = value);
                    },
                  ),
                  if (validationMessage.isNotEmpty)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        validationMessage,
                        style: const TextStyle(
                          color: Color(0xFFB3261E),
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (prompt.trim().isEmpty ||
                    reasoning.trim().isEmpty ||
                    topic.trim().isEmpty ||
                    answer.trim().isEmpty) {
                  setDialogState(
                    () => validationMessage = 'Complete all question fields.',
                  );
                  return;
                }
                Navigator.pop(
                  dialogContext,
                  _QuizQuestion(
                    id: existing?.id ?? bank.nextId,
                    prompt: prompt.trim(),
                    reasoning: reasoning.trim(),
                    type: type,
                    topic: topic.trim(),
                    answer: answer.trim(),
                    difficulty: difficulty,
                    status: status,
                  ),
                );
              },
              child: Text(existing == null ? 'Add Question' : 'Save Changes'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || result == null) return;
    if (existing == null) {
      _update(() {
        bank.questions.insert(0, result);
        bank.nextId++;
      });
    } else {
      final index = bank.questions.indexWhere((q) => q.id == existing.id);
      if (index == -1) return;
      _update(() => bank.questions[index] = result);
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Question #${result.id} saved.')));
  }

  Future<void> _deleteQuizQuestion(_QuizQuestion question) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete question?'),
        content: Text(
          'Remove question #${question.id} from the question bank?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFB3261E),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    _update(
      () => _quizQuestionBank.questions.removeWhere((q) => q.id == question.id),
    );
  }
}

class _QuizSummaryMetric {
  const _QuizSummaryMetric({
    required this.value,
    required this.label,
    required this.tag,
    required this.icon,
    required this.color,
    required this.background,
  });

  final String value;
  final String label;
  final String tag;
  final IconData icon;
  final Color color;
  final Color background;
}

class _QuizSummaryCard extends StatelessWidget {
  const _QuizSummaryCard({required this.metric});

  final _QuizSummaryMetric metric;

  @override
  Widget build(BuildContext context) => Container(
    height: 86,
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: _surface,
      border: Border.all(color: _border),
      borderRadius: BorderRadius.circular(9),
      boxShadow: const [
        BoxShadow(
          color: Color(0x080D3B20),
          blurRadius: 7,
          offset: Offset(0, 2),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(metric.icon, size: 14, color: metric.color),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFEAF5EC),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                metric.tag,
                style: const TextStyle(
                  color: _accent,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const Spacer(),
        Text(
          metric.value,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        Text(
          metric.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: _muted, fontSize: 7),
        ),
      ],
    ),
  );
}

class _QuizTableHeader extends StatelessWidget {
  const _QuizTableHeader();

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      color: _muted,
      fontSize: 7,
      fontWeight: FontWeight.w700,
      letterSpacing: .35,
    );
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      color: const Color(0xFFF7F9F7),
      child: const Row(
        children: [
          SizedBox(width: 40, child: Text('ID', style: style)),
          SizedBox(width: 365, child: Text('QUESTION PROMPT', style: style)),
          SizedBox(width: 115, child: Text('TYPE', style: style)),
          SizedBox(width: 150, child: Text('TOPIC', style: style)),
          SizedBox(width: 80, child: Text('ANSWER', style: style)),
          SizedBox(width: 90, child: Text('DIFFICULTY', style: style)),
          SizedBox(width: 105, child: Text('STATUS', style: style)),
          SizedBox(width: 85, child: Text('ACTIONS', style: style)),
        ],
      ),
    );
  }
}

class _QuizTableRow extends StatelessWidget {
  const _QuizTableRow({
    required this.question,
    required this.onEdit,
    required this.onDelete,
  });

  final _QuizQuestion question;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final statusColor = question.status == 'Published'
        ? _accent
        : const Color(0xFFF39A20);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: _border)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 40,
            child: Text(
              '#${question.id}',
              style: const TextStyle(
                color: Color(0xFFD95B79),
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          SizedBox(
            width: 365,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  question.prompt,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Reasoning: ${question.reasoning}',
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 115,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F9FA),
                  border: Border.all(color: _border),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  question.type,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 150,
            child: Text(question.topic, style: const TextStyle(fontSize: 13)),
          ),
          SizedBox(
            width: 80,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFE7F4E9),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                question.answer,
                style: const TextStyle(
                  color: _accent,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          SizedBox(
            width: 90,
            child: Text(
              question.difficulty,
              style: const TextStyle(fontSize: 13),
            ),
          ),
          SizedBox(
            width: 105,
            child: _FeatureStatusPill(
              label: question.status,
              color: statusColor,
            ),
          ),
          SizedBox(
            width: 85,
            child: Row(
              children: [
                _FeatureActionButton(
                  tooltip: 'Edit question ${question.id}',
                  icon: Icons.edit_outlined,
                  onPressed: onEdit,
                ),
                _FeatureActionButton(
                  tooltip: 'Delete question ${question.id}',
                  icon: Icons.delete_outline_rounded,
                  color: const Color(0xFFE34D59),
                  onPressed: onDelete,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

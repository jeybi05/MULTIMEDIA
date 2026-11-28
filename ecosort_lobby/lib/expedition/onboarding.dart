import 'dart:async';

import 'package:flutter/material.dart';

import '../models/lobby_data.dart';
import 'expedition_ui.dart';
import 'local_expedition.dart';
import 'welcome_screen.dart';

class ExpeditionOnboarding extends StatefulWidget {
  const ExpeditionOnboarding({
    required this.player,
    this.controller,
    super.key,
  });
  final LobbyData player;
  final ExpeditionController? controller;

  @override
  State<ExpeditionOnboarding> createState() => _ExpeditionOnboardingState();
}

class _ExpeditionOnboardingState extends State<ExpeditionOnboarding> {
  int _replayChapter = 0;

  bool get _replay => widget.controller == null;
  int get _chapter => widget.controller?.session?.chapter ?? _replayChapter;
  bool get _busy => widget.controller?.busy ?? false;

  void _step({bool back = false}) {
    final controller = widget.controller;
    if (controller != null) {
      unawaited(controller.advanceOnboarding(back: back));
    } else if (!back && _chapter == onboardingChapters - 1) {
      Navigator.pop(context);
    } else if (!back || _chapter > 0) {
      setState(() => _replayChapter += back ? -1 : 1);
    }
  }

  Future<void> _skip() async {
    if (_replay) {
      Navigator.pop(context);
      return;
    }
    final skip = await confirmExpedition(
      context,
      title: 'Skip the tour?',
      action: 'Skip Onboarding',
      message: 'Head straight to the outpost. You can replay this tour from Account Management or Help & Support.',
    );
    if (mounted && skip == true) {
      await widget.controller!.advanceOnboarding(skip: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final last = _chapter == onboardingChapters - 1;
    final (lead, accent, description, art) = _chapters[_chapter];
    final compact = MediaQuery.sizeOf(context).height < 700;
    final scene = ExpeditionScene(
      key: ValueKey(_chapter),
      art: art,
      dark: _chapter != 0 && !last,
      back: _busy
          ? null
          : _chapter > 0
          ? () => _step(back: true)
          : _replay
          ? () => Navigator.pop(context)
          : null,
      children: [
        if (_chapter == 0 || last)
          EcoLogo(height: compact ? 92 : 122, tagline: _chapter == 0),
        Align(
          alignment: _chapter == 0 || last
              ? const Alignment(-.60, 0)
              : const Alignment(.77, 0),
          child: ExplorerMascot(
            height: _chapter == 0 || last ? (compact ? 123 : 170) : 103,
          ),
        ),
        ExpeditionPanel(
          children: [
            Text(
              'Field Orientation  •  ${_chapter + 1} of $onboardingChapters',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: lime,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 8),
            SegmentedMeter(filled: _chapter + 1, count: onboardingChapters),
            const SizedBox(height: 13),
            ExpeditionHeading(lead, accent, description),
            const SizedBox(height: 14),
            switch (_chapter) {
              0 => const _WelcomeDemo(),
              1 => const _CatcherDemo(),
              2 => const _MazeDemo(),
              3 => const _QuizDemo(),
              4 => const _ProgressionDemo(),
              _ => ExpeditionPlayerCard(widget.player),
            },
            if (widget.controller?.error case final String error) ...[
              const SizedBox(height: 10),
              ExpeditionNotice(error, error: true),
            ],
            const SizedBox(height: 16),
            ExpeditionButton(
              last
                  ? (_replay ? 'Finish Replay' : 'Begin Expedition')
                  : 'Next Chapter',
              icon: last ? Icons.explore_rounded : Icons.chevron_right_rounded,
              busy: _busy,
              onPressed: _busy ? null : _step,
            ),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              children: [
                if (_chapter > 0)
                  ExpeditionLink(
                    'Previous',
                    onPressed: _busy ? null : () => _step(back: true),
                  ),
                ExpeditionLink(
                  _replay ? 'Exit Replay' : 'Skip Tour',
                  onPressed: _busy ? null : () => unawaited(_skip()),
                ),
              ],
            ),
          ],
        ),
      ],
    );
    if (_replay) return scene;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_busy && _chapter > 0) _step(back: true);
      },
      child: scene,
    );
  }
}

const _chapters = [
  (
    'Welcome to ',
    'EcoSort!',
    'Together we’ll explore, learn, and protect our environment.',
    outpostArt,
  ),
  (
    'Waste ',
    'Catcher',
    'Hold falling items and drag them to the correct stationary bin. Correct sorts earn points. Wrong bins and missed items affect your result.',
    'assets/art/stations/catcher.webp',
  ),
  (
    'Living ',
    'Maze',
    'Trace a route to the correct material destination. Later levels add more demanding paths and decisions.',
    'assets/art/maze/living-maze.jpg',
  ),
  (
    'Eco ',
    'Quiz',
    'Practice visual identification, material classification, true or false, scenarios, matching, and sequencing.',
    'assets/art/quiz/laboratory.jpg',
  ),
  (
    'Your Field ',
    'Progress',
    'Finish campaign levels to advance and earn stars. XP raises your explorer level, and achievements recognize milestones.',
    'assets/art/profile/hq_hero.jpg',
  ),
  (
    'Your EcoSort Adventure ',
    'Begins!',
    'Your explorer is ready. See you at the outpost!',
    outpostArt,
  ),
];

class _WelcomeDemo extends StatefulWidget {
  const _WelcomeDemo();

  @override
  State<_WelcomeDemo> createState() => _WelcomeDemoState();
}

class _WelcomeDemoState extends State<_WelcomeDemo> {
  bool _greeted = false;

  @override
  Widget build(BuildContext context) => _greeted
      ? const ExpeditionNotice(
          'Let’s start at the Sorting Depot. Sorting items correctly helps keep useful materials out of the landfill.',
        )
      : ExpeditionButton(
          'Meet Your Field Guide',
          primary: false,
          icon: Icons.waving_hand_outlined,
          onPressed: () => setState(() => _greeted = true),
        );
}

class _CatcherDemo extends StatefulWidget {
  const _CatcherDemo();

  @override
  State<_CatcherDemo> createState() => _CatcherDemoState();
}

class _CatcherDemoState extends State<_CatcherDemo> {
  String? _feedback;
  bool _sorted = false;

  static const _bins = [
    ('Biodegradable', 'green'),
    ('Recyclable', 'blue'),
    ('Residual', 'amber'),
    ('Special Waste', 'red'),
  ];
  static const _banana = 'assets/art/tutorial/banana.webp';

  void _sort(String bin) {
    final correct = bin == _bins.first.$1;
    setState(() {
      _sorted = correct;
      _feedback = correct
          ? 'Correct. Banana peels belong with organic, biodegradable waste.'
          : 'Try another bin. A banana peel can break down naturally.';
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const Text(
        'Drag the banana peel or tap a bin.',
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 6),
      if (!_sorted)
        Semantics(
          label: 'Banana peel sample',
          child: Draggable<String>(
            data: 'banana-peel',
            feedback: Image.asset(
              _banana,
              width: 63,
              height: 63,
              excludeFromSemantics: true,
            ),
            childWhenDragging: const SizedBox.square(dimension: 64),
            child: Image.asset(
              _banana,
              width: 64,
              height: 64,
              excludeFromSemantics: true,
            ),
          ),
        ),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 7,
        runSpacing: 8,
        children: [
          for (final (label, image) in _bins)
            DragTarget<String>(
              onWillAcceptWithDetails: (_) => !_sorted,
              onAcceptWithDetails: (_) => _sort(label),
              builder: (context, incoming, _) => _SampleChoice(
                label: label,
                asset: 'assets/art/arena/bin_$image.png',
                selected:
                    incoming.isNotEmpty || (_sorted && label == _bins.first.$1),
                onTap: _sorted ? null : () => _sort(label),
              ),
            ),
        ],
      ),
      if (_feedback case final String feedback) ...[
        const SizedBox(height: 9),
        ExpeditionNotice(feedback),
      ],
    ],
  );
}

class _MazeDemo extends StatefulWidget {
  const _MazeDemo();

  @override
  State<_MazeDemo> createState() => _MazeDemoState();
}

class _MazeDemoState extends State<_MazeDemo> {
  static const _destinations = [
    'Paper',
    'Organic',
    'Plastic',
    'Glass',
    'Metal',
  ];
  static const _route = [3, 4, 1, 2, 5];
  int _at = 0;
  String? _message;

  void _acquire(int cell) {
    if (_at < _route.length && _route[_at] == cell) {
      setState(() {
        _at++;
        _message = null;
      });
    }
  }

  void _deliver(String destination) {
    setState(() {
      _message = _at != _route.length
          ? 'Follow the lit route with the paper sample first.'
          : destination == 'Paper'
          ? 'Correct. Clean newspaper goes to the paper destination.'
          : 'This sample is newspaper. Look for the Paper destination.';
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const Text(
        'Trace from the newspaper along the lit path, or tap each next tile.',
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 8),
      Center(
        child: SizedBox(
          width: 194,
          height: 116,
          child: LayoutBuilder(
            builder: (context, size) {
              void touch(Offset p) {
                if (p.dx < 0 ||
                    p.dy < 0 ||
                    p.dx >= size.maxWidth ||
                    p.dy >= size.maxHeight) {
                  return;
                }
                _acquire(
                  (p.dy ~/ (size.maxHeight / 2)) * 3 +
                      p.dx ~/ (size.maxWidth / 3),
                );
              }

              return GestureDetector(
                excludeFromSemantics: true,
                onPanStart: (event) => touch(event.localPosition),
                onPanUpdate: (event) => touch(event.localPosition),
                child: Column(
                  children: [
                    for (var row = 0; row < 2; row++)
                      Expanded(
                        child: Row(
                          children: [
                            for (var col = 0; col < 3; col++)
                              Expanded(child: _tile(row * 3 + col)),
                          ],
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
      const SizedBox(height: 9),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 6,
        runSpacing: 7,
        children: [
          for (final material in _destinations)
            _SampleChoice(
              label: material,
              asset: 'assets/art/maze/bin-${material.toLowerCase()}.png',
              selected:
                  material == 'Paper' &&
                  _message?.startsWith('Correct') == true,
              onTap: () => _deliver(material),
            ),
        ],
      ),
      if (_message case final String message) ...[
        const SizedBox(height: 8),
        ExpeditionNotice(message),
      ],
    ],
  );

  Widget _tile(int cell) {
    final progress = _route.indexOf(cell);
    final available = progress == _at;
    final previous = progress >= 0 && progress < _at;
    final current = _at > 0 && progress == _at - 1;
    final icon = cell == 3 && _at == 0
        ? Icons.article_outlined
        : current
        ? Icons.article_rounded
        : available
        ? Icons.circle_rounded
        : previous
        ? Icons.check_rounded
        : null;
    return Padding(
      padding: const EdgeInsets.all(2),
      child: Semantics(
        container: true,
        excludeSemantics: true,
        label: cell == 3 && _at == 0
            ? 'Start, newspaper'
            : available
            ? 'Next path tile'
            : 'Maze tile',
        button: available,
        onTap: available ? () => _acquire(cell) : null,
        child: Material(
          color: progress < 0
              ? const Color(0xff24332b)
              : const Color(0xff133c3b),
          borderRadius: BorderRadius.circular(9),
          child: InkWell(
            onTap: available ? () => _acquire(cell) : null,
            borderRadius: BorderRadius.circular(9),
            child: Center(
              child: Icon(
                icon,
                size: available && cell != 3 ? 13 : 24,
                color: lime,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SampleChoice extends StatelessWidget {
  const _SampleChoice({
    required this.label,
    required this.asset,
    required this.onTap,
    required this.selected,
  });
  final String label, asset;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    child: Material(
      color: selected ? const Color(0xff35662b) : const Color(0xff123b44),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: selected ? lime : const Color(0xff779e9a)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap == null
            ? null
            : () {
                expeditionFeedback(context);
                onTap!();
              },
        child: Container(
          constraints: const BoxConstraints(
            minWidth: 76,
            maxWidth: 115,
            minHeight: 49,
          ),
          padding: const EdgeInsets.all(5),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                asset,
                height: 28,
                width: 31,
                fit: BoxFit.contain,
                excludeFromSemantics: true,
              ),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, color: mist),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _QuizDemo extends StatefulWidget {
  const _QuizDemo();
  @override
  State<_QuizDemo> createState() => _QuizDemoState();
}

class _QuizDemoState extends State<_QuizDemo> {
  bool? _answer;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const Text(
        'Clean paper and used tissues belong in the same recycling bin.',
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.center,
        children: [
          for (final claim in [true, false])
            SizedBox(
              width: 102,
              child: ExpeditionButton(
                claim ? 'True' : 'False',
                icon: null,
                primary: _answer == claim,
                onPressed: () => setState(() => _answer = claim),
              ),
            ),
        ],
      ),
      if (_answer case final bool claim) ...[
        const SizedBox(height: 10),
        ExpeditionNotice(
          claim
              ? 'Try again. A used tissue is contaminated and goes to residual waste.'
              : 'Correct. Clean paper is recyclable. Used tissues belong in residual waste.',
        ),
      ],
    ],
  );
}

class _ProgressionDemo extends StatefulWidget {
  const _ProgressionDemo();
  @override
  State<_ProgressionDemo> createState() => _ProgressionDemoState();
}

class _ProgressionDemoState extends State<_ProgressionDemo> {
  int _tab = 0;
  static const _areas = [
    (
      'Campaign',
      '3 modes × 20 levels gives you 60 campaign levels. Earn up to 3 stars per level, or 180 stars in total.',
    ),
    (
      'Eco Archive',
      'Discover waste specimens and revisit what you learned in the Eco Archive and its learning journal.',
    ),
    (
      'Player Record',
      'Find personal records, achievements, and learning analytics in Player Record. Compare scores in Outpost Records.',
    ),
  ];

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 6,
        runSpacing: 5,
        children: [
          for (final (index, (label, _)) in _areas.indexed)
            ChoiceChip(
              label: Text(label),
              selected: _tab == index,
              onSelected: (_) {
                expeditionFeedback(context);
                setState(() => _tab = index);
              },
            ),
        ],
      ),
      const SizedBox(height: 9),
      ExpeditionNotice(_areas[_tab].$2),
    ],
  );
}

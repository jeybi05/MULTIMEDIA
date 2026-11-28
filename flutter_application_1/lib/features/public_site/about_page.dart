part of '../../main.dart';

class EcoSortAboutPage extends StatelessWidget {
  const EcoSortAboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final pillars = [
      _buildPillarSection(
        title: 'What EcoSort Is',
        subtitle: 'Gamifying Environmental Literacy & Conservation',
        icon: Icons.public_rounded,
        content: 'EcoSort is a cross-platform educational ecosystem engineered to turn waste segregation education into an engaging tropical field expedition. Born from the belief that environmental stewardship starts with actionable, everyday habits, EcoSort immerses players into dynamic island ecosystems where they rescue wildlife, sort real-world trash items, and unravel the science behind waste streams.',
        bulletPoints: const [
          'Combines fast-paced arcade mechanics with authentic waste sorting guidelines.',
          'Features diverse biomes: coral reefs, coastal beaches, mangrove sanctuaries, and island research bases.',
          'Backed by an administrative dashboard for schools, educators, and community program coordinators.',
        ],
      ),
      _buildPillarSection(
        title: 'Why Waste Segregation Matters',
        subtitle: 'Mitigating Ocean Debris & Preserving Biodiversity',
        icon: Icons.eco_rounded,
        content: 'Over 8 million metric tons of unmanaged plastic enter global marine habitats each year, endangering sea turtles, dolphins, and coral reefs. When waste is mixed indiscriminately, recyclable materials become contaminated and end up rotting in landfills, emitting potent methane gases. Proper source segregation is the first and most critical step toward circular resource recovery.',
        bulletPoints: const [
          'Over 90% of sea turtles have ingested or been entangled by floating ocean plastics.',
          'Segregated organic waste can be converted into rich compost rather than landfill greenhouse gas.',
          'Clean recycling streams reduce the need for virgin fossil fuel plastic manufacturing.',
        ],
      ),
      _buildPillarSection(
        title: 'How Gameplay Supports Learning',
        subtitle: 'Cognitive Reinforcement Through Playful Action',
        icon: Icons.psychology_rounded,
        content: 'Traditional sustainability lectures rarely translate into consistent sorting habits at home or in schools. EcoSort harnesses experiential learning theory, multisensory color association, and immediate corrective feedback loops to build rapid, intuitive categorization instincts in learners of all ages.',
        bulletPoints: const [
          'Active Recall: Catching falling items trains rapid item-to-bin category associations.',
          'Color-Coded Mental Models: Green (Biodegradable), Blue (Recyclable), Red (Hazardous), and Gray (Residual).',
          'Progressive Difficulty: From single household items to complex industrial packaging and battery disposal.',
        ],
      ),
      _buildPillarSection(
        title: 'Who Can Benefit',
        subtitle: 'Engineered for Classrooms, Families, & Communities',
        icon: Icons.groups_rounded,
        content: 'EcoSort is crafted to bridge generational gaps and support diverse educational contexts with equal effectiveness.',
        bulletPoints: const [
          'K-12 Students & Youth: Fosters natural curiosity and lasting eco-habits through gamified rewards.',
          'Educators & Schools: Provides verifiable classroom leaderboard competitions and quiz analytics.',
          'Families & Households: Encourages collaborative sorting challenges right in the kitchen.',
          'Municipalities & Eco-Clubs: Serves as an interactive public awareness kiosk for green campaigns.',
        ],
      ),
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        foregroundColor: _expeditionForest,
        elevation: 0,
        title: const Row(
          children: [
            _BrandMark(),
            SizedBox(width: 12),
            Flexible(
              child: Text(
                'About EcoSort',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _expeditionInk,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Back to Home',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeroHeader(),
            _buildSection(child: _buildCardGrid(pillars, twoColumnWidth: 820)),
            ColoredBox(
              color: _expeditionMint,
              child: _buildSection(child: _buildMascotSection()),
            ),
            _buildSection(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _WasteSortingGuide(),
                  const SizedBox(height: 36),
                  _buildCtaFooter(context),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection({required Widget child}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1140),
          child: child,
        ),
      ),
    );
  }

  Widget _buildHeroHeader() {
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: _expeditionLine)),
      ),
      child: _buildSection(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 800;
            final intro = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    'Protecting Tropical Biodiversity Through Game-Based Learning',
                    style: TextStyle(
                      color: _expeditionInk,
                      fontSize: wide ? 44 : 32,
                      fontWeight: FontWeight.w900,
                      height: 1.08,
                      letterSpacing: -.8,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Explore the research foundation, learning design, and conservation goals behind EcoSort.',
                  style: TextStyle(
                    color: _expeditionMuted,
                    fontSize: 16,
                    height: 1.55,
                  ),
                ),
              ],
            );
            final artwork = ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: AspectRatio(
                aspectRatio: wide ? 1.45 : 2.05,
                child: Image.asset(
                  'assets/expedition/lagoon.jpg',
                  fit: BoxFit.cover,
                  alignment: const Alignment(0, -.45),
                  excludeFromSemantics: true,
                ),
              ),
            );

            return wide
                ? Row(
                    children: [
                      Expanded(flex: 6, child: intro),
                      const SizedBox(width: 44),
                      Expanded(flex: 5, child: artwork),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [intro, const SizedBox(height: 22), artwork],
                  );
          },
        ),
      ),
    );
  }

  Widget _buildPillarSection({
    required String title,
    required String subtitle,
    required IconData icon,
    required String content,
    required List<String> bulletPoints,
  }) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _expeditionLine),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ExpeditionIcon(icon: icon),
          const SizedBox(height: 12),
          Semantics(
            header: true,
            child: Text(
              title,
              style: const TextStyle(
                color: _expeditionInk,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              color: _expeditionForest,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            content,
            style: const TextStyle(
              color: _expeditionMuted,
              fontSize: 15,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 16),
          for (final point in bulletPoints)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 3, right: 10),
                    child: Icon(
                      Icons.check_circle_outline_rounded,
                      size: 16,
                      color: _expeditionForest,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      point,
                      style: const TextStyle(
                        color: _expeditionInk,
                        fontSize: 14,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMascotSection() {
    const bio = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ExpeditionSectionHeading(
          icon: Icons.explore_outlined,
          label: 'YOUR ISLAND GUIDE',
          title: 'Meet Captain Shelly',
        ),
        SizedBox(height: 12),
        Text(
          'Inspired by the green sea turtles (Chelonia mydas) inhabiting the Pacific and tropical coral atolls. Shelly guides every new recruit through island expeditions, ensuring waste never reaches our pristine reefs.',
          style: TextStyle(color: _expeditionMuted, fontSize: 16, height: 1.6),
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 660;
        final portrait = Image.asset(
          'assets/expedition/shelly.png',
          width: wide ? 188 : 138,
          height: wide ? 230 : 170,
          fit: BoxFit.contain,
          excludeFromSemantics: true,
        );
        return wide
            ? Row(
                children: [
                  SizedBox(width: constraints.maxWidth * .28, child: portrait),
                  const SizedBox(width: 32),
                  const Expanded(child: bio),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [portrait, const SizedBox(height: 20), bio],
              );
      },
    );
  }

  Widget _buildCtaFooter(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      decoration: BoxDecoration(
        color: _expeditionForest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          const Text(
            'Ready to join the conservation expedition?',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_rounded, size: 18),
            label: const Text('Return to EcoSort'),
            style: FilledButton.styleFrom(
              backgroundColor: _expeditionLime,
              foregroundColor: _expeditionInk,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

Widget _buildCardGrid(List<Widget> cards, {required double twoColumnWidth}) {
  return LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth < twoColumnWidth) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: cards,
        );
      }
      return Column(
        spacing: 16,
        children: [
          for (var index = 0; index < cards.length; index += 2)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 16,
                children: [
                  for (final card in cards.skip(index).take(2))
                    Expanded(child: card),
                ],
              ),
            ),
        ],
      );
    },
  );
}

class _WasteSortingGuide extends StatelessWidget {
  const _WasteSortingGuide();

  @override
  Widget build(BuildContext context) {
    const categories = [
      (
        'Biodegradable',
        'Organic waste, food scraps, leaves, and compostables.',
        _expeditionForest,
        Icons.compost_rounded,
      ),
      (
        'Recyclable',
        'Paper, clean cardboard, plastic bottles, glass, and cans.',
        _expeditionLagoon,
        Icons.recycling_rounded,
      ),
      (
        'Hazardous & E-Waste',
        'Batteries, fluorescent bulbs, electronic parts, and chemicals.',
        Color(0xFF9F3C32),
        Icons.warning_amber_rounded,
      ),
      (
        'Residual / Non-Recyclable',
        'Soiled wrappers, sanitary waste, ceramics, and mixed polymers.',
        Color(0xFF455A64),
        Icons.delete_sweep_rounded,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _ExpeditionSectionHeading(
          icon: Icons.recycling_rounded,
          label: 'WASTE SORTING GUIDE',
          title: 'The 4-Stream Waste Classification Matrix',
        ),
        const SizedBox(height: 10),
        const Text(
          'Learn to recognize the four waste streams and see examples of what belongs in each.',
          style: TextStyle(color: _expeditionMuted, fontSize: 15, height: 1.5),
        ),
        const SizedBox(height: 20),
        _buildCardGrid([
          for (final (name, description, color, icon) in categories)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: _expeditionLine),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: .10),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(icon, color: color, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: TextStyle(
                            color: color,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          description,
                          style: const TextStyle(
                            color: _expeditionMuted,
                            fontSize: 14,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ], twoColumnWidth: 620),
      ],
    );
  }
}

part of '../../main.dart';

const _expeditionNavy = Color(0xFF092F36);
const _expeditionLime = Color(0xFFCBF353);
const _expeditionCream = Color(0xFFFFF7DF);
const _expeditionForest = Color(0xFF17553A);
const _expeditionMint = Color(0xFFEDF7EE);
const _expeditionLine = Color(0xFFD2E5D7);
const _expeditionInk = Color(0xFF15362B);
const _expeditionMuted = Color(0xFF486056);
const _expeditionLagoon = Color(0xFF17647A);
final _ecoSortStorefront = Uri.https('angryturtl.itch.io');

class PublicHomePage extends StatefulWidget {
  const PublicHomePage({
    super.key,
    this.autoAnimate = true,
    this.adminLoginUrl = const String.fromEnvironment(
      'ECOSORT_ADMIN_LOGIN_URL',
    ),
  });

  final bool autoAnimate;
  final String adminLoginUrl;

  @override
  State<PublicHomePage> createState() => _PublicHomePageState();
}

class _PublicHomePageState extends State<PublicHomePage>
    with SingleTickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _heroKey = GlobalKey();
  final GlobalKey _aboutKey = GlobalKey();
  final GlobalKey _gamesKey = GlobalKey();
  final GlobalKey _learnKey = GlobalKey();
  final GlobalKey _leaderboardKey = GlobalKey();
  final GlobalKey _contactKey = GlobalKey();

  List<(String, IconData, GlobalKey)> get _publicDestinations => [
    ('Home', Icons.home_outlined, _heroKey),
    ('About', Icons.info_outline_rounded, _aboutKey),
    ('Games', Icons.gamepad_outlined, _gamesKey),
    ('Learn', Icons.menu_book_outlined, _learnKey),
    ('Leaderboard', Icons.emoji_events_outlined, _leaderboardKey),
    ('Contact', Icons.forum_outlined, _contactKey),
  ];

  bool _reducedMotion = false;
  bool _systemReducedMotion = false;
  int _activeAboutTab = 0;
  late final AnimationController _ambientMotion;
  late final Animation<double> _lagoonScale;

  bool get _effectiveReducedMotion => _reducedMotion || _systemReducedMotion;

  @override
  void initState() {
    super.initState();
    _ambientMotion = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    );
    _lagoonScale = _ambientMotion.drive(
      Tween(
        begin: 1.0,
        end: 1.04,
      ).chain(CurveTween(curve: Curves.easeInOutSine)),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _systemReducedMotion = MediaQuery.disableAnimationsOf(context);
    _updateAmbientMotion();
  }

  @override
  void didUpdateWidget(covariant PublicHomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    _updateAmbientMotion();
  }

  void _updateAmbientMotion() {
    if (_effectiveReducedMotion || !widget.autoAnimate) {
      _ambientMotion.reset();
    } else if (!_ambientMotion.isAnimating) {
      _ambientMotion.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _ambientMotion.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _toggleReducedMotion() {
    setState(() => _reducedMotion = !_reducedMotion);
    _updateAmbientMotion();
  }

  void _scrollTo(GlobalKey key) {
    final context = key.currentContext;
    if (context != null) {
      Scrollable.ensureVisible(
        context,
        duration: _effectiveReducedMotion
            ? Duration.zero
            : const Duration(milliseconds: 600),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  void _showDownloadDialog() {
    showDialog<void>(
      context: context,
      builder: (context) => const _DownloadEcoSortDialog(),
    );
  }

  Future<void> _openEcoSortStorefront() =>
      _openExternalPage(_ecoSortStorefront);

  Future<void> _openExternalPage(Uri url) async {
    try {
      if (await launchUrl(url, mode: LaunchMode.externalApplication)) {
        return;
      }
    } on PlatformException {
      // The host could not open a browser.
    } on MissingPluginException {
      // The launcher is unavailable on this host.
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Couldn’t open ${url.host} in your browser.')),
      );
    }
  }

  void _showTrailerDialog() {
    showDialog<void>(
      context: context,
      builder: (context) =>
          _GameplayTrailerDialog(reducedMotion: _effectiveReducedMotion),
    );
  }

  void _openAdminLogin() {
    final configuredUrl = widget.adminLoginUrl.trim();
    if (configuredUrl.isEmpty) {
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const _LoginPage()));
      return;
    }

    final url = Uri.tryParse(configuredUrl);
    if (url != null &&
        url.scheme == 'https' &&
        url.host.isNotEmpty &&
        url.userInfo.isEmpty) {
      _openExternalPage(url);
      return;
    }
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Admin Login'),
        content: const Text('The administration site is unavailable.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _navigateToAboutPage() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const EcoSortAboutPage()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _buildNavigationBar(context),
      endDrawer: _buildMobileDrawer(context),
      body: SingleChildScrollView(
        controller: _scrollController,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 4.1 Hero Section
            Container(
              key: _heroKey,
              child: _buildHeroSection(context, _effectiveReducedMotion),
            ),

            // 4.2 About EcoSort Preview
            Container(
              key: _aboutKey,
              child: _buildAboutEcoSortPreview(context),
            ),

            // Games showcase (target for 'Explore Games' button)
            Container(key: _gamesKey, child: _buildGamesShowcaseSection()),

            _PublicSection(key: _learnKey, child: const _WasteSortingGuide()),
            _PublicSection(
              key: _leaderboardKey,
              backgroundColor: _expeditionMint,
              child: const _PublicLeaderboard(),
            ),
            _PublicSection(key: _contactKey, child: _buildContactSection()),

            // Public Footer
            _buildPublicFooter(),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // TOP NAVIGATION BAR
  // ==========================================
  PreferredSizeWidget _buildNavigationBar(BuildContext context) {
    final isCompact = MediaQuery.sizeOf(context).width < 1160;

    return AppBar(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      foregroundColor: _expeditionForest,
      elevation: 0,
      titleSpacing: 16,
      title: InkWell(
        onTap: () => _scrollTo(_heroKey),
        borderRadius: BorderRadius.circular(8),
        child: Image.asset(
          'assets/expedition/logo.png',
          key: const ValueKey('public-header-logo'),
          width: isCompact ? 94 : 106,
          height: 48,
          fit: BoxFit.contain,
          alignment: Alignment.centerLeft,
          semanticLabel: 'EcoSort',
        ),
      ),
      actions: [
        if (!isCompact) ...[
          for (final (label, _, destination) in _publicDestinations)
            _navLink(label, () => _scrollTo(destination)),
          Tooltip(
            message: _systemReducedMotion
                ? 'Animations are off in your device settings.'
                : 'Toggle reduced motion',
            child: TextButton.icon(
              key: const ValueKey('motion-toggle-btn'),
              onPressed: _systemReducedMotion ? null : _toggleReducedMotion,
              icon: Icon(
                _effectiveReducedMotion
                    ? Icons.motion_photos_off
                    : Icons.motion_photos_on,
                size: 16,
              ),
              label: Text(
                _effectiveReducedMotion ? 'Motion: Off' : 'Motion: On',
              ),
              style: TextButton.styleFrom(
                foregroundColor: _expeditionForest,
                textStyle: const TextStyle(fontSize: 12),
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
            ),
          ),
          TextButton(
            key: const ValueKey('public-admin-btn'),
            onPressed: _openAdminLogin,
            style: TextButton.styleFrom(
              foregroundColor: _expeditionMuted,
              textStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 10),
            ),
            child: const Text('Admin Login'),
          ),
          const SizedBox(width: 8),
        ],
        FilledButton(
          key: const ValueKey('header-download-app'),
          onPressed: _openEcoSortStorefront,
          style: FilledButton.styleFrom(
            backgroundColor: _expeditionForest,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            textStyle: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: const Text('Download App'),
        ),
        if (isCompact)
          Builder(
            builder: (ctx) => IconButton(
              icon: const Icon(Icons.menu_rounded),
              tooltip: 'Open Menu',
              onPressed: () => Scaffold.of(ctx).openEndDrawer(),
            ),
          )
        else
          const SizedBox(width: 16),
      ],
    );
  }

  Widget _navLink(String label, VoidCallback onTap) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: _expeditionForest,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
      ),
      child: Text(label),
    );
  }

  Widget _buildMobileDrawer(BuildContext context) {
    return Drawer(
      backgroundColor: Colors.white,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Image.asset(
                'assets/expedition/logo.png',
                width: 114,
                height: 52,
                fit: BoxFit.contain,
                semanticLabel: 'EcoSort',
              ),
            ),
            const Divider(color: _expeditionLine, height: 32),
            for (final (label, icon, destination) in _publicDestinations)
              ListTile(
                leading: Icon(icon, color: _expeditionForest),
                title: Text(
                  label,
                  style: const TextStyle(color: _expeditionInk),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _scrollTo(destination);
                },
              ),

            ListTile(
              leading: const Icon(
                Icons.play_circle_outline_rounded,
                color: _expeditionForest,
              ),
              title: const Text(
                'Watch Gameplay Preview',
                style: TextStyle(color: _expeditionInk),
              ),
              onTap: () {
                Navigator.pop(context);
                _showTrailerDialog();
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.download_rounded,
                color: _expeditionForest,
              ),
              title: const Text(
                'Download App',
                style: TextStyle(color: _expeditionInk),
              ),
              onTap: () {
                Navigator.pop(context);
                _openEcoSortStorefront();
              },
            ),
            const Divider(color: _expeditionLine, height: 32),
            ListTile(
              enabled: !_systemReducedMotion,
              leading: Icon(
                _effectiveReducedMotion
                    ? Icons.motion_photos_off
                    : Icons.motion_photos_on,
                color: _expeditionLagoon,
              ),
              title: Text(
                _effectiveReducedMotion
                    ? 'Reduced Motion: ON'
                    : 'Reduced Motion: OFF',
              ),
              onTap: () {
                _toggleReducedMotion();
                Navigator.pop(context);
              },
            ),
            ListTile(
              key: const ValueKey('public-admin-btn-compact'),
              leading: const Icon(
                Icons.admin_panel_settings_rounded,
                color: _expeditionForest,
              ),
              title: const Text(
                'Admin Login',
                style: TextStyle(color: _expeditionInk),
              ),
              onTap: () {
                Navigator.pop(context);
                _openAdminLogin();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroSection(BuildContext context, bool reducedMotion) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 980;
    final text = _buildHeroTextContent(isDesktop);
    final mascot = TurtleExplorerMascot(
      size: isDesktop ? 360 : 255,
      reducedMotion: reducedMotion,
      autoAnimate: widget.autoAnimate,
    );

    return ColoredBox(
      color: const Color(0xFF07495C),
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRect(
              child: ScaleTransition(
                key: const ValueKey('lagoon-background-motion'),
                scale: _lagoonScale,
                child: Image.asset(
                  'assets/expedition/lagoon.jpg',
                  fit: BoxFit.cover,
                  alignment: isDesktop
                      ? const Alignment(0, -.46)
                      : const Alignment(.25, -.28),
                  excludeFromSemantics: true,
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: isDesktop
                    ? const LinearGradient(
                        colors: [
                          Color(0xF2052433),
                          Color(0xE6052935),
                          Color(0x73062E37),
                          Color(0x09052F37),
                        ],
                        stops: [0, .29, .55, 1],
                      )
                    : const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xE104263B),
                          Color(0xD6052C3E),
                          Color(0x20052E3A),
                          Color(0xCF052D33),
                        ],
                        stops: [0, .43, .69, 1],
                      ),
              ),
            ),
          ),
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [Color(0xB805292D), Colors.transparent],
                  stops: [0, .37],
                ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            minimum: EdgeInsets.symmetric(
              horizontal: isDesktop ? 48 : 20,
              vertical: isDesktop ? 54 : 32,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1176),
                child: isDesktop
                    ? Row(
                        children: [
                          Expanded(child: text),
                          const SizedBox(width: 40),
                          Expanded(child: Center(child: mascot)),
                        ],
                      )
                    : Column(
                        children: [text, const SizedBox(height: 28), mascot],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroTextContent(bool isDesktop) {
    final alignment = isDesktop ? TextAlign.start : TextAlign.center;
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );

    return Column(
      crossAxisAlignment: isDesktop
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: isDesktop ? 478 : 340,
          child: AspectRatio(
            aspectRatio: 1524 / 692,
            child: Image.asset(
              'assets/expedition/logo.png',
              fit: BoxFit.contain,
              semanticLabel: 'EcoSort',
            ),
          ),
        ),
        const SizedBox(height: 19),
        Text(
          'THE ECO ADVENTURE STARTS HERE',
          textAlign: alignment,
          style: const TextStyle(
            color: _expeditionLime,
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(height: 8),
        Semantics(
          header: true,
          child: Text.rich(
            const TextSpan(
              children: [
                TextSpan(text: 'Explore. Learn. '),
                TextSpan(
                  text: 'Protect.',
                  style: TextStyle(color: _expeditionLime),
                ),
              ],
            ),
            textAlign: alignment,
            style: TextStyle(
              color: _expeditionCream,
              fontSize: isDesktop ? 46 : 34,
              fontWeight: FontWeight.w900,
              height: 1.06,
              letterSpacing: -1.1,
              shadows: const [Shadow(blurRadius: 16, color: Colors.black54)],
            ),
          ),
        ),
        const SizedBox(height: 14),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 470),
          child: Text(
            'Master waste segregation through an exciting educational gaming adventure.',
            textAlign: alignment,
            style: const TextStyle(
              color: Color(0xFFE6F5F2),
              fontSize: 16,
              height: 1.55,
            ),
          ),
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          alignment: isDesktop ? WrapAlignment.start : WrapAlignment.center,
          children: [
            FilledButton.icon(
              key: const ValueKey('hero-download-button'),
              onPressed: _openEcoSortStorefront,
              icon: const Icon(Icons.download_rounded, size: 20),
              label: const Text('Download EcoSort'),
              style: FilledButton.styleFrom(
                backgroundColor: _expeditionLime,
                foregroundColor: const Color(0xFF203215),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 15,
                ),
                shape: buttonShape,
                textStyle: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            OutlinedButton.icon(
              key: const ValueKey('hero-explore-games-button'),
              onPressed: () => _scrollTo(_gamesKey),
              icon: const Icon(Icons.gamepad_outlined, size: 20),
              label: const Text('Explore Games'),
              style: OutlinedButton.styleFrom(
                foregroundColor: _expeditionCream,
                backgroundColor: _expeditionNavy,
                side: const BorderSide(color: Color(0xFF79C4BC)),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 15,
                ),
                shape: buttonShape,
                textStyle: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        TextButton.icon(
          onPressed: _openEcoSortStorefront,
          icon: const Icon(Icons.open_in_new_rounded, size: 16),
          label: Text(_ecoSortStorefront.host),
          style: TextButton.styleFrom(foregroundColor: _expeditionCream),
        ),
        TextButton.icon(
          key: const ValueKey('hero-trailer-card'),
          onPressed: _showTrailerDialog,
          icon: const Icon(Icons.play_circle_outline_rounded, size: 20),
          label: const Text('Watch Gameplay Preview'),
          style: TextButton.styleFrom(
            foregroundColor: _expeditionCream,
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 10),
          ),
        ),
      ],
    );
  }

  Widget _buildAboutEcoSortPreview(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 780;
    const pillars = [
      (
        'What EcoSort Is',
        Icons.public_rounded,
        'EcoSort is an educational gamified platform designed to transform waste segregation into an immersive adventure. Players explore tropical island reserves, restoring ecosystems by sorting waste items into dedicated bins according to environmental guidelines.',
      ),
      (
        'Why Waste Segregation Matters',
        Icons.eco_rounded,
        'Over 8 million tons of plastic enter our oceans yearly, devastating sea turtles, corals, and coastal wildlife. Proper segregation at the source prevents landfill overflows, facilitates recycling, and protects sensitive ecosystems.',
      ),
      (
        'How Gameplay Supports Learning',
        Icons.psychology_rounded,
        'EcoSort utilizes active recall, tactile bin-matching, instant feedback, and progressive challenges. By simulating real-world sorting under engaging conditions, players retain sustainable habits that translate directly to everyday life.',
      ),
      (
        'Who Can Benefit',
        Icons.groups_rounded,
        'EcoSort is built for students, schools, educators, families, and community groups. Whether used as an in-class educational game, family challenge, or municipal workshop tool, EcoSort empowers all ages to become eco-champions.',
      ),
    ];
    final activePillar = pillars[_activeAboutTab];

    return ColoredBox(
      color: Colors.white,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 20 : 40,
          vertical: compact ? 48 : 72,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1140),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _ExpeditionSectionHeading(
                  icon: Icons.eco_outlined,
                  label: 'ABOUT ECOSORT',
                  title:
                      'Gamified Environmental Education for a Cleaner Planet',
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: const Text(
                      'EcoSort bridges the gap between environmental awareness and daily behavioral habits. Explore the four foundational pillars that drive our game design and educational methodology.',
                      style: TextStyle(
                        color: _expeditionMuted,
                        fontSize: 16,
                        height: 1.55,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 30),
                if (compact)
                  for (final (title, icon, description) in pillars)
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: _expeditionLine),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: _buildPillarDetails(title, icon, description),
                    )
                else ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var index = 0; index < pillars.length; index++) ...[
                        if (index > 0) const SizedBox(width: 10),
                        Expanded(
                          child: Builder(
                            builder: (context) {
                              final (title, icon, _) = pillars[index];
                              final selected = index == _activeAboutTab;
                              return Semantics(
                                selected: selected,
                                child: OutlinedButton(
                                  onPressed: () =>
                                      setState(() => _activeAboutTab = index),
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor: selected
                                        ? _expeditionForest
                                        : Colors.white,
                                    foregroundColor: selected
                                        ? Colors.white
                                        : _expeditionForest,
                                    side: BorderSide(
                                      color: selected
                                          ? _expeditionForest
                                          : _expeditionLine,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 14,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    textStyle: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(icon, size: 22),
                                      const SizedBox(height: 7),
                                      Text(title, textAlign: TextAlign.center),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 18),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final artWidth = constraints.maxWidth * .30;
                      return Container(
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: _expeditionMint,
                          border: Border.all(color: _expeditionLine),
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Stack(
                          children: [
                            Positioned(
                              top: 0,
                              right: 0,
                              bottom: 0,
                              width: artWidth,
                              child: Image.asset(
                                'assets/expedition/lagoon.jpg',
                                fit: BoxFit.cover,
                                alignment: const Alignment(0, -.45),
                                excludeFromSemantics: true,
                              ),
                            ),
                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                28,
                                27,
                                artWidth + 28,
                                27,
                              ),
                              child: _buildPillarDetails(
                                activePillar.$1,
                                activePillar.$2,
                                activePillar.$3,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
                const SizedBox(height: 22),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.icon(
                    key: const ValueKey('about-learn-more-button'),
                    onPressed: _navigateToAboutPage,
                    icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                    label: const Text('Learn More About EcoSort'),
                    style: FilledButton.styleFrom(
                      backgroundColor: _expeditionForest,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPillarDetails(String title, IconData icon, String description) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _ExpeditionIcon(icon: icon),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: _expeditionInk,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          description,
          style: const TextStyle(
            color: _expeditionMuted,
            fontSize: 15,
            height: 1.6,
          ),
        ),
      ],
    );
  }

  Widget _buildGamesShowcaseSection() {
    const games = [
      (
        'Waste Catcher',
        'Move your sorting bins swiftly across the beach to catch falling debris before it pollutes the ocean tide.',
        Icons.shopping_basket_rounded,
        'Fast-Paced Arcade',
        _expeditionForest,
      ),
      (
        'Eco Quiz',
        'Test your environmental science knowledge, answer recycling rules, and solve waste scenario puzzles.',
        Icons.lightbulb_rounded,
        'Trivia & Scenarios',
        _expeditionLagoon,
      ),
      (
        'Beach Obstacle Run',
        'Dash across tropical dunes, avoiding wildlife hazards while sweeping up microplastics and beach rubbish.',
        Icons.directions_run_rounded,
        'Endless Runner',
        Color(0xFF85571D),
      ),
      (
        'Coral Restoration',
        'Deploy cleaned and recycled materials to build artificial reef nurseries for sea turtles and clownfish.',
        Icons.water_rounded,
        'Habitat Builder',
        _expeditionLagoon,
      ),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 60),
      decoration: const BoxDecoration(
        color: _expeditionMint,
        border: Border.symmetric(
          horizontal: BorderSide(color: _expeditionLine),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1140),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _ExpeditionSectionHeading(
                icon: Icons.explore_outlined,
                label: 'INTERACTIVE GAMEPLAY',
                title: 'Explore the Island Game Modes',
              ),
              const SizedBox(height: 28),
              LayoutBuilder(
                builder: (context, constraints) {
                  const gap = 16.0;
                  final width = constraints.maxWidth;
                  final twoColumns = width > 700;
                  final cardWidth = twoColumns ? (width - gap) / 2 : width;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final (title, description, icon, category, accent)
                          in games)
                        Container(
                          width: cardWidth,
                          constraints: BoxConstraints(
                            minHeight: twoColumns ? 146 : 0,
                          ),
                          padding: const EdgeInsets.all(21),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(color: _expeditionLine),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _ExpeditionIcon(icon: icon),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      title,
                                      style: const TextStyle(
                                        color: _expeditionInk,
                                        fontSize: 19,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      category,
                                      style: TextStyle(
                                        color: accent,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 9),
                                    Text(
                                      description,
                                      style: const TextStyle(
                                        color: _expeditionMuted,
                                        fontSize: 14,
                                        height: 1.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContactSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _ExpeditionSectionHeading(
          icon: Icons.forum_outlined,
          label: 'QUESTIONS & FEEDBACK',
          title: 'Contact EcoSort',
        ),
        const SizedBox(height: 10),
        const Text(
          'Questions or feedback about EcoSort? Find the developer on itch.io.',
          style: TextStyle(color: _expeditionMuted, fontSize: 15, height: 1.5),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: _openEcoSortStorefront,
          icon: const Icon(Icons.open_in_new_rounded, size: 17),
          label: const Text('Visit the itch.io profile'),
          style: OutlinedButton.styleFrom(
            foregroundColor: _expeditionForest,
            side: const BorderSide(color: _expeditionLine),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        ),
      ],
    );
  }

  Widget _buildPublicFooter() {
    final brand = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Image.asset(
          'assets/expedition/logo.png',
          width: 160,
          height: 73,
          fit: BoxFit.contain,
          semanticLabel: 'EcoSort',
        ),
        const SizedBox(height: 10),
        const Text(
          'Environmental education through play',
          style: TextStyle(color: _expeditionMuted, fontSize: 14, height: 1.45),
        ),
      ],
    );

    final linkStyle = TextButton.styleFrom(
      foregroundColor: _expeditionForest,
      iconColor: _expeditionLagoon,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      textStyle: const TextStyle(fontWeight: FontWeight.w700),
    );
    final links = Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [
        TextButton.icon(
          onPressed: _navigateToAboutPage,
          icon: const Icon(Icons.explore_outlined, size: 18),
          label: const Text('About EcoSort'),
          style: linkStyle,
        ),
        TextButton.icon(
          onPressed: _openAdminLogin,
          icon: const Icon(Icons.lock_outline_rounded, size: 17),
          label: const Text('Admin Login'),
          style: linkStyle,
        ),
      ],
    );

    final download = FilledButton.icon(
      key: const ValueKey('footer-download-app'),
      onPressed: _showDownloadDialog,
      icon: const Icon(Icons.download_rounded, size: 20),
      label: const Text('Download App'),
      style: FilledButton.styleFrom(
        backgroundColor: _expeditionForest,
        foregroundColor: Colors.white,
        iconColor: _expeditionLime,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w800),
      ),
    );

    return ColoredBox(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 36, 24, 16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1140),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth < 760) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          brand,
                          const SizedBox(height: 14),
                          links,
                          const SizedBox(height: 14),
                          download,
                        ],
                      );
                    }

                    return Row(
                      children: [
                        Expanded(flex: 4, child: brand),
                        const SizedBox(width: 24),
                        Expanded(flex: 5, child: links),
                        const SizedBox(width: 24),
                        Expanded(
                          flex: 3,
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: download,
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 30),
                const Divider(color: _expeditionLine, height: 1),
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 18,
                  runSpacing: 8,
                  children: [
                    const Text(
                      '© 2026 EcoSort Conservation Platform. All rights reserved.',
                      style: TextStyle(
                        color: _expeditionMuted,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _scrollTo(_heroKey),
                      icon: const Icon(Icons.arrow_upward_rounded, size: 16),
                      label: const Text('Back to Top'),
                      style: TextButton.styleFrom(
                        backgroundColor: _expeditionMint,
                        foregroundColor: _expeditionForest,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        textStyle: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PublicSection extends StatelessWidget {
  const _PublicSection({
    super.key,
    required this.child,
    this.backgroundColor = Colors.white,
  });

  final Widget child;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: backgroundColor,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 52),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1140),
            child: SizedBox(width: double.infinity, child: child),
          ),
        ),
      ),
    );
  }
}

class _PublicLeaderboard extends StatelessWidget {
  const _PublicLeaderboard();

  @override
  Widget build(BuildContext context) {
    final rankings = [..._LeaderboardData().entries]
      ..sort((a, b) => b.score.compareTo(a.score));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _ExpeditionSectionHeading(
          icon: Icons.emoji_events_outlined,
          label: 'SAMPLE RANKINGS',
          title: 'EcoSort Leaderboard',
        ),
        const SizedBox(height: 10),
        const Text(
          'These sample scores show how players are ranked by their highest single-game score.',
          style: TextStyle(color: _expeditionMuted, fontSize: 15, height: 1.5),
        ),
        const SizedBox(height: 20),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: _expeditionLine),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              for (final (index, entry) in rankings.indexed) ...[
                if (index > 0) const Divider(height: 1, color: _expeditionLine),
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: _expeditionMint,
                    foregroundColor: _expeditionForest,
                    child: Text('${index + 1}'),
                  ),
                  title: Text(
                    entry.username,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: _expeditionInk,
                    ),
                  ),
                  subtitle: Text(
                    entry.gameMode,
                    style: const TextStyle(color: _expeditionMuted),
                  ),
                  trailing: Text(
                    '${entry.score} pts',
                    style: const TextStyle(
                      color: _expeditionForest,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ExpeditionSectionHeading extends StatelessWidget {
  const _ExpeditionSectionHeading({
    required this.icon,
    required this.label,
    required this.title,
  });

  final IconData icon;
  final String label;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 18, color: _expeditionForest),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                style: const TextStyle(
                  color: _expeditionForest,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Semantics(
          header: true,
          child: Text(
            title,
            style: const TextStyle(
              color: _expeditionInk,
              fontSize: 32,
              fontWeight: FontWeight.w900,
              height: 1.12,
              letterSpacing: -.6,
            ),
          ),
        ),
      ],
    );
  }
}

class _ExpeditionIcon extends StatelessWidget {
  const _ExpeditionIcon({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: const Color(0xFFD9EEDD),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: _expeditionForest, size: 23),
    );
  }
}

// ==========================================
// DOWNLOAD ECOSORT DIALOG
// ==========================================
class _DownloadEcoSortDialog extends StatelessWidget {
  const _DownloadEcoSortDialog();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFF15803D),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.download_rounded,
                      color: Color(0xFFBBF7D0),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Download EcoSort',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Select your target deployment platform',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF718096),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _buildDownloadOption(
                context,
                title: 'Android APK',
                subtitle: 'v1.2.0 • 48 MB • Android 8.0 or higher',
                icon: Icons.android_rounded,
                badge: 'Recommended Mobile',
                badgeColor: const Color(0xFF16A34A),
                onTap: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Starting EcoSort Android APK download (v1.2.0)...',
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              _buildDownloadOption(
                context,
                title: 'Web Application (Instant Play)',
                subtitle:
                    'Runs directly in modern browsers • No install required',
                icon: Icons.language_rounded,
                badge: 'Instant Play',
                badgeColor: const Color(0xFF0284C7),
                onTap: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'EcoSort Web is already active in this window!',
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              _buildDownloadOption(
                context,
                title: 'Desktop Research Station (Windows / Mac)',
                subtitle: 'v1.2.0 • 72 MB • Optimized for classroom kiosks',
                icon: Icons.desktop_windows_rounded,
                badge: 'Kiosk Build',
                badgeColor: const Color(0xFF7C3AED),
                onTap: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Preparing EcoSort Desktop installer bundle...',
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDownloadOption(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required String badge,
    required Color badgeColor,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF7FAF8),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: badgeColor, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1A202C),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: badgeColor.withValues(alpha: .15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              badge,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: badgeColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF718096),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFFA0AEC0),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ==========================================
// GAMEPLAY TRAILER DIALOG
// ==========================================
class _GameplayTrailerDialog extends StatefulWidget {
  const _GameplayTrailerDialog({required this.reducedMotion});

  final bool reducedMotion;

  @override
  State<_GameplayTrailerDialog> createState() => _GameplayTrailerDialogState();
}

class _GameplayTrailerDialogState extends State<_GameplayTrailerDialog> {
  bool _isPlaying = true;
  bool _isMuted = false;
  bool _showCaptions = true;
  int _activeScene = 0;
  double _playbackPosition = 0.35; // 35% through

  static const _scenes = [
    (
      '0:00 - Island Arrival',
      'Shelly welcomes recruits to the tropical research atoll reserve.',
      '[Captain Shelly]: "Welcome, junior rangers! Our coral lagoon is facing a waste overflow!"',
    ),
    (
      '0:38 - Waste Catcher Action',
      'Rapid sorting mechanics: catching compostables, plastics, and glass into dedicated bins.',
      '[Gameplay]: Rapid combo bonus +250 points! Organic banana peel routed to Compost Bin.',
    ),
    (
      '1:12 - Eco Quiz Challenge',
      'Multiple-choice environmental trivia, scenario reasoning, and leaderboards.',
      '[Quiz Bank]: "Why do lithium batteries require dedicated hazardous waste drop-off?"',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF0F172A),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Modal header
                Row(
                  children: [
                    const Icon(
                      Icons.movie_filter_rounded,
                      color: Color(0xFF86EFAC),
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'EcoSort Gameplay Preview',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Interactive scene walkthrough',
                            style: TextStyle(
                              color: Color(0xFF94A3B8),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Colors.white70,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Simulated Video Viewport
                Container(
                  height: 320,
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF334155)),
                  ),
                  child: Stack(
                    children: [
                      // Simulated Gameplay Backdrop
                      Positioned.fill(
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            gradient: LinearGradient(
                              colors: [
                                _activeScene == 0
                                    ? const Color(0xFF0284C7)
                                    : _activeScene == 1
                                    ? const Color(0xFF15803D)
                                    : const Color(0xFF4C1D95),
                                const Color(0xFF0F172A),
                              ],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                          ),
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 72,
                                  height: 72,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: .15),
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white24),
                                  ),
                                  child: Icon(
                                    _isPlaying
                                        ? Icons.play_arrow_rounded
                                        : Icons.pause_rounded,
                                    color: Colors.white,
                                    size: 42,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  _scenes[_activeScene].$1,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 32,
                                  ),
                                  child: Text(
                                    _scenes[_activeScene].$2,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Color(0xFF94A3B8),
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // Closed Captions Overlay
                      if (_showCaptions)
                        Positioned(
                          bottom: 16,
                          left: 20,
                          right: 20,
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: .85),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                _scenes[_activeScene].$3,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Color(0xFFFDE047),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Video Controls Bar
                Row(
                  children: [
                    IconButton(
                      icon: Icon(
                        _isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        color: Colors.white,
                      ),
                      onPressed: () => setState(() => _isPlaying = !_isPlaying),
                      tooltip: _isPlaying ? 'Pause' : 'Play',
                    ),
                    IconButton(
                      icon: Icon(
                        _isMuted
                            ? Icons.volume_off_rounded
                            : Icons.volume_up_rounded,
                        color: Colors.white,
                      ),
                      onPressed: () => setState(() => _isMuted = !_isMuted),
                      tooltip: _isMuted ? 'Unmute' : 'Mute',
                    ),
                    Expanded(
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          thumbColor: const Color(0xFF4ADE80),
                          activeTrackColor: const Color(0xFF4ADE80),
                          inactiveTrackColor: const Color(0xFF334155),
                          thumbShape: const RoundSliderThumbShape(
                            enabledThumbRadius: 6,
                          ),
                        ),
                        child: Slider(
                          value: _playbackPosition,
                          onChanged: (val) {
                            setState(() {
                              _playbackPosition = val;
                              _activeScene = val < 0.33
                                  ? 0
                                  : (val < 0.66 ? 1 : 2);
                            });
                          },
                        ),
                      ),
                    ),
                    Text(
                      '${(_playbackPosition * 105).toInt()}s / 105s',
                      style: const TextStyle(
                        color: Color(0xFF94A3B8),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: Icon(
                        _showCaptions
                            ? Icons.closed_caption_rounded
                            : Icons.closed_caption_disabled_rounded,
                        color: _showCaptions
                            ? const Color(0xFFFDE047)
                            : Colors.white54,
                      ),
                      tooltip: 'Toggle Closed Captions',
                      onPressed: () =>
                          setState(() => _showCaptions = !_showCaptions),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Scene Selection Pills
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: List.generate(_scenes.length, (i) {
                    final isCurrent = _activeScene == i;
                    return InkWell(
                      onTap: () {
                        setState(() {
                          _activeScene = i;
                          _playbackPosition = i == 0
                              ? 0.1
                              : (i == 1 ? 0.45 : 0.85);
                        });
                      },
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: isCurrent
                              ? const Color(0xFF1E293B)
                              : const Color(0xFF0F172A),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isCurrent
                                ? const Color(0xFF4ADE80)
                                : const Color(0xFF334155),
                          ),
                        ),
                        child: Text(
                          _scenes[i].$1,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isCurrent
                                ? const Color(0xFF4ADE80)
                                : const Color(0xFF94A3B8),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

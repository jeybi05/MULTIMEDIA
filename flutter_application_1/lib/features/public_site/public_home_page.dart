part of '../../main.dart';

const _expeditionForest = Color(0xFF17553A);
const _expeditionMint = Color(0xFFEDF7EE);

class PublicHomePage extends StatefulWidget {
  const PublicHomePage({
    super.key,
    this.autoAnimate = true,
    this.supabase,
    this.onAdminLogin,
    this.initiallyReducedMotion = false,
    this.onMotionChanged,
    this.adminLoginUrl = const String.fromEnvironment(
      'ECOSORT_ADMIN_LOGIN_URL',
    ),
  });

  final bool autoAnimate;
  final String adminLoginUrl;
  final SupabaseClient? supabase;
  final VoidCallback? onAdminLogin;
  final bool initiallyReducedMotion;
  final ValueChanged<bool>? onMotionChanged;

  @override
  State<PublicHomePage> createState() => _PublicHomePageState();
}

class _PublicHomePageState extends State<PublicHomePage>
    with SingleTickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _heroKey = GlobalKey();
  final GlobalKey _aboutKey = GlobalKey();
  final GlobalKey _aboutStoryKey = GlobalKey();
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

  late bool _reducedMotion = widget.initiallyReducedMotion;
  bool _systemReducedMotion = false;
  int _activeSection = 0;
  late final AnimationController _ambientMotion;
  late final Animation<double> _lagoonScale;

  bool get _effectiveReducedMotion => _reducedMotion || _systemReducedMotion;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_trackSection);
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
    widget.onMotionChanged?.call(_reducedMotion);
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
      builder: (context) =>
          _DownloadEcoSortDialog(onDownload: _downloadAndroid),
    );
  }

  Future<void> _downloadAndroid() {
    const location = String.fromEnvironment(
      'ECOSORT_ANDROID_DOWNLOAD_URL',
      defaultValue: 'downloads/ecosort.apk',
    );
    final download = Uri.tryParse(location);
    if (download == null ||
        location.isEmpty ||
        (download.hasScheme && download.scheme != 'https')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('The Android download is unavailable.')),
      );
      return Future.value();
    }
    return _openExternalPage(Uri.base.resolveUri(download));
  }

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
      if (widget.onAdminLogin case final openAdmin?) {
        openAdmin();
        return;
      }
      if (!kDebugMode && widget.supabase == null) return;
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => _LoginPage(
            supabase: widget.supabase,
            reducedMotion: _effectiveReducedMotion || !widget.autoAnimate,
          ),
        ),
      );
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
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EcoSortAboutPage(
          supabase: widget.supabase,
          reducedMotion: _effectiveReducedMotion,
        ),
      ),
    );
  }

  void _trackSection() {
    if (!_scrollController.hasClients) return;
    var current = 0;
    for (final (index, (_, _, key)) in _publicDestinations.indexed) {
      final box = key.currentContext?.findRenderObject();
      if (box is RenderBox &&
          box.attached &&
          box.localToGlobal(Offset.zero).dy <= _publicHeaderHeight + 100) {
        current = index;
      }
    }
    final position = _scrollController.position;
    if (position.maxScrollExtent > 0 && position.extentAfter <= 2) {
      current = _publicDestinations.length - 1;
    }
    if (current != _activeSection) setState(() => _activeSection = current);
  }

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 1120;
    return Theme(
      data: Theme.of(context).copyWith(
        textTheme: Theme.of(context).textTheme.apply(fontFamily: 'Outfit'),
      ),
      child: Scaffold(
        backgroundColor: _publicPaper,
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(_publicHeaderHeight + 1),
          child: _navigation(compact),
        ),
        endDrawer: compact ? _drawer() : null,
        body: LayoutBuilder(
          builder: (context, bounds) {
            final minimum = bounds.maxWidth >= 1000 ? bounds.maxHeight : 0.0;
            return SingleChildScrollView(
              controller: _scrollController,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _PublicHero(
                    key: _heroKey,
                    height: minimum,
                    lagoonScale: _lagoonScale,
                    reducedMotion:
                        _effectiveReducedMotion || !widget.autoAnimate,
                    download: _showDownloadDialog,
                    explore: () => _scrollTo(_gamesKey),
                    preview: _showTrailerDialog,
                  ),
                  _PublicFrame(
                    key: _aboutKey,
                    minimum: minimum,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 24,
                      children: [
                        _PublicHeroPanel(
                          onAbout: () => _scrollTo(_aboutStoryKey),
                        ),
                        KeyedSubtree(
                          key: _aboutStoryKey,
                          child: _PublicAboutStory(
                            reducedMotion: _effectiveReducedMotion,
                            onLearnMore: _navigateToAboutPage,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _PublicFrame(
                    key: _gamesKey,
                    minimum: minimum,
                    color: _publicMint,
                    child: _PublicGameShowcase(
                      reducedMotion: _effectiveReducedMotion,
                      onPreview: _showTrailerDialog,
                    ),
                  ),
                  _PublicFrame(
                    key: _learnKey,
                    minimum: minimum,
                    child: _PublicLearningGuide(client: widget.supabase),
                  ),
                  _PublicFrame(
                    key: _leaderboardKey,
                    minimum: minimum,
                    color: _publicMint,
                    child: _PublicLeaderboard(
                      connected: widget.supabase != null,
                    ),
                  ),
                  _PublicFrame(
                    key: _contactKey,
                    minimum: 0,
                    verticalPadding: 28,
                    color: _publicInk,
                    child: _contact(),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _navigation(bool compact) => AppBar(
    toolbarHeight: _publicHeaderHeight,
    automaticallyImplyLeading: false,
    automaticallyImplyActions: false,
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.white,
    titleSpacing: 0,
    title: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _publicMaxWidth),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: compact ? 15 : 35),
          child: Row(
            children: [
              InkWell(
                onTap: () => _scrollTo(_heroKey),
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(
                  'assets/expedition/public/logo.webp',
                  key: const ValueKey('public-header-logo'),
                  width: compact ? 113 : 127,
                  height: 54,
                  fit: BoxFit.contain,
                  semanticLabel: 'EcoSort',
                ),
              ),
              if (compact)
                const Spacer()
              else
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      spacing: 4,
                      children: [
                        for (final (index, (label, _, destination))
                            in _publicDestinations.indexed)
                          Semantics(
                            identifier: 'public-nav-${label.toLowerCase()}',
                            selected: index == _activeSection,
                            child: TextButton(
                              key: ValueKey(
                                'public-nav-${label.toLowerCase()}',
                              ),
                              style: TextButton.styleFrom(
                                foregroundColor: _publicInk,
                                backgroundColor: index == _activeSection
                                    ? _publicLime
                                    : Colors.transparent,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 11,
                                ),
                                minimumSize: const Size(0, 42),
                                textStyle: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                                shape: const StadiumBorder(),
                              ),
                              onPressed: () => _scrollTo(destination),
                              child: Text(label),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              if (!compact) ...[
                _motionAction(),
                const SizedBox(width: 8),
                _adminAction(),
              ] else
                Builder(
                  builder: (context) => IconButton(
                    tooltip: 'Open Menu',
                    onPressed: Scaffold.of(context).openEndDrawer,
                    color: _publicInk,
                    icon: const Icon(Icons.menu_rounded),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
    bottom: const PreferredSize(
      preferredSize: Size.fromHeight(1),
      child: Divider(height: 1, color: _publicLine),
    ),
  );

  Widget _motionAction() => _PublicAction(
    key: const ValueKey('motion-toggle-btn'),
    id: 'public-motion',
    label: _effectiveReducedMotion ? 'Motion: Off' : 'Motion: On',
    icon: _effectiveReducedMotion
        ? Icons.motion_photos_off_outlined
        : Icons.motion_photos_on_outlined,
    onPressed: _systemReducedMotion ? null : _toggleReducedMotion,
    compact: true,
  );

  Widget _adminAction() => _PublicAction(
    key: const ValueKey('public-admin-btn'),
    id: 'public-admin',
    label: 'Admin Login',
    icon: Icons.person_outline_rounded,
    onPressed: _openAdminLogin,
    compact: true,
  );

  Widget _drawer() => Drawer(
    backgroundColor: _publicPaper,
    child: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'EcoSort',
                  style: _publicType(26, weight: FontWeight.w800),
                ),
              ),
              Builder(
                builder: (context) => IconButton(
                  tooltip: 'Close Menu',
                  onPressed: Scaffold.of(context).closeEndDrawer,
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final (index, (label, icon, destination))
              in _publicDestinations.indexed)
            Builder(
              builder: (context) => ListTile(
                key: ValueKey('public-drawer-${label.toLowerCase()}'),
                title: Text(label),
                leading: Icon(icon),
                selected: _activeSection == index,
                selectedColor: _publicInk,
                selectedTileColor: _publicLime,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                onTap: () {
                  Scaffold.of(context).closeEndDrawer();
                  _scrollTo(destination);
                },
              ),
            ),
          const Divider(height: 30, color: _publicLine),
          Align(alignment: Alignment.centerLeft, child: _motionAction()),
          const SizedBox(height: 10),
          Align(alignment: Alignment.centerLeft, child: _adminAction()),
        ],
      ),
    ),
  );

  Widget _contact() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 16,
    children: [
      LayoutBuilder(
        builder: (context, bounds) {
          final intro = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              const _PublicHeading(
                eyebrow: 'PLAY. LEARN. PROTECT.',
                title: 'Contact EcoSort',
                detail: 'Start your next adventure with a simple choice. Learn where waste belongs and bring those habits into everyday life.',
                light: true,
                maxSize: 48,
              ),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _PublicAction(
                    key: const ValueKey('footer-download-app'),
                    id: 'public-footer-download',
                    label: 'Download EcoSort',
                    icon: Icons.download_rounded,
                    onPressed: _showDownloadDialog,
                    lime: true,
                  ),
                  TextButton.icon(
                    onPressed: () => _scrollTo(_heroKey),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 50),
                    ),
                    icon: const Icon(Icons.north_rounded, size: 17),
                    label: const Text('Back to Top'),
                  ),
                ],
              ),
              const Text(
                'A public feedback form is currently unavailable.',
                style: TextStyle(color: Color(0xFFB8D6C6), fontSize: 15),
              ),
            ],
          );
          final art = ClipRRect(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(62),
              topRight: Radius.circular(23),
              bottomLeft: Radius.circular(23),
              bottomRight: Radius.circular(62),
            ),
            child: Image.asset(
              'assets/expedition/public/lagoon-panorama.webp',
              width: double.infinity,
              height: bounds.maxWidth >= 820 ? 220 : 170,
              fit: BoxFit.cover,
              alignment: const Alignment(0, -.27),
              excludeFromSemantics: true,
            ),
          );
          if (bounds.maxWidth < 820) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [intro, art],
            );
          }
          return Row(
            spacing: 44,
            children: [
              Expanded(child: intro),
              SizedBox(width: math.min(bounds.maxWidth * .40, 520), child: art),
            ],
          );
        },
      ),
      const Divider(height: 1, color: Color(0xFF38634F)),
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 8,
        spacing: 20,
        children: [
          Image.asset(
            'assets/expedition/public/logo.webp',
            width: 101,
            semanticLabel: 'EcoSort',
          ),
          Wrap(
            spacing: 5,
            runSpacing: 4,
            children: [
              for (final (label, target) in [
                ('About EcoSort', _aboutKey),
                ('Game Modes', _gamesKey),
                ('Learning Guide', _learnKey),
                ('Rankings', _leaderboardKey),
              ])
                TextButton(
                  onPressed: () => _scrollTo(target),
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                  child: Text(label),
                ),
              TextButton(
                onPressed: _openAdminLogin,
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                child: const Text('Admin Login'),
              ),
            ],
          ),
          Text(
            '© ${DateTime.now().year} EcoSort',
            style: const TextStyle(color: Color(0xFFB8D6C6)),
          ),
        ],
      ),
    ],
  );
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
  const _DownloadEcoSortDialog({required this.onDownload});

  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) => AlertDialog(
    icon: const Icon(Icons.android_rounded, color: _expeditionForest),
    title: const Text('Download EcoSort'),
    content: const SizedBox(
      width: 420,
      child: Text(
        'Download the APK on your Android phone and install it. '
        'Then open EcoSort and tap Create Account to register, or Log In if you already have an account.',
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Close'),
      ),
      FilledButton.icon(
        onPressed: () {
          Navigator.pop(context);
          onDownload();
        },
        icon: const Icon(Icons.download_rounded),
        label: const Text('Download Android APK'),
      ),
    ],
  );
}

import 'dart:async';

import 'package:flutter/material.dart';

import '../app.dart';
import '../home/lobby_screen.dart';
import '../settings/services/settings_controller.dart';
import '../theme/game_theme.dart';
import '../waste_catcher/gameplay/sorting_audio.dart';
import 'auth_repository.dart';
import 'expedition_scope.dart';
import 'expedition_ui.dart';
import 'identity_setup.dart';
import 'local_expedition.dart';
import 'welcome_screen.dart';
import 'onboarding.dart';

class ExpeditionApp extends StatefulWidget {
  const ExpeditionApp({
    required this.controller,
    required this.settings,
    this.auth = const UnavailableAuthRepository(),
    this.releaseFirstFrame,
    super.key,
  });

  final ExpeditionController controller;
  final SettingsController settings;
  final AuthRepository auth;
  final VoidCallback? releaseFirstFrame;

  @override
  State<ExpeditionApp> createState() => _ExpeditionAppState();
}

class _ExpeditionAppState extends State<ExpeditionApp>
    with WidgetsBindingObserver {
  final _audio = SortingAudio();
  bool _prepared = false, _playing = false;
  bool _foreground = true;
  bool _startupScheduled = false;
  ExpeditionPage _previousPage = ExpeditionPage.splash;
  int? _arrivalEpoch;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.controller.addListener(_expeditionChanged);
    widget.settings.addListener(_syncAudio);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_startupScheduled) return;
    _startupScheduled = true;
    final release = widget.releaseFirstFrame;
    if (release == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _start());
    } else {
      unawaited(_decodeSplash(release));
    }
  }

  Future<void> _decodeSplash(VoidCallback release) async {
    try {
      await Future.wait([
        for (final asset in [outpostArt, logoArt, mascotArt])
          precacheImage(AssetImage(asset), context),
      ]);
    } finally {
      release();
    }
    await WidgetsBinding.instance.waitUntilFirstFrameRasterized;
    _start();
  }

  void _start() {
    if (!mounted) return;
    _bootstrap();
    unawaited(_prepareAudio());
  }

  void _bootstrap() => unawaited(
    widget.controller.bootstrap(
      restoreAccount: () async {
        final result = await widget.auth.restore();
        return switch (result) {
          AuthSuccess(:final value) => value?.playerId,
          AuthRejected() => null,
        };
      },
      prepareDestination: (destination) async {
        if (widget.releaseFirstFrame != null &&
            destination == ExpeditionPage.lobby) {
          await precacheImage(const AssetImage(GameAssets.world), context);
        }
      },
    ),
  );

  void _expeditionChanged() {
    final controller = widget.controller;
    if (_previousPage == ExpeditionPage.splash &&
        controller.page != ExpeditionPage.splash &&
        controller.stage == StartupStage.ready) {
      _arrivalEpoch = controller.epoch;
    }
    _previousPage = controller.page;
    _syncAudio();
  }

  Future<void> _prepareAudio() async {
    await _audio.prepare();
    if (!mounted) return;
    _prepared = true;
    _syncAudio();
  }

  void _syncAudio() {
    if (!_prepared) return;
    _audio.syncFromSettings(widget.settings.state);
    final phase = widget.controller.page;
    final allowed =
        phase != ExpeditionPage.lobby &&
        phase != ExpeditionPage.splash &&
        phase != ExpeditionPage.recovery;
    final desired =
        widget.settings.loaded &&
        _foreground &&
        allowed &&
        _audio.effectiveMusicVolume > 0;
    if (_playing != desired) {
      _playing = desired;
      _audio.playing(desired);
    } else if (_playing) {
      _audio.updateMusicVolume();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_foreground) widget.controller.syncCampaign();
    _syncAudio();
    // Gameplay owns the native audio pool during a mission.
    if (_foreground && widget.controller.page != ExpeditionPage.lobby) {
      unawaited(_prepareAudio());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.controller.removeListener(_expeditionChanged);
    widget.settings.removeListener(_syncAudio);
    if (_playing) _audio.playing(false);
    widget.controller.dispose();
    widget.settings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final controller = widget.controller;
      final Widget home = switch (controller.page) {
        ExpeditionPage.splash => _BootSplash(controller),
        ExpeditionPage.recovery => ExpeditionScene(
          children: [
            const EcoLogo(height: 134, tagline: true),
            const ExplorerMascot(height: 160),
            ExpeditionPanel(
              children: [
                const ExpeditionHeading('Expedition ', 'Paused', ''),
                const SizedBox(height: 13),
                ExpeditionNotice(
                  controller.error ?? 'EcoSort could not open the expedition.',
                  error: true,
                ),
                const SizedBox(height: 14),
                ExpeditionButton(
                  'Retry',
                  busy: controller.busy,
                  onPressed: _bootstrap,
                  icon: Icons.refresh_rounded,
                ),
              ],
            ),
          ],
        ),
        ExpeditionPage.welcome => ExpeditionWelcome(
          controller: controller,
          auth: widget.auth,
        ),
        ExpeditionPage.identity => ExpeditionIdentitySetup(controller),
        ExpeditionPage.onboarding => ExpeditionOnboarding(
          player: controller.snapshot!,
          controller: controller,
        ),
        ExpeditionPage.lobby => LobbyScreen(
          repository: controller.repository!,
          initialData: controller.snapshot,
        ),
      };
      // The complete navigator belongs to the current session gate.
      return ExpeditionScope(
        controller: controller,
        child: EcoSortApp(
          key: ValueKey(controller.epoch),
          settingsController: widget.settings,
          home: _arrivalEpoch == controller.epoch
              ? _StartupArrival(child: home)
              : home,
        ),
      );
    },
  );
}

class _BootSplash extends StatefulWidget {
  const _BootSplash(this.controller);

  final ExpeditionController controller;

  @override
  State<_BootSplash> createState() => _BootSplashState();
}

class _BootSplashState extends State<_BootSplash> {
  Timer? _completion;
  bool _completionQueued = false;

  @override
  void dispose() {
    _completion?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final stage = controller.stage;
    final motion = expeditionMotion(context);
    final settingsReady = SettingsScope.maybeOf(context)?.loaded ?? true;
    final target = settingsReady ? stage.progress : 0.0;
    final lastLabel = controller.session == null
        ? StartupStage.newAdventure.label
        : StartupStage.restoring.label;
    return ExpeditionSplash(
      loading: TweenAnimationBuilder<double>(
        tween: Tween(begin: motion ? 0.0 : target, end: target),
        duration: motion ? const Duration(milliseconds: 410) : Duration.zero,
        curve: Curves.easeInOutSine,
        builder: (context, value, _) {
          final progress = motion ? value : target;
          final complete = stage == StartupStage.ready && progress == 1;
          if (complete && !_completionQueued) {
            _completionQueued = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              if (motion) {
                _completion = Timer(
                  const Duration(milliseconds: 90),
                  controller.finishStartupPresentation,
                );
              } else {
                controller.finishStartupPresentation();
              }
            });
          }
          return StartupLoading(
            progress: progress,
            label: complete
                ? StartupStage.ready.label
                : (stage == StartupStage.ready ||
                      stage == StartupStage.destination)
                ? lastLabel
                : stage.label,
            animateStatus: motion,
          );
        },
      ),
    );
  }
}

class _StartupArrival extends StatelessWidget {
  const _StartupArrival({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final motion = expeditionMotion(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: motion ? 1.0 : 0.0, end: 0.0),
      duration: motion ? const Duration(milliseconds: 160) : Duration.zero,
      child: child,
      builder: (context, opacity, destination) => Stack(
        fit: StackFit.expand,
        children: [
          destination!,
          if (motion && opacity > 0)
            AbsorbPointer(
              child: ExcludeSemantics(
                child: Opacity(
                  opacity: opacity,
                  child: ExpeditionSplash(
                    animate: false,
                    loading: StartupLoading(
                      progress: 1,
                      label: StartupStage.ready.label,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

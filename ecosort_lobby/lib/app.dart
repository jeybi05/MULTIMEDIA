import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'data/lobby_repository.dart';
import 'home/lobby_screen.dart';
import 'settings/data/local_settings_repository.dart';
import 'settings/services/settings_controller.dart';
import 'theme/game_theme.dart';

class EcoSortApp extends StatefulWidget {
  const EcoSortApp({
    this.repository,
    this.home,
    this.settingsController,
    super.key,
  }) : assert(repository != null || home != null);

  final LobbyRepository? repository;
  final Widget? home;
  final SettingsController? settingsController;

  @override
  State<EcoSortApp> createState() => _EcoSortAppState();
}

class _EcoSortAppState extends State<EcoSortApp> {
  SettingsController? _ownedController;

  SettingsController get _controller =>
      widget.settingsController ?? _ownedController!;

  @override
  void initState() {
    super.initState();
    if (widget.settingsController == null) {
      _ownedController = SettingsController(
        LocalSettingsRepository(const AndroidSettingsStorage()),
      );
      unawaited(_ownedController!.load());
    }
  }

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return SettingsScope(
      controller: controller,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final settings = controller.state;
          return MaterialApp(
            title: 'EcoSort',
            debugShowCheckedModeBanner: false,
            theme: GameTheme.themeFor(
              highContrast: settings.highContrastEnabled,
            ),
            builder: (context, child) {
              final media = MediaQuery.of(context);
              final baseScale = media.textScaler.scale(14) / 14;
              final combinedScale = (baseScale * settings.textScale.factor)
                  .clamp(0.85, 2.0);
              return MediaQuery(
                data: media.copyWith(
                  textScaler: TextScaler.linear(combinedScale),
                  disableAnimations:
                      media.disableAnimations || settings.reducedMotionEnabled,
                  highContrast:
                      media.highContrast || settings.highContrastEnabled,
                ),
                child: child ?? const SizedBox.shrink(),
              );
            },
            home: AnnotatedRegion<SystemUiOverlayStyle>(
              value: SystemUiOverlayStyle.light.copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: GameColors.deep,
                systemNavigationBarContrastEnforced: false,
              ),
              child: widget.home ?? LobbyScreen(repository: widget.repository!),
            ),
          );
        },
      ),
    );
  }
}

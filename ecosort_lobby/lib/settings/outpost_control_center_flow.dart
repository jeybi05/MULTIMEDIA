import 'package:flutter/material.dart';

import '../data/local_sorting_progress.dart';
import '../expedition/supabase_auth_repository.dart';
import 'data/local_settings_repository.dart';
import 'data/settings_repository.dart';
import 'data/support_report_gateway.dart';
import 'models/app_settings.dart';
import 'models/settings_defaults.dart';
import 'screens/about_ecosort_screen.dart';
import 'screens/accessibility_settings_screen.dart';
import 'screens/audio_settings_screen.dart';
import 'screens/control_center_screen.dart';
import 'screens/data_storage_screen.dart';
import 'screens/gameplay_settings_screen.dart';
import 'screens/graphics_settings_screen.dart';
import 'screens/help_support_screen.dart';
import 'screens/notification_settings_screen.dart';
import 'services/settings_controller.dart';

class OutpostControlCenterFlow extends StatefulWidget {
  const OutpostControlCenterFlow({
    required this.storage,
    this.progress,
    this.initialSettings,
    this.controller,
    super.key,
  });

  final SettingsStorage storage;
  final LocalSortingProgress? progress;
  final AppSettings? initialSettings;
  final SettingsController? controller;

  @override
  State<OutpostControlCenterFlow> createState() =>
      OutpostControlCenterFlowState();
}

class OutpostControlCenterFlowState extends State<OutpostControlCenterFlow> {
  LocalSettingsRepository? _repository;
  SettingsController? _ownedController;
  final _navKey = GlobalKey<NavigatorState>();

  SettingsController get controller => widget.controller ?? _ownedController!;

  @override
  void initState() {
    super.initState();
    if (widget.controller == null) {
      _repository = LocalSettingsRepository(widget.storage);
      _ownedController = SettingsController(
        _repository!,
        initialSettings: widget.initialSettings ?? SettingsDefaults.initial,
      );
      if (widget.initialSettings == null) {
        _ownedController!.load();
      }
    }
  }

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  bool maybePop() {
    if (_navKey.currentState?.canPop() == true) {
      _navKey.currentState!.pop();
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final activeController = controller;
    return SettingsScope(
      controller: activeController,
      child: Navigator(
        key: _navKey,
        initialRoute: '/control-center',
        observers: [HeroController()],
        onGenerateRoute: (settings) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => SettingsScope(
              controller: activeController,
              child: _routeWidget(settings.name ?? '/control-center'),
            ),
          );
        },
      ),
    );
  }

  Widget _routeWidget(String name) {
    return switch (name) {
      '/control-center' => ControlCenterScreen(
          onOpenCategory: _openCategory,
          onBack: () => Navigator.of(context).maybePop(),
        ),
      '/audio' => const AudioSettingsScreen(),
      '/graphics' => const GraphicsSettingsScreen(),
      '/gameplay' => const GameplaySettingsScreen(),
      '/accessibility' => const AccessibilitySettingsScreen(),
      '/notifications' => const NotificationSettingsScreen(),
      '/data-storage' => DataStorageScreen(progress: widget.progress),
      '/help' => HelpSupportScreen(
          playerId: widget.progress?.ecoPlayer,
          supportGateway: switch (mobileSupabase) {
            final client? => SupportReportGateway(client),
            null => null,
          },
        ),
      '/about' => const AboutEcoSortScreen(),
      _ => ControlCenterScreen(
          onOpenCategory: _openCategory,
          onBack: () => Navigator.of(context).maybePop(),
        ),
    };
  }

  void _openCategory(ControlCenterCategory category) {
    final activeController = controller;
    final route = switch (category) {
      ControlCenterCategory.audio => '/audio',
      ControlCenterCategory.graphics => '/graphics',
      ControlCenterCategory.gameplay => '/gameplay',
      ControlCenterCategory.accessibility => '/accessibility',
      ControlCenterCategory.notifications => '/notifications',
      ControlCenterCategory.dataStorage => '/data-storage',
      ControlCenterCategory.helpSupport => '/help',
      ControlCenterCategory.about => '/about',
    };
    _navKey.currentState?.push(
      MaterialPageRoute<void>(
        settings: RouteSettings(name: route),
        builder: (_) => SettingsScope(
          controller: activeController,
          child: _routeWidget(route),
        ),
      ),
    );
  }
}

/// Full-screen modal route for the Outpost Control Center
/// Used from Home Lobby settings button and Profile HQ.
Route<void> controlCenterRoute({
  required SettingsStorage storage,
  LocalSortingProgress? progress,
  AppSettings? initialSettings,
}) {
  return MaterialPageRoute<void>(
    settings: const RouteSettings(name: '/outpost-control-center'),
    builder: (_) => OutpostControlCenterFlow(
      storage: storage,
      progress: progress,
      initialSettings: initialSettings,
    ),
  );
}

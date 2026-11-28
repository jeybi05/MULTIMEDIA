import 'package:flutter/material.dart';

import 'expedition_ui.dart';
import 'local_expedition.dart';
import 'onboarding.dart';

class ExpeditionScope extends InheritedWidget {
  const ExpeditionScope({
    required this.controller,
    required super.child,
    super.key,
  });
  final ExpeditionController controller;

  static ExpeditionController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ExpeditionScope>()?.controller;

  @override
  bool updateShouldNotify(ExpeditionScope oldWidget) =>
      controller != oldWidget.controller;
}

Future<void> replayExpeditionOnboarding(BuildContext context) async {
  final controller = ExpeditionScope.maybeOf(context);
  if (controller == null || controller.page != ExpeditionPage.lobby) return;
  try {
    final player = await controller.refreshSnapshot();
    if (!context.mounted ||
        controller.page != ExpeditionPage.lobby ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    openExpeditionPage(context, ExpeditionOnboarding(player: player));
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('EcoSort could not open the tour. Try again.'),
        ),
      );
    }
  }
}

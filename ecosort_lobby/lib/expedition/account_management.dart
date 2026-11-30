import 'dart:async';

import 'package:flutter/material.dart';

import '../models/lobby_data.dart';
import '../profile/models/profile_models.dart';
import '../profile/screens/edit_profile_screen.dart';
import 'expedition_scope.dart';
import 'expedition_ui.dart';
import 'local_expedition.dart';
import 'onboarding.dart';
import 'welcome_screen.dart';

class ExpeditionAccountManagement extends StatefulWidget {
  const ExpeditionAccountManagement({
    required this.controller,
    required this.initial,
    required this.onIdentitySave,
    super.key,
  });

  final ExpeditionController controller;
  final LobbyData initial;
  final Future<void> Function(String name, String avatarId) onIdentitySave;

  @override
  State<ExpeditionAccountManagement> createState() =>
      _ExpeditionAccountManagementState();
}

class _ExpeditionAccountManagementState
    extends State<ExpeditionAccountManagement> {
  late LobbyData _player = widget.initial;

  Future<void> _edit() async {
    final player = _player.player;
    await Navigator.of(context).push<bool>(
      expeditionRoute(
        context,
        (_) => EditProfileScreen(
          initialName: player.displayName,
          initialAvatarId: player.avatarId,
          avatars: profileAvatarOptions(_player.economy),
          onSave: (name, avatar) async {
            await widget.onIdentitySave(name, avatar);
            final snapshot = await widget.controller.refreshSnapshot();
            if (mounted) setState(() => _player = snapshot);
          },
        ),
      ),
    );
  }

  Future<void> _signOut() async {
    final approved = await confirmExpedition(
      context,
      title: widget.controller.signedIn ? 'Sign Out?' : 'End Guest Session?',
      action: widget.controller.signedIn ? 'Sign Out' : 'End Guest Session',
      message: widget.controller.signedIn
          ? 'Pending runs are saved on this device and sync when you sign back in.'
          : 'Your explorer identity, campaign progress, archive, achievements, and preferences will stay on this device. You can resume the expedition from the welcome screen.',
    );
    if (mounted && approved == true) await widget.controller.signOut();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final controller = widget.controller;
      return ExpeditionScene(
        art: 'assets/art/profile/hq_hero.jpg',
        dark: true,
        back: controller.busy ? null : () => Navigator.pop(context),
        children: [
          const EcoLogo(height: 104),
          ExpeditionPanel(
            children: [
              ExpeditionHeading(
                'Expedition Identity ',
                '& Account',
                controller.signedIn
                    ? 'Signed-in Expedition'
                    : 'Local Guest Expedition',
              ),
              const SizedBox(height: 14),
              ExpeditionPlayerCard(_player),
              const SizedBox(height: 12),
              Text(
                controller.signedIn
                    ? 'Campaign syncs when connected'
                    : 'Active  •  Progress saved on this device',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: lime,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 5),
              SelectableText(
                'Local player ID: ${controller.session?.playerId ?? 'Unavailable'}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: mist, fontSize: 12),
              ),
              const SizedBox(height: 14),
              ExpeditionButton(
                'Edit Player Identity',
                primary: false,
                icon: Icons.edit_outlined,
                onPressed: controller.busy ? null : () => unawaited(_edit()),
              ),
              const SizedBox(height: 8),
              ExpeditionButton(
                'Replay Onboarding',
                primary: false,
                icon: Icons.replay_rounded,
                onPressed: controller.busy
                    ? null
                    : () => openExpeditionPage(
                        context,
                        ExpeditionOnboarding(player: _player),
                      ),
              ),
              Wrap(
                alignment: WrapAlignment.center,
                children: [
                  ExpeditionLink(
                    'Account Linking',
                    onPressed: controller.busy
                        ? null
                        : () => showExpeditionInformation(
                            context,
                            ExpeditionInformation.linking,
                          ),
                  ),
                  ExpeditionLink(
                    'Privacy Policy',
                    onPressed: controller.busy
                        ? null
                        : () => showExpeditionInformation(
                            context,
                            ExpeditionInformation.privacy,
                          ),
                  ),
                ],
              ),
              if (controller.error case final String error) ...[
                ExpeditionNotice(error, error: true),
                const SizedBox(height: 9),
              ],
              ExpeditionButton(
                controller.signedIn ? 'Sign Out' : 'End Guest Session',
                busy: controller.busy,
                icon: Icons.logout_rounded,
                onPressed: controller.busy ? null : () => unawaited(_signOut()),
              ),
            ],
          ),
        ],
      );
    },
  );
}

void openExpeditionAccount(
  BuildContext context,
  LobbyData player,
  Future<void> Function(String name, String avatarId) onIdentitySave,
) {
  final controller = ExpeditionScope.maybeOf(context);
  if (controller == null || controller.page != ExpeditionPage.lobby) return;
  openExpeditionPage(
    context,
    ExpeditionAccountManagement(
      controller: controller,
      initial: player,
      onIdentitySave: onIdentitySave,
    ),
  );
}

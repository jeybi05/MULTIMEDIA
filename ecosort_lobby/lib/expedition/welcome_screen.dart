import 'dart:async';

import 'package:flutter/material.dart';

import '../profile/widgets/profile_widgets.dart';

import '../models/lobby_data.dart';
import 'auth_repository.dart';
import 'auth_screen.dart';
import 'expedition_ui.dart';
import 'local_expedition.dart';

class ExpeditionWelcome extends StatelessWidget {
  const ExpeditionWelcome({
    required this.controller,
    required this.auth,
    super.key,
  });

  final ExpeditionController controller;
  final AuthRepository auth;

  @override
  Widget build(BuildContext context) {
    final hasGuest = controller.session != null;
    final height = MediaQuery.sizeOf(context).height;
    final available = auth.capabilities.contains(AuthCapability.signIn);
    final guestLabel = hasGuest ? 'Resume Expedition' : 'Continue as Guest';
    Widget guest(BuildContext _) => hasGuest
        ? ReturningExplorer(controller: controller)
        : GuestAccessScreen(controller: controller);
    void openAuth(AuthScreenMode mode) => openExpeditionPage(
      context,
      ExpeditionAuthScreen(
        mode: mode,
        repository: auth,
        guest: guest,
        guestLabel: guestLabel,
        onSignedIn: (session) => controller.openAccount(session.playerId),
      ),
    );
    return ExpeditionScene(
      topSpace: height < 700 ? 19 : 28,
      children: [
        EcoLogo(height: (height * .23).clamp(114.0, 182.0), tagline: true),
        const SizedBox(height: 10),
        Align(
          alignment: const Alignment(-.68, 0),
          child: ExplorerMascot(height: (height * .247).clamp(113.0, 216.0)),
        ),
        ExpeditionPanel(
          children: [
            const ExpeditionHeading(
              'Your expedition ',
              'starts here',
              'Sort waste, discover new materials, and explore a cleaner world.',
            ),
            const SizedBox(height: 15),
            ExpeditionButton(
              guestLabel,
              icon: Icons.explore_outlined,
              onPressed: () => openExpeditionPage(context, guest(context)),
            ),
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 9,
              runSpacing: 8,
              children: [
                SizedBox(
                  width: 141,
                  child: ExpeditionButton(
                    'Log In',
                    primary: false,
                    icon: Icons.login_rounded,
                    onPressed: () => openAuth(AuthScreenMode.login),
                  ),
                ),
                SizedBox(
                  width: 141,
                  child: ExpeditionButton(
                    'Create Account',
                    primary: false,
                    icon: Icons.person_add_alt_1_rounded,
                    onPressed: () => openAuth(AuthScreenMode.registration),
                  ),
                ),
              ],
            ),
            if (!available)
              const Padding(
                padding: EdgeInsets.only(top: 13),
                child: Text(
                  'Guest play is available offline. Online accounts are unavailable in this build.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: mist, fontSize: 12),
                ),
              ),
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                ExpeditionLink(
                  'Privacy Policy',
                  onPressed: () => showExpeditionInformation(
                    context,
                    ExpeditionInformation.privacy,
                  ),
                ),
                ExpeditionLink(
                  'Terms of Service',
                  onPressed: () => showExpeditionInformation(
                    context,
                    ExpeditionInformation.terms,
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class GuestAccessScreen extends StatelessWidget {
  const GuestAccessScreen({required this.controller, super.key});
  final ExpeditionController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final local = controller.session;
      return ExpeditionScene(
        back: controller.busy ? null : () => Navigator.pop(context),
        children: [
          const EcoLogo(height: 118),
          const ExplorerMascot(height: 186),
          ExpeditionPanel(
            children: [
              ExpeditionHeading(
                'Guest ',
                'Expedition',
                local == null
                    ? 'Your field guide is ready when you are.'
                    : 'Your local expedition is ready to resume.',
              ),
              const SizedBox(height: 15),
              const ExpeditionNotice(
                'Your identity, progress, and learning history are saved on this device. Clearing app storage or uninstalling can remove those records.',
              ),
              const SizedBox(height: 10),
              const Text(
                'Cloud sync and account linking require online services. Guest play works offline.',
                style: TextStyle(color: mist, height: 1.35),
              ),
              if (controller.error case final String error) ...[
                const SizedBox(height: 10),
                ExpeditionNotice(error, error: true),
              ],
              const SizedBox(height: 16),
              ExpeditionButton(
                local == null ? 'Continue as Guest' : 'Resume Expedition',
                icon: Icons.explore_rounded,
                busy: controller.busy,
                onPressed: controller.busy
                    ? null
                    : () => unawaited(
                        local == null
                            ? controller.startGuest()
                            : controller.resume(),
                      ),
              ),
              ExpeditionLink(
                'Back',
                onPressed: controller.busy
                    ? null
                    : () => Navigator.pop(context),
              ),
            ],
          ),
        ],
      );
    },
  );
}

class ReturningExplorer extends StatelessWidget {
  const ReturningExplorer({required this.controller, super.key});
  final ExpeditionController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final player = controller.snapshot;
      final identityReady = controller.session?.identityReady ?? false;
      return PopScope(
        canPop: !controller.busy,
        child: ExpeditionScene(
          back: controller.busy ? null : () => Navigator.pop(context),
          topSpace: 18,
          children: [
            const EcoLogo(height: 132, tagline: true),
            const ExplorerMascot(height: 172),
            ExpeditionPanel(
              children: [
                ExpeditionHeading(
                  'Welcome Back, ',
                  'Explorer!',
                  identityReady
                      ? 'Your expedition is right where you left it.'
                      : 'Your explorer identity is ready to finish.',
                ),
                if (player != null && identityReady) ...[
                  const SizedBox(height: 15),
                  ExpeditionPlayerCard(player),
                ],
                if (controller.error case final String error) ...[
                  const SizedBox(height: 12),
                  ExpeditionNotice(error, error: true),
                ],
                const SizedBox(height: 16),
                ExpeditionButton(
                  'Continue Expedition',
                  busy: controller.busy,
                  onPressed: controller.busy
                      ? null
                      : () => unawaited(controller.resume()),
                ),
                ExpeditionLink(
                  'Back to Welcome',
                  onPressed: controller.busy
                      ? null
                      : () =>
                            Navigator.of(context)
                                .popUntil((route) => route.isFirst),
                ),
              ],
            ),
          ],
        ),
      );
    },
  );
}

class ExpeditionPlayerCard extends StatelessWidget {
  const ExpeditionPlayerCard(this.snapshot, {super.key});
  final LobbyData snapshot;

  @override
  Widget build(BuildContext context) {
    final player = snapshot.player;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xff7cab9a)),
        gradient: const LinearGradient(
          colors: [Color(0xff214952), Color(0xff092630)],
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: player.avatarBorder ?? const Color(0xffc1ad6c),
                    width: 2,
                  ),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(11),
                    child: SizedBox.square(
                      dimension: 58,
                      child: PlayerPortraitArtwork(
                        asset: player.avatarAsset,
                        frame: player.avatarFrame,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  player.displayName,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            runSpacing: 6,
            spacing: 12,
            children: [
              _PlayerMetric(Icons.shield_outlined, 'Level ${player.level}'),
              _PlayerMetric(Icons.military_tech_outlined, player.rank),
              _PlayerMetric(Icons.bolt_rounded, '${player.totalXp} XP'),
              _PlayerMetric(Icons.star_rounded, '${snapshot.totalStars} stars'),
            ],
          ),
        ],
      ),
    );
  }
}

class _PlayerMetric extends StatelessWidget {
  const _PlayerMetric(this.icon, this.label);
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, color: lime, size: 16),
      const SizedBox(width: 4),
      Flexible(
        child: Text(
          label,
          style: const TextStyle(color: mist, fontWeight: FontWeight.w700),
        ),
      ),
    ],
  );
}

import 'package:flutter/material.dart';

import '../models/lobby_data.dart';
import '../theme/game_theme.dart';
import '../ui/game_controls.dart';
import '../ui/game_glyph.dart';
import '../ui/outpost_style.dart';

class LobbyHud extends StatelessWidget {
  const LobbyHud({
    required this.data,
    required this.onProfile,
    required this.onProgress,
    this.onHonors,
    this.onSettings,
    this.honorsBadgeCount = 0,
    super.key,
  });

  final LobbyData data;
  final VoidCallback onProfile;
  final VoidCallback onProgress;
  final VoidCallback? onHonors;
  final VoidCallback? onSettings;
  final int honorsBadgeCount;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          const Expanded(
            flex: 3,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: _Brand(),
            ),
          ),
          const SizedBox(width: 8),
          if (onHonors != null) ...[
            _HonorsShortcut(badgeCount: honorsBadgeCount, onPressed: onHonors!),
            const SizedBox(width: 6),
          ],
          if (onSettings != null) ...[
            _SettingsShortcut(onPressed: onSettings!),
            const SizedBox(width: 6),
          ],
          Flexible(
            flex: 2,
            child: Align(
              alignment: Alignment.centerRight,
              child: _ProgressBadge(
                percentage: (data.completion * 100).round(),
                onPressed: onProgress,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 11),
      _PlayerPlate(
        player: data.player,
        stars: data.totalStars,
        onProfile: onProfile,
      ),
    ],
  );
}

class _HonorsShortcut extends StatelessWidget {
  const _HonorsShortcut({required this.badgeCount, required this.onPressed});

  final int badgeCount;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: badgeCount > 0
          ? 'Hall of Honors, $badgeCount new or claimable'
          : 'Hall of Honors',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const ValueKey('lobby-honors-btn'),
          borderRadius: BorderRadius.circular(14),
          onTap: onPressed,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Ink(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: outpostGlass(context, radius: 14),
                child: const Icon(
                  Icons.emoji_events_rounded,
                  color: GameColors.gold,
                  size: 20,
                ),
              ),
              if (badgeCount > 0)
                Positioned(
                  right: -3,
                  top: -3,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: GameColors.gold,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$badgeCount',
                      style: outpostLabel(9.5, color: GameColors.deep),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsShortcut extends StatelessWidget {
  const _SettingsShortcut({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Outpost Control Center — Settings',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const ValueKey('lobby-settings-btn'),
          borderRadius: BorderRadius.circular(14),
          onTap: onPressed,
          child: Ink(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: outpostGlass(context, radius: 14),
            child: const Icon(
              Icons.tune_rounded,
              color: OutpostColors.mist,
              size: 20,
            ),
          ),
        ),
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) => Image.asset(
    GameAssets.logo,
    width: 158,
    height: 64,
    fit: BoxFit.contain,
    alignment: Alignment.centerLeft,
    semanticLabel: 'EcoSort',
  );
}

class _ProgressBadge extends StatelessWidget {
  const _ProgressBadge({required this.percentage, required this.onPressed});

  final int percentage;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => GamePressable(
    key: const ValueKey('player-progress'),
    label: 'Player Progress, $percentage percent complete',
    onPressed: onPressed,
    child: Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: outpostGlass(context, radius: 15),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox.square(
            dimension: 26,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox.square(
                  dimension: 25,
                  child: CircularProgressIndicator(
                    value: percentage / 100,
                    strokeWidth: 2,
                    color: GameColors.mint,
                    backgroundColor: GameColors.edge,
                  ),
                ),
                const GameGlyph(
                  Glyph.compass,
                  size: 15,
                  color: GameColors.mint,
                ),
              ],
            ),
          ),
          const SizedBox(width: 7),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('$percentage%', style: GameType.text(15, weight: 800)),
                  Text('PROGRESS', style: outpostLabel(9.5)),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _PlayerPlate extends StatelessWidget {
  const _PlayerPlate({
    required this.player,
    required this.stars,
    required this.onProfile,
  });

  final PlayerSummary player;
  final int stars;
  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: outpostGlass(context, radius: 16, edge: OutpostColors.metal),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(8, 7, 10, 7),
      child: Row(
        children: [
          GamePressable(
            key: const ValueKey('avatar-profile'),
            label:
                'Open profile for ${player.displayName}, level ${player.level}',
            onPressed: onProfile,
            child: SizedBox(
              width: 57,
              height: 59,
              child: Stack(
                alignment: Alignment.topCenter,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: GameColors.gold, width: 1.4),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Image.asset(
                      player.avatarAsset,
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                      errorBuilder: (_, _, _) => Image.asset(
                        GameAssets.avatar,
                        fit: BoxFit.cover,
                        excludeFromSemantics: true,
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF283A2B),
                        border: Border.all(color: GameColors.gold),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'LV ${player.level}',
                        style: outpostLabel(10, color: GameColors.gold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  player.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GameType.text(18, weight: 810, height: 1),
                ),
                const SizedBox(height: 5),
                AnimatedMeter(
                  value: player.xpProgress,
                  label: 'Experience toward level ${player.level + 1}',
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '${compactNumber(player.totalXp)} XP total',
                          style: GameType.text(
                            10.5,
                            weight: 700,
                            color: GameColors.ink,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          '${compactNumber(player.xpInLevel)}/${compactNumber(player.xpTarget)} to LV ${player.level + 1}',
                          style: GameType.text(
                            10.5,
                            weight: 650,
                            color: GameColors.muted,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(height: 33, width: 1, color: GameColors.edge),
          const SizedBox(width: 8),
          Semantics(
            label: '$stars total stars',
            excludeSemantics: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Row(
                  children: [
                    const GameGlyph(
                      Glyph.star,
                      size: 18,
                      color: GameColors.gold,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      '$stars',
                      style: GameType.text(
                        19,
                        weight: 800,
                        color: GameColors.gold,
                      ),
                    ),
                  ],
                ),
                Text('STARS', style: outpostLabel(10)),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class ContinueCard extends StatelessWidget {
  const ContinueCard({required this.data, required this.onPlay, super.key});

  final LobbyData data;
  final ValueChanged<PlayRecommendation> onPlay;

  @override
  Widget build(BuildContext context) {
    final next = data.recommendation;
    if (next == null) {
      return DecoratedBox(
        decoration: gamePanel(),
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Text(
            'No levels are available right now.',
            style: GameType.text(14),
          ),
        ),
      );
    }
    final game = next.mode.game;
    final tint = GameColors.forMode(game.mode);
    final first = data.player.gamesPlayed == 0;
    return DecoratedBox(
      decoration: outpostGlass(context, radius: 17, edge: OutpostColors.metal),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 9, 9, 9),
        child: Row(
          children: [
            IconTile(modeGlyph(game.mode), tint, size: 38),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    next.replay
                        ? 'PLAY IT AGAIN'
                        : first
                        ? 'FIRST CHALLENGE'
                        : 'UP NEXT',
                    style: outpostLabel(11, color: tint),
                  ),
                  const SizedBox(height: 3),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      game.name,
                      style: GameType.text(16, weight: 800),
                    ),
                  ),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Level ${next.level.number} · ${next.mode.cleared}/${next.mode.totalPublishedLevels} cleared',
                      style: GameType.text(
                        11,
                        color: GameColors.muted,
                        weight: 680,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 125),
              child: GameAction(
                branded: true,
                next.replay
                    ? 'Replay'
                    : first
                    ? 'Start playing'
                    : 'Continue',
                key: const ValueKey('continue-playing'),
                tint: tint,
                onPressed: () => onPlay(next),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

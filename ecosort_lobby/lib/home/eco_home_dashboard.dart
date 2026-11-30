import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../economy/cosmetic_catalog.dart';
import '../expedition/expedition_ui.dart' show ExplorerMascot;
import '../models/lobby_data.dart';
import '../theme/game_theme.dart';
import '../ui/game_controls.dart';
import '../ui/game_glyph.dart';

class EcoHomeDashboard extends StatelessWidget {
  const EcoHomeDashboard({
    required this.data,
    required this.onProgress,
    required this.onProfile,
    required this.onHonors,
    required this.onSettings,
    required this.onWallet,
    required this.onShop,
    required this.onDaily,
    required this.onCollection,
    required this.onWardrobe,
    required this.onStation,
    required this.onContinue,
    this.dailyReward = false,
    this.newGear = false,
    this.notices,
    super.key,
  });
  final LobbyData data;
  final VoidCallback onProgress, onProfile, onHonors, onSettings, onWallet;
  final VoidCallback onShop, onDaily, onCollection, onWardrobe;
  final ValueChanged<ModeProgress> onStation;
  final ValueChanged<PlayRecommendation> onContinue;
  final bool dailyReward, newGear;
  final Widget? notices;

  @override
  Widget build(BuildContext context) {
    final player = data.player;
    final name = player.displayName.trim().split(RegExp(r'\s+')).first;
    final recommendation = data.recommendation;
    final scaled = MediaQuery.textScalerOf(context).scale(14) / 14;
    return SingleChildScrollView(
      key: const PageStorageKey('eco-home-scroll'),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 630),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(11, 3, 11, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _HomeHeader(
                  data: data,
                  onProgress: onProgress,
                  onHonors: onHonors,
                  onSettings: onSettings,
                ),
                const SizedBox(height: 5),
                _PlayerHud(
                  data: data,
                  onProfile: onProfile,
                  onWallet: onWallet,
                ),
                _WelcomeStage(
                  height: 144 + math.max(0, (scaled - 1) * 122),
                  name: name,
                  returning: player.gamesPlayed > 0,
                  outfit: equippedCosmetic(
                    data.economy,
                    EquipmentSlot.mascotOutfit,
                  )?.art,
                  onWardrobe: onWardrobe,
                ),
                ?notices,
                for (final mode in data.modes)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _HomeStation(
                      mode: mode,
                      onOpen: () => onStation(mode),
                    ),
                  ),
                if (recommendation != null)
                  _NextMission(
                    recommendation,
                    action: () => onContinue(recommendation),
                  ),
                const SizedBox(height: 9),
                LayoutBuilder(
                  builder: (context, area) {
                    final columns = scaled > 1.30 || area.maxWidth < 300
                        ? 2
                        : 4;
                    final width = (area.maxWidth - (columns - 1) * 7) / columns;
                    return Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: [
                        _FeatureTile(
                          'Shop',
                          'shop',
                          width,
                          onShop,
                          badge: newGear,
                          tileKey: 'home-shop',
                        ),
                        _FeatureTile(
                          'Daily Challenge',
                          'daily',
                          width,
                          onDaily,
                          badge: dailyReward,
                          tileKey: 'home-daily',
                        ),
                        _FeatureTile(
                          'Achievements',
                          'honors',
                          width,
                          onHonors,
                          tileKey: 'home-honors',
                        ),
                        _FeatureTile(
                          'Collection',
                          'collection',
                          width,
                          onCollection,
                          tileKey: 'home-collection',
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class EcoHomeScenery extends StatelessWidget {
  const EcoHomeScenery({super.key});

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.highContrastOf(context)) return const SizedBox.shrink();
    return const RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image(
            image: AssetImage('${homeArt}lagoon.jpg'),
            fit: BoxFit.cover,
            alignment: Alignment(0, -.04),
            excludeFromSemantics: true,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x43071d22),
                  Color(0x00071d22),
                  Color(0x13071d22),
                  Color(0xff06242b),
                ],
                stops: [0, .24, .68, 1],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

BoxDecoration _hudFrame(BuildContext context, {double radius = 22}) {
  final contrast = MediaQuery.highContrastOf(context);
  return BoxDecoration(
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(
      color: contrast ? OutpostColors.cream : const Color(0xff6ce0df),
      width: 1.35,
    ),
    gradient: LinearGradient(
      begin: Alignment.topRight,
      end: Alignment.bottomLeft,
      colors: contrast
          ? const [OutpostColors.ink, OutpostColors.ink]
          : const [Color(0xff1b6970), Color(0xf8063642), Color(0xfc03242d)],
      stops: contrast ? null : const [0, .39, 1],
    ),
    boxShadow: const [
      BoxShadow(color: Color(0x9300090e), blurRadius: 11, offset: Offset(0, 4)),
    ],
  );
}

TextStyle _heroText(
  double size, {
  Color color = OutpostColors.cream,
  double weight = 800,
  double height = 1.06,
}) =>
    GameType.text(size, weight: weight, color: color, height: height).copyWith(
      shadows: const [
        Shadow(color: Color(0xe000171b), blurRadius: 3, offset: Offset(0, 2)),
      ],
    );

Widget _picture(
  String art, {
  double? width,
  double? height,
  BoxFit fit = BoxFit.contain,
}) => Image.asset(
  '$homeArt$art',
  width: width,
  height: height,
  fit: fit,
  excludeFromSemantics: true,
);

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({
    required this.data,
    required this.onProgress,
    required this.onHonors,
    required this.onSettings,
  });
  final LobbyData data;
  final VoidCallback onProgress, onHonors, onSettings;
  @override
  Widget build(BuildContext context) {
    final pct = '${(data.completion * 100).round()}%';
    return Row(
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: Semantics(
              label: 'EcoSort',
              child: Image.asset(
                GameAssets.logo,
                height: 65,
                fit: BoxFit.contain,
                excludeFromSemantics: true,
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        _iconButton(
          context,
          'Hall of Honors',
          const ValueKey('lobby-honors-btn'),
          _picture('trophy.png', width: 30, height: 30),
          onHonors,
        ),
        const SizedBox(width: 6),
        _iconButton(
          context,
          'Outpost Control Center — Settings',
          const ValueKey('lobby-settings-btn'),
          const Icon(Icons.tune_rounded, size: 24, color: Color(0xffb5eff1)),
          onSettings,
        ),
        const SizedBox(width: 6),
        GamePressable(
          label: 'Player Progress, $pct complete',
          key: const ValueKey('player-progress'),
          semanticContainer: true,
          onPressed: onProgress,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: _hudFrame(context, radius: 24),
            child: Row(
              children: [
                SizedBox.square(
                  dimension: 24,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CircularProgressIndicator(
                        value: data.completion,
                        strokeWidth: 2,
                        color: OutpostColors.lime,
                        backgroundColor: const Color(0xff386b70),
                      ),
                      const Icon(
                        Icons.explore_outlined,
                        color: OutpostColors.lime,
                        size: 15,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 5),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(pct, style: _heroText(17)),
                    Text(
                      'PROGRESS',
                      style: _heroText(9, color: OutpostColors.mist),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _iconButton(
    BuildContext context,
    String title,
    Key key,
    Widget icon,
    VoidCallback action,
  ) => GamePressable(
    label: title,
    key: key,
    semanticContainer: true,
    onPressed: action,
    child: Container(
      width: 46,
      height: 46,
      decoration: _hudFrame(context, radius: 16),
      alignment: Alignment.center,
      child: icon,
    ),
  );
}

class _PlayerHud extends StatelessWidget {
  const _PlayerHud({
    required this.data,
    required this.onProfile,
    required this.onWallet,
  });
  final LobbyData data;
  final VoidCallback onProfile, onWallet;
  @override
  Widget build(BuildContext context) {
    final player = data.player;
    return Container(
      decoration: _hudFrame(context, radius: 24),
      padding: const EdgeInsets.fromLTRB(6, 5, 10, 5),
      child: Row(
        children: [
          GamePressable(
            key: const ValueKey('avatar-profile'),
            label:
                'Open profile for ${player.displayName}, level ${player.level}',
            semanticContainer: true,
            onPressed: onProfile,
            child: SizedBox(
              width: 61,
              height: 64,
              child: Stack(
                alignment: Alignment.topCenter,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [
                          OutpostColors.cream,
                          player.avatarBorder ?? GameColors.gold,
                          const Color(0xffa96923),
                        ],
                      ),
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        player.avatarAsset,
                        fit: BoxFit.cover,
                        excludeFromSemantics: true,
                        errorBuilder: (_, _, _) =>
                            Image.asset(GameAssets.avatar, fit: BoxFit.cover),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xff36241a),
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(
                          color: player.avatarBorder ?? GameColors.gold,
                        ),
                      ),
                      child: Text(
                        'LV ${player.level}',
                        style: _heroText(11, color: GameColors.gold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  player.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _heroText(19, weight: 880),
                ),
                const SizedBox(height: 3),
                AnimatedMeter(
                  value: player.xpProgress,
                  label: 'Experience toward level ${player.level + 1}',
                  tint: OutpostColors.lime,
                  height: 5,
                ),
                const SizedBox(height: 3),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 6,
                  runSpacing: 2,
                  children: [
                    Text(
                      '${compactNumber(player.totalXp)} XP total',
                      style: _heroText(11, weight: 750),
                    ),
                    Text(
                      '${player.xpInLevel}/${player.xpTarget} to LV ${player.level + 1}',
                      style: _heroText(11, color: OutpostColors.mist),
                    ),
                  ],
                ),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 7,
                  children: [
                    Text(
                      player.rank,
                      style: _heroText(10, color: OutpostColors.lime),
                    ),
                    GamePressable(
                      key: const ValueKey('home-wallet'),
                      semanticContainer: true,
                      label:
                          '${compactNumber(data.economy?.balance ?? 0)} EcoCoins, open wallet',
                      onPressed: onWallet,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Text(
                          '◉ ${compactNumber(data.economy?.balance ?? 0)} EcoCoins',
                          style: _heroText(10.5, color: GameColors.gold),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 7),
          Container(
            padding: const EdgeInsets.only(left: 7),
            decoration: const BoxDecoration(
              border: Border(left: BorderSide(color: Color(0xff2b858a))),
            ),
            child: Semantics(
              label: '${data.totalStars} total stars',
              excludeSemantics: true,
              child: Column(
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        color: GameColors.gold,
                        size: 22,
                      ),
                      Text(
                        '${data.totalStars}',
                        style: _heroText(
                          21,
                          color: GameColors.gold,
                          weight: 880,
                        ),
                      ),
                    ],
                  ),
                  Text('STARS', style: _heroText(10)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WelcomeStage extends StatelessWidget {
  const _WelcomeStage({
    required this.height,
    required this.name,
    required this.returning,
    required this.onWardrobe,
    this.outfit,
  });
  final double height;
  final String name;
  final bool returning;
  final VoidCallback onWardrobe;
  final String? outfit;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: LayoutBuilder(
      builder: (context, size) => Stack(
        children: [
          Positioned(
            left: -2,
            width: size.maxWidth * .45,
            top: 5,
            bottom: 2,
            child: GamePressable(
              key: const ValueKey('home-mascot'),
              label: 'Open Mascot Wardrobe',
              semanticContainer: true,
              onPressed: onWardrobe,
              child: ExplorerMascot(height: height - 7, outfit: outfit),
            ),
          ),
          Positioned(
            left: size.maxWidth * .42,
            width: size.maxWidth * .57,
            bottom: 4,
            top: height * .19,
            child: Stack(
              fit: StackFit.expand,
              children: [
                _picture('plaque.png', fit: BoxFit.fill),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 15, 16, 13),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          returning ? 'Welcome Back,' : 'Welcome,',
                          textAlign: TextAlign.center,
                          style: _heroText(15, weight: 870),
                        ),
                        Text(
                          '$name!',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: _heroText(
                            21,
                            color: const Color(0xffffe487),
                            weight: 890,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Flexible(
                          child: Text(
                            returning
                                ? 'Continue your EcoSort expedition and keep our environment clean!'
                                : 'Start your EcoSort expedition and help protect our environment!',
                            textAlign: TextAlign.center,
                            style: _heroText(
                              11,
                              color: const Color(0xffedf8ef),
                              weight: 730,
                              height: 1.12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _HomeStation extends StatelessWidget {
  const _HomeStation({required this.mode, required this.onOpen});
  final ModeProgress mode;
  final VoidCallback onOpen;
  @override
  Widget build(BuildContext context) {
    final (accent, surface, copy, mark, id) = switch (mode.game.mode) {
      GameMode.catcher => (
        const Color(0xffffa242),
        const Color(0xff83401a),
        'Catch and sort waste into the right bins!',
        Icons.recycling_rounded,
        'station-catcher',
      ),
      GameMode.maze => (
        const Color(0xffc8fe43),
        const Color(0xff115038),
        'Navigate the maze and sort waste correctly!',
        Icons.grid_view_rounded,
        'station-maze',
      ),
      GameMode.quiz => (
        const Color(0xffc783fb),
        const Color(0xff48217b),
        'Test your environmental knowledge!',
        Icons.science_outlined,
        'landmark-quiz',
      ),
    };
    final rounded = BorderRadius.circular(22);
    final highContrast = MediaQuery.highContrastOf(context);
    final tint = GameMode.catcher == mode.game.mode
        ? const Color(0xffffdb98)
        : Colors.white;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: rounded,
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: .45),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: rounded,
        child: Stack(
          children: [
            Positioned.fill(
              child: ColoredBox(
                color: highContrast ? OutpostColors.ink : surface,
              ),
            ),
            Positioned.fill(
              child: LayoutBuilder(
                builder: (context, box) => Align(
                  alignment: Alignment.centerLeft,
                  child: SizedBox(
                    width: box.maxWidth * .51,
                    height: box.maxHeight,
                    child: _picture(
                      '${mode.game.mode.name}.jpg',
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      Colors.transparent,
                      (highContrast ? OutpostColors.ink : surface).withValues(
                        alpha: .96,
                      ),
                      Color.lerp(
                        surface,
                        OutpostColors.ink,
                        highContrast ? 1 : .37,
                      )!,
                    ],
                    stops: const [0, .32, .49, 1],
                  ),
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: rounded,
                border: Border.all(
                  color: highContrast ? OutpostColors.cream : accent,
                  width: 1.8,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(5, 7, 8, 7),
                child: LayoutBuilder(
                  builder: (context, size) {
                    final fraction =
                        MediaQuery.textScalerOf(context).scale(13) > 17
                        ? .33
                        : .43;
                    return Row(
                      children: [
                        SizedBox(width: size.maxWidth * fraction),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  DecoratedBox(
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: surface,
                                      border: Border.all(color: accent),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.all(4),
                                      child: Icon(mark, size: 16, color: tint),
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: Text(
                                      mode.game.name,
                                      style: _heroText(15.3, weight: 880),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                copy,
                                style: _heroText(
                                  10.8,
                                  color: Colors.white,
                                  weight: 660,
                                ),
                              ),
                              const SizedBox(height: 3),
                              SizedBox(
                                width: double.infinity,
                                child: Wrap(
                                  spacing: 6,
                                  runSpacing: 2,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  alignment: WrapAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      '★ ${mode.cleared}/${mode.totalPublishedLevels}',
                                      style: _heroText(
                                        12,
                                        color: GameColors.gold,
                                      ),
                                    ),
                                    GameAction(
                                      'Play',
                                      onPressed: mode.available ? onOpen : null,
                                      branded: true,
                                      key: ValueKey(id),
                                      glyph: Glyph.arrow,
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
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NextMission extends StatelessWidget {
  const _NextMission(this.next, {required this.action});
  final PlayRecommendation next;
  final VoidCallback action;
  @override
  Widget build(BuildContext context) => Container(
    decoration: _hudFrame(context),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    child: Row(
      children: [
        _picture('compass.png', width: 46, height: 46),
        const SizedBox(width: 4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('UP NEXT', style: _heroText(10.5, color: GameColors.gold)),
              Text(next.mode.game.name, style: _heroText(15.5)),
              Text(
                'Level ${next.level.number} · ${next.mode.cleared}/${next.mode.totalPublishedLevels} cleared',
                style: _heroText(10.5, color: OutpostColors.mist),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 138),
          child: GameAction(
            next.mode.hasPlayed ? 'Continue' : 'Start playing',
            key: const ValueKey('continue-playing'),
            branded: true,
            onPressed: action,
          ),
        ),
      ],
    ),
  );
}

class _FeatureTile extends StatelessWidget {
  const _FeatureTile(
    this.label,
    this.art,
    this.width,
    this.action, {
    required this.tileKey,
    this.badge = false,
  });
  final String label, art, tileKey;
  final double width;
  final VoidCallback action;
  final bool badge;
  @override
  Widget build(BuildContext context) => GamePressable(
    key: ValueKey(tileKey),
    label: badge ? '$label, new rewards available' : label,
    semanticContainer: true,
    onPressed: action,
    child: Container(
      width: width,
      constraints: const BoxConstraints(minHeight: 67),
      decoration: _hudFrame(context, radius: 15),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(3, 3, 3, 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(child: _picture('$art.png', width: 44, height: 42)),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: _heroText(11.5, weight: 840),
                ),
              ],
            ),
          ),
          if (badge)
            const Positioned(
              right: 2,
              top: 2,
              child: Icon(Icons.error, color: Color(0xffff784f), size: 14),
            ),
        ],
      ),
    ),
  );
}

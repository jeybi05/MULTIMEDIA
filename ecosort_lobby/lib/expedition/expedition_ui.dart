import 'dart:async';

import 'package:flutter/material.dart';

import '../economy/cosmetic_catalog.dart';
import 'supabase_auth_repository.dart';

import '../settings/services/settings_controller.dart';
import '../waste_catcher/gameplay/sorting_audio.dart';
import '../theme/game_theme.dart';
import '../ui/outpost_style.dart';
import 'splash_motion.dart';

const outpostArt = GameAssets.welcomeScene;
const logoArt = GameAssets.logo;
const mascotArt = 'assets/mascot/explorer.png';
const lime = OutpostColors.lime;
const ink = OutpostColors.ink;
const mist = OutpostColors.mist;

bool expeditionMotion(BuildContext context) =>
    !MediaQuery.disableAnimationsOf(context) &&
    (SettingsScope.maybeOf(context)?.state.effectiveInterfaceAnimations ??
        true);

void expeditionFeedback(BuildContext context) {
  final audio = SortingAudio();
  final settings = SettingsScope.maybeOf(context)?.state;
  if (settings != null) audio.syncFromSettings(settings);
  audio.cue('button', tactile: true);
}

class ExpeditionScene extends StatelessWidget {
  const ExpeditionScene({
    required this.children,
    this.back,
    this.art = outpostArt,
    this.alignment = Alignment.center,
    this.topSpace = 4,
    this.dark = false,
    super.key,
  });

  final List<Widget> children;
  final VoidCallback? back;
  final String art;
  final Alignment alignment;
  final double topSpace;
  final bool dark;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: ink,
    body: Stack(
      fit: StackFit.expand,
      children: [
        SceneArt(art: art, alignment: alignment, dark: dark),
        SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => Scrollbar(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 22),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: 446,
                      minHeight: (constraints.maxHeight - 26).clamp(
                        0,
                        double.infinity,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (back != null)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: const Color(0xdb072832),
                                border: Border.all(
                                  color: const Color(0xff92b9b8),
                                ),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: IconButton(
                                tooltip: 'Back',
                                icon: const Icon(
                                  Icons.arrow_back_ios_new_rounded,
                                  size: 19,
                                ),
                                onPressed: back,
                              ),
                            ),
                          ),
                        SizedBox(height: topSpace),
                        ...children,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class SceneArt extends StatelessWidget {
  const SceneArt({
    this.art = outpostArt,
    this.alignment = Alignment.center,
    this.dark = false,
    this.splash = false,
    this.overlay,
    super.key,
  });
  final String art;
  final Alignment alignment;
  final bool dark, splash;
  final Widget? overlay;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Image.asset(
        art,
        fit: BoxFit.cover,
        alignment: alignment,
        excludeFromSemantics: true,
      ),
      ?overlay,
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: splash
                ? const [
                    Color(0x2b05242a),
                    Colors.transparent,
                    Color(0xa504161c),
                  ]
                : [
                    const Color(0x22052a33),
                    dark ? const Color(0x75031b24) : const Color(0x23031b24),
                    const Color(0xd0072028),
                  ],
            stops: const [0, 0.49, 1],
          ),
        ),
      ),
    ],
  );
}

class EcoLogo extends StatelessWidget {
  const EcoLogo({this.height = 152, this.tagline = false, super.key});
  final double height;
  final bool tagline;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Image.asset(
        logoArt,
        height: height,
        semanticLabel: 'EcoSort',
        fit: BoxFit.contain,
      ),
      if (tagline) ...[
        const SizedBox(height: 4),
        Text(
          'Explore. Learn. Protect.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: Colors.white,
            fontStyle: FontStyle.italic,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
            shadows: const [
              Shadow(color: ink, blurRadius: 9, offset: Offset(0, 2)),
            ],
          ),
        ),
      ],
    ],
  );
}

class ExplorerMascot extends StatelessWidget {
  const ExplorerMascot({
    required this.height,
    this.outfit,
    this.cosmetic,
    super.key,
  });
  final double height;
  final String? outfit;
  final CosmeticItem? cosmetic;

  @override
  Widget build(BuildContext context) {
    final source = cosmetic?.art ?? outfit;
    if (source != null && cosmetic?.mascotOverlay == true) {
      return Center(
        child: SizedBox(
          height: height,
          child: AspectRatio(
            aspectRatio: 980 / 1220,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  mascotArt,
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                ),
                Image(
                  image: cosmeticImage(source),
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Image(
      image: cosmeticImage(source ?? mascotArt),
      height: height,
      fit: BoxFit.contain,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) =>
          Image.asset(mascotArt, height: height, fit: BoxFit.contain),
    );
  }
}

class ExpeditionPanel extends StatelessWidget {
  const ExpeditionPanel({
    required this.children,
    this.accent = true,
    super.key,
  });

  final List<Widget> children;
  final bool accent;

  @override
  Widget build(BuildContext context) => OutpostFrame(
    accent: accent,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

class ExpeditionHeading extends StatelessWidget {
  const ExpeditionHeading(
    this.leading,
    this.accent,
    this.subtitle, {
    super.key,
  });
  final String leading, accent, subtitle;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Semantics(
        container: true,
        header: true,
        child: Text.rich(
          TextSpan(
            text: leading,
            children: [
              TextSpan(
                text: accent,
                style: const TextStyle(color: lime),
              ),
            ],
          ),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            color: const Color(0xfffff4dd),
            fontWeight: FontWeight.w900,
            fontStyle: FontStyle.italic,
            shadows: const [
              Shadow(
                blurRadius: 5,
                color: Color(0xcc001015),
                offset: Offset(0, 2),
              ),
            ],
          ),
        ),
      ),
      if (subtitle.isNotEmpty) ...[
        const SizedBox(height: 5),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(color: mist, height: 1.35),
        ),
      ],
    ],
  );
}

class ExpeditionButton extends StatelessWidget {
  const ExpeditionButton(
    this.label, {
    required this.onPressed,
    this.icon = Icons.chevron_right_rounded,
    this.primary = true,
    this.busy = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool primary, busy;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;
    final radius = BorderRadius.circular(primary ? 30 : 13);
    final shape = RoundedRectangleBorder(borderRadius: radius);
    final tone = primary ? const Color(0xfff9ffe8) : const Color(0xffeafffb);
    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: primary && enabled
              ? const [
                  BoxShadow(
                    color: Color(0x667ab32a),
                    blurRadius: 12,
                    spreadRadius: 1,
                  ),
                  BoxShadow(
                    color: Color(0xa3001c1a),
                    blurRadius: 5,
                    offset: Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                width: primary ? 1.6 : 1,
                color: !enabled
                    ? const Color(0xff5b7565)
                    : primary
                    ? const Color(0xffd7f26d)
                    : const Color(0xff82adac),
              ),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: !enabled
                    ? const [Color(0xff334849), Color(0xff223738)]
                    : primary
                    ? OutpostColors.action.colors
                    : const [
                        Color(0xff355862),
                        Color(0xff123741),
                        Color(0xff16434c),
                      ],
                stops: primary && enabled ? OutpostColors.action.stops : null,
              ),
            ),
            child: InkWell(
              onTap: enabled
                  ? () {
                      expeditionFeedback(context);
                      onPressed!();
                    }
                  : null,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: primary ? 52 : 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 8,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (busy)
                        const Padding(
                          padding: EdgeInsets.only(right: 9),
                          child: SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: lime,
                            ),
                          ),
                        ),
                      Flexible(
                        child: Text(
                          busy ? 'Please wait…' : label,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: enabled || busy ? tone : mist,
                            fontSize: primary ? 18 : 14,
                            fontWeight: FontWeight.w900,
                            fontStyle: primary
                                ? FontStyle.italic
                                : FontStyle.normal,
                            shadows: const [
                              Shadow(
                                color: Color(0xb3001901),
                                offset: Offset(0, 1),
                                blurRadius: 4,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (!busy && icon != null) ...[
                        const SizedBox(width: 5),
                        Icon(icon, size: primary ? 23 : 17, color: tone),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ExpeditionLink extends StatelessWidget {
  const ExpeditionLink(this.label, {required this.onPressed, super.key});
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onPressed == null
        ? null
        : () {
            expeditionFeedback(context);
            onPressed!();
          },
    style: TextButton.styleFrom(
      minimumSize: const Size(48, 48),
      foregroundColor: lime,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    ),
    child: Text(
      label,
      textAlign: TextAlign.center,
      style: const TextStyle(
        fontWeight: FontWeight.w800,
        decoration: TextDecoration.underline,
        decorationColor: lime,
      ),
    ),
  );
}

class ExpeditionNotice extends StatelessWidget {
  const ExpeditionNotice(this.message, {this.error = false, super.key});
  final String message;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final tone = error ? const Color(0xffffd5b6) : const Color(0xffc6e9dd);
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: error ? const Color(0x573f2418) : const Color(0x6b05242a),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: tone.withValues(alpha: .48)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              error ? Icons.error_outline_rounded : Icons.info_outline_rounded,
              color: tone,
              size: 19,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: tone, fontSize: 13, height: 1.34),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ExpeditionField extends StatelessWidget {
  const ExpeditionField({
    required this.label,
    required this.controller,
    required this.icon,
    this.validator,
    this.onChanged,
    this.enabled = true,
    this.obscured = false,
    this.visibility,
    this.keyboard,
    this.hints,
    this.maxLength,
    this.action,
    this.onSubmitted,
    super.key,
  });

  final String label;
  final TextEditingController controller;
  final IconData icon;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged, onSubmitted;
  final bool enabled, obscured;
  final VoidCallback? visibility;
  final TextInputType? keyboard;
  final Iterable<String>? hints;
  final int? maxLength;
  final TextInputAction? action;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(11);
    OutlineInputBorder outline(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: color, width: width),
        );
    return Semantics(
      label: label,
      child: TextFormField(
        controller: controller,
        enabled: enabled,
        validator: validator,
        onChanged: onChanged,
        onFieldSubmitted: onSubmitted,
        keyboardType: keyboard,
        autofillHints: hints,
        obscureText: obscured,
        maxLength: maxLength,
        textInputAction: action ?? TextInputAction.next,
        enableSuggestions: visibility == null,
        autocorrect: visibility == null,
        style: const TextStyle(color: Color(0xfff6ffff), fontSize: 14),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Color(0xffd0e4e1)),
          prefixIcon: Icon(icon, size: 20, color: const Color(0xffe2eeec)),
          prefixIconConstraints: const BoxConstraints(
            minWidth: 42,
            minHeight: 46,
          ),
          suffixIcon: visibility == null
              ? null
              : IconButton(
                  tooltip: obscured
                      ? 'Show ${label.toLowerCase()}'
                      : 'Hide ${label.toLowerCase()}',
                  icon: Icon(
                    obscured
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 21,
                  ),
                  onPressed: enabled ? visibility : null,
                ),
          isDense: true,
          filled: true,
          fillColor: const Color(0xff173b47),
          counterText: '',
          errorMaxLines: 4,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 12,
            horizontal: 9,
          ),
          enabledBorder: outline(const Color(0xff9eb8b7)),
          disabledBorder: outline(const Color(0xff648481)),
          focusedBorder: outline(lime, 1.8),
          errorBorder: outline(const Color(0xffffb591)),
          focusedErrorBorder: outline(const Color(0xffffb591), 1.8),
          errorStyle: const TextStyle(color: Color(0xffffcfb6)),
        ),
      ),
    );
  }
}

class ExpeditionSplash extends StatelessWidget {
  const ExpeditionSplash({
    required this.loading,
    this.animate = true,
    super.key,
  });

  final Widget loading;
  final bool animate;

  @override
  Widget build(BuildContext context) => animate
      ? SplashMotion(
          backgroundAsset: outpostArt,
          mascotAsset: mascotArt,
          builder: _compose,
        )
      : _compose(context, null);

  Widget _compose(BuildContext context, SplashMotionLayers? motion) => Scaffold(
    backgroundColor: ink,
    body: Stack(
      fit: StackFit.expand,
      children: [
        SceneArt(splash: true, overlay: motion?.water()),
        ?motion?.birds(context),
        SafeArea(
          child: LayoutBuilder(
            builder: (context, box) {
              final height = box.maxHeight;
              final width = box.maxWidth;
              final logoHeight = (height * .24).clamp(80.0, 235.0);
              final mascotHeight = (height * .39).clamp(105.0, width * .83);
              return Stack(
                children: [
                  Positioned(
                    left: 12,
                    right: 12,
                    top: height * .065,
                    child: EcoLogo(height: logoHeight, tagline: true),
                  ),
                  Positioned(
                    left: width * .012,
                    bottom: height * .194,
                    child:
                        motion?.mascot(mascotHeight) ??
                        ExplorerMascot(height: mascotHeight),
                  ),
                  Positioned(
                    bottom: height * .061,
                    left: width * .115,
                    right: width * .115,
                    child: RepaintBoundary(child: loading),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    ),
  );
}

class StartupLoading extends StatelessWidget {
  const StartupLoading({
    required this.progress,
    required this.label,
    this.animateStatus = false,
    super.key,
  });

  final double progress;
  final String label;
  final bool animateStatus;

  static Widget _statusTransition(Widget child, Animation<double> animation) =>
      FadeTransition(
        opacity: animation.drive(CurveTween(curve: const Interval(.5, 1))),
        child: child,
      );

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      StartupProgressBar(progress: progress),
      const SizedBox(height: 9),
      Semantics(
        liveRegion: true,
        label: label,
        excludeSemantics: true,
        child: AnimatedSwitcher(
          duration: animateStatus
              ? const Duration(milliseconds: 110)
              : Duration.zero,
          transitionBuilder: _statusTransition,
          child: Text(
            label,
            key: ValueKey(label),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontStyle: FontStyle.italic,
              shadows: [
                Shadow(
                  color: Colors.black,
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}

class StartupProgressBar extends StatelessWidget {
  const StartupProgressBar({required this.progress, super.key});

  final double progress;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Loading progress',
    value: '${(progress * 100).floor()}%',
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xff102d23),
        border: Border.all(color: const Color(0xfff5e3bb), width: 2),
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [BoxShadow(color: Colors.black, blurRadius: 11)],
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: CustomPaint(
          size: const Size.fromHeight(13),
          painter: _StartupProgressPainter(progress),
        ),
      ),
    ),
  );
}

class _StartupProgressPainter extends CustomPainter {
  const _StartupProgressPainter(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const track = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xff1c4941), Color(0xff17382e)],
    );
    const fill = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xffecff98), Color(0xff94e623), Color(0xff64b714)],
    );
    final paint = Paint();
    final stride = size.width / 8;
    final edge = size.width * progress;
    for (var index = 0; index < 8; index++) {
      final segment = Rect.fromLTWH(
        index * stride + 1,
        0,
        stride - 2,
        size.height,
      );
      final chevron = const _MeterChevron()
          .getClip(segment.size)
          .shift(segment.topLeft);
      canvas.drawPath(chevron, paint..shader = track.createShader(segment));
      if (edge <= segment.left) continue;
      canvas.save();
      canvas.clipRect(Rect.fromLTRB(0, 0, edge, size.height));
      canvas.drawPath(chevron, paint..shader = fill.createShader(segment));
      if (edge < segment.right) {
        canvas.clipPath(chevron);
        final gleam = Rect.fromLTRB(edge - 7, 0, edge, size.height);
        canvas.drawRect(
          gleam,
          paint
            ..shader = const LinearGradient(
              colors: [Color(0x00fbffd4), Color(0xd9fbffd4)],
            ).createShader(gleam),
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _StartupProgressPainter oldDelegate) =>
      progress != oldDelegate.progress;
}

class SegmentedMeter extends StatelessWidget {
  const SegmentedMeter({required this.filled, required this.count, super.key});
  final int filled, count;

  @override
  Widget build(BuildContext context) {
    final track = Row(
      children: List.generate(
        count,
        (index) => Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 1),
            child: ClipPath(
              clipper: const _MeterChevron(),
              child: AnimatedContainer(
                duration: expeditionMotion(context)
                    ? const Duration(milliseconds: 220)
                    : Duration.zero,
                height: 7,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: index < filled
                        ? const [
                            Color(0xffecff98),
                            Color(0xff94e623),
                            Color(0xff64b714),
                          ]
                        : const [Color(0xff1c4941), Color(0xff17382e)],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return track;
  }
}

class _MeterChevron extends CustomClipper<Path> {
  const _MeterChevron();
  @override
  Path getClip(Size size) {
    final cut = size.width * .13;
    return Path()
      ..moveTo(cut, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width - cut, size.height)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  bool shouldReclip(covariant _MeterChevron oldClipper) => false;
}

void openExpeditionPage(BuildContext context, Widget child) {
  unawaited(
    Navigator.of(
      context,
      rootNavigator: true,
    ).push<void>(expeditionRoute(context, (_) => child)),
  );
}

Route<T> expeditionRoute<T>(BuildContext context, WidgetBuilder builder) {
  final duration = expeditionMotion(context)
      ? const Duration(milliseconds: 200)
      : Duration.zero;
  return PageRouteBuilder<T>(
    transitionDuration: duration,
    reverseTransitionDuration: duration,
    pageBuilder: (context, _, _) => builder(context),
    transitionsBuilder: (context, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
  );
}

Future<bool?> confirmExpedition(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) => showDialog<bool>(
  context: context,
  animationStyle: expeditionMotion(context) ? null : AnimationStyle.noAnimation,
  builder: (context) => Dialog(
    backgroundColor: Colors.transparent,
    insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
    child: SingleChildScrollView(
      child: ExpeditionPanel(
        children: [
          ExpeditionHeading('', title, message),
          const SizedBox(height: 16),
          ExpeditionButton(
            action,
            onPressed: () => Navigator.pop(context, true),
          ),
          ExpeditionLink(
            'Cancel',
            onPressed: () => Navigator.pop(context, false),
          ),
        ],
      ),
    ),
  ),
);

enum ExpeditionInformation { privacy, terms, linking }

void showExpeditionInformation(
  BuildContext context,
  ExpeditionInformation document,
) {
  final (title, text) = switch (document) {
    ExpeditionInformation.privacy => (
      'Privacy Information',
      mobileSupabaseConfigured
          ? 'Signing up sends your name, username, email, and password to Supabase Auth. The online quiz sends your answer to the server and saves the result to your account. Campaign progress and preferences stay on this device.\n\nClearing app storage or uninstalling can remove local records.'
          : 'EcoSort stores your guest identity, campaign progress, learning history, and preferences on this device. Clearing app storage or uninstalling can remove local records.',
    ),
    ExpeditionInformation.terms => (
      'Terms Information',
      'EcoSort is an environmental learning game. You can play a guest expedition on this device without registering. The online quiz requires an account.\n\nThis development information describes current app behavior and is not a finalized legal agreement.',
    ),
    ExpeditionInformation.linking => (
      'Account Linking',
      'Your guest identity and progress stay on this device. Linking will require a connected account service and your confirmation. Cloud sync and account linking are unavailable in this build.',
    ),
  };
  openExpeditionPage(
    context,
    Builder(
      builder: (context) => ExpeditionScene(
        back: () => Navigator.pop(context),
        topSpace: 24,
        children: [
          const EcoLogo(height: 112),
          const SizedBox(height: 10),
          ExpeditionPanel(
            children: [
              ExpeditionHeading('', title, ''),
              const SizedBox(height: 16),
              Text(text, style: const TextStyle(color: mist, height: 1.55)),
            ],
          ),
        ],
      ),
    ),
  );
}

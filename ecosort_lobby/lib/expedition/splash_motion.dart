import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../settings/models/app_settings.dart';
import '../settings/models/settings_enums.dart';
import '../settings/services/settings_controller.dart';

const _waterMask = 'assets/art/auth/water-regions.png';
const _ternFrames = 'assets/art/auth/tern-flight.png';
const _waterProgram = 'lib/expedition/shaders/splash_water.frag';
const _mascotProgram = 'lib/expedition/shaders/splash_mascot.frag';

class SplashMotion extends StatefulWidget {
  const SplashMotion({
    required this.backgroundAsset,
    required this.mascotAsset,
    required this.builder,
    super.key,
  });

  final String backgroundAsset, mascotAsset;
  final Widget Function(BuildContext context, SplashMotionLayers layers)
  builder;

  @override
  State<SplashMotion> createState() => _SplashMotionState();
}

class _MotionQuality {
  const _MotionQuality({
    this.mascot = false,
    this.water = false,
    this.detail = false,
  });

  factory _MotionQuality.fromSettings(AppSettings? settings) {
    return switch (settings?.graphicsPreset) {
      GraphicsQualityPreset.batterySaver => const _MotionQuality(),
      GraphicsQualityPreset.highQuality => const _MotionQuality(
        mascot: true,
        water: true,
        detail: true,
      ),
      GraphicsQualityPreset.custom => _MotionQuality(
        mascot: settings!.effectiveInterfaceAnimations,
        water: settings.effectiveEnvironmentalAnimations,
        detail:
            settings.effectiveEnvironmentalAnimations &&
            settings.effectiveParticles,
      ),
      GraphicsQualityPreset.balanced ||
      null => const _MotionQuality(mascot: true, water: true),
    };
  }

  final bool mascot, water, detail;
}

class _SplashMotionState extends State<SplashMotion>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final _seconds = ValueNotifier<double>(0);
  late final _ticker = createTicker(_tick);
  _MotionQuality _quality = const _MotionQuality();
  _ShaderMedia? _water, _mascot;
  ui.Image? _birds;
  bool _requestedWater = false, _requestedMascot = false;
  bool _canTick = false;
  late bool _foreground;
  double _clockBase = 0;
  double _mascotEpoch = 0, _birdEpoch = 0;
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _foreground = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final preferences = SettingsScope.maybeOf(context);
    final allowed = !MediaQuery.disableAnimationsOf(context);
    _quality = allowed
        ? _MotionQuality.fromSettings(preferences?.state)
        : const _MotionQuality();
    _canTick =
        TickerMode.valuesOf(context).enabled && (preferences?.loaded ?? true);
    final configuration = createLocalImageConfiguration(context);

    // Warm the existing image handles during startup. Playback waits for the
    // saved graphics and reduced-motion preferences.
    if (_quality.mascot && !_requestedMascot) {
      _requestedMascot = true;
      unawaited(_prepareMascot(configuration));
    }
    if (_quality.water && !_requestedWater) {
      _requestedWater = true;
      unawaited(_prepareWater(configuration));
      unawaited(_prepareBirds(configuration));
    }
    _syncTicker();
  }

  Future<void> _prepareMascot(ImageConfiguration configuration) async {
    try {
      final media = await _ShaderMedia.load(_mascotProgram, [
        widget.mascotAsset,
      ], configuration);
      if (!mounted) {
        media.dispose();
        return;
      }
      setState(() {
        _mascot = media;
        _mascotEpoch = _seconds.value;
      });
      _syncTicker();
    } catch (error) {
      debugPrint('EcoSort splash mascot motion unavailable: $error');
    }
  }

  Future<void> _prepareWater(ImageConfiguration configuration) async {
    try {
      final media = await _ShaderMedia.load(_waterProgram, [
        widget.backgroundAsset,
        _waterMask,
      ], configuration);
      if (!mounted) {
        media.dispose();
        return;
      }
      setState(() => _water = media);
      _syncTicker();
    } catch (error) {
      debugPrint('EcoSort splash water motion unavailable: $error');
    }
  }

  Future<void> _prepareBirds(ImageConfiguration configuration) async {
    try {
      final birds = await _readImage(_ternFrames, configuration);
      if (!mounted) {
        birds.dispose();
        return;
      }
      setState(() {
        _birds = birds;
        _birdEpoch = _seconds.value;
      });
      _syncTicker();
    } catch (error) {
      debugPrint('EcoSort splash bird motion unavailable: $error');
    }
  }

  void _syncTicker() {
    final playing =
        _canTick &&
        _foreground &&
        ((_quality.water && (_water != null || _birds != null)) ||
            (_quality.mascot && _mascot != null));
    if (playing && !_ticker.isActive) {
      _clockBase = _seconds.value;
      _last = Duration.zero;
      _ticker.start();
    } else if (!playing && _ticker.isActive) {
      _ticker.stop();
    }
  }

  void _tick(Duration elapsed) {
    final minFrame = _quality.detail ? 16000 : 32000;
    if ((elapsed - _last).inMicroseconds < minFrame) return;
    _last = elapsed;
    _seconds.value = _clockBase + elapsed.inMicroseconds / 1000000;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _syncTicker();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _seconds.dispose();
    _water?.dispose();
    _mascot?.dispose();
    _birds?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(
    context,
    SplashMotionLayers._(
      _seconds,
      _quality.detail,
      _mascotEpoch,
      _birdEpoch,
      _canTick && _quality.water ? _water : null,
      _canTick && _quality.mascot ? _mascot : null,
      _canTick && _quality.water ? _birds : null,
    ),
  );
}

class SplashMotionLayers {
  const SplashMotionLayers._(
    this._seconds,
    this._detailed,
    this._mascotEpoch,
    this._birdEpoch,
    this._water,
    this._mascot,
    this._birds,
  );
  final ValueListenable<double> _seconds;
  final bool _detailed;
  final double _mascotEpoch, _birdEpoch;
  final _ShaderMedia? _water, _mascot;
  final ui.Image? _birds;

  Widget? water() {
    final water = _water;
    if (water == null) return null;
    return RepaintBoundary(
      child: CustomPaint(painter: _WaterPainter(water, _seconds, _detailed)),
    );
  }

  Widget? birds(BuildContext context) {
    final texture = _birds;
    if (texture == null) return null;
    return RepaintBoundary(
      child: CustomPaint(
        painter: _BirdPainter(
          texture,
          _seconds,
          _detailed,
          _birdEpoch,
          MediaQuery.paddingOf(context),
        ),
      ),
    );
  }

  Widget? mascot(double height) {
    final mascot = _mascot;
    if (mascot == null) return null;
    final image = mascot.images.first;
    return RepaintBoundary(
      child: CustomPaint(
        size: Size(height * image.width / image.height, height),
        painter: _MascotPainter(mascot, _seconds, _detailed, _mascotEpoch),
      ),
    );
  }
}

class _ShaderMedia {
  const _ShaderMedia(this.shader, this.images);
  final ui.FragmentShader shader;
  final List<ui.Image> images;

  static Future<_ShaderMedia> load(
    String program,
    List<String> assets,
    ImageConfiguration configuration,
  ) async {
    final loaded = await Future.wait<Object>(
      [
        ui.FragmentProgram.fromAsset(program),
        for (final asset in assets) _readImage(asset, configuration),
      ],
      cleanUp: (item) {
        if (item is ui.Image) item.dispose();
      },
    );
    final images = loaded.skip(1).cast<ui.Image>().toList(growable: false);
    ui.FragmentShader? shader;
    try {
      shader = (loaded.first as ui.FragmentProgram).fragmentShader();
      for (var index = 0; index < images.length; index++) {
        shader.setImageSampler(index, images[index]);
      }
      return _ShaderMedia(shader, images);
    } catch (_) {
      shader?.dispose();
      for (final image in images) {
        image.dispose();
      }
      rethrow;
    }
  }

  void dispose() {
    shader.dispose();
    for (final image in images) {
      image.dispose();
    }
  }
}

Future<ui.Image> _readImage(String asset, ImageConfiguration configuration) {
  final result = Completer<ui.Image>();
  final stream = AssetImage(asset).resolve(configuration);
  late final ImageStreamListener listener;
  listener = ImageStreamListener(
    (info, _) {
      stream.removeListener(listener);
      result.complete(info.image);
    },
    onError: (error, trace) {
      stream.removeListener(listener);
      result.completeError(error, trace);
    },
  );
  stream.addListener(listener);
  return result.future;
}

class _WaterPainter extends CustomPainter {
  _WaterPainter(this.media, this.seconds, this.detailed)
    : super(repaint: seconds);

  final _ShaderMedia media;
  final ValueListenable<double> seconds;
  final bool detailed;

  @override
  void paint(Canvas canvas, Size size) {
    final image = media.images.first;
    final scale = math.max(
      size.width / image.width,
      size.height / image.height,
    );
    final width = scale * image.width;
    final height = scale * image.height;
    final left = (size.width - width) / 2;
    final top = (size.height - height) / 2;
    final shader = media.shader
      ..setFloat(0, 1 / width)
      ..setFloat(1, 1 / height)
      ..setFloat(2, -left / width)
      ..setFloat(3, -top / height)
      ..setFloat(4, seconds.value)
      ..setFloat(5, detailed ? 1 : 0);
    final paint = Paint()..shader = shader;
    final viewport = Offset.zero & size;
    const areas = [
      Rect.fromLTRB(558, 595, 661, 680),
      Rect.fromLTRB(96, 820, 633, 999),
      Rect.fromLTRB(47, 999, 887, 1562),
    ];
    for (final area in areas) {
      final bounds = Rect.fromLTRB(
        left + area.left * scale,
        top + area.top * scale,
        left + area.right * scale,
        top + area.bottom * scale,
      ).intersect(viewport);
      if (!bounds.isEmpty) canvas.drawRect(bounds, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WaterPainter oldDelegate) =>
      media != oldDelegate.media || detailed != oldDelegate.detailed;
}

class _MascotPainter extends CustomPainter {
  _MascotPainter(this.media, this.seconds, this.detailed, this.epoch)
    : super(repaint: seconds);

  final _ShaderMedia media;
  final ValueListenable<double> seconds;
  final bool detailed;
  final double epoch;

  static double _blink(double seconds) {
    if (seconds < .21) return 0;
    final phase = (seconds - .21) % 4.83;
    if (phase < .073) return Curves.easeInOut.transform(phase / .073);
    if (phase < .112) return 1;
    if (phase >= .237) return 0;
    return 1 - Curves.easeInOut.transform((phase - .112) / .125);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final time = seconds.value - epoch;
    final shader = media.shader
      ..setFloat(0, size.width)
      ..setFloat(1, size.height)
      ..setFloat(2, math.sin(time * 1.72))
      ..setFloat(3, .72 * math.sin(time * 1.16) + .24 * math.sin(time * .61))
      ..setFloat(4, math.sin(time * 1.49) * .74 + math.sin(time * .76) * .21)
      ..setFloat(5, _blink(time))
      ..setFloat(6, detailed ? 1 : 0);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(covariant _MascotPainter oldDelegate) =>
      media != oldDelegate.media ||
      detailed != oldDelegate.detailed ||
      epoch != oldDelegate.epoch;
}

class _BirdPainter extends CustomPainter {
  _BirdPainter(
    this.atlas,
    this.seconds,
    this.detailed,
    this.epoch,
    this.safeArea,
  ) : super(repaint: seconds);

  final ui.Image atlas;
  final ValueListenable<double> seconds;
  final bool detailed;
  final double epoch;
  final EdgeInsets safeArea;

  @override
  void paint(Canvas canvas, Size size) {
    final height = size.height - safeArea.vertical;
    final logoSlot = (height * .24).clamp(80.0, 235.0);
    final logoArtHeight = math.min(logoSlot, (size.width - 24) * 692 / 1524);
    final logoTop =
        safeArea.top + height * .065 + (logoSlot - logoArtHeight) / 2;
    final skyLow = logoTop - 11;
    final skyHigh = safeArea.top + 16;
    if (skyLow - skyHigh < 13) return;

    final time = seconds.value - epoch;
    final corridor = Rect.fromLTRB(
      size.width * .31,
      skyHigh,
      size.width,
      skyLow,
    );
    canvas.save();
    canvas.clipRect(corridor);
    _fly(
      canvas,
      corridor,
      time,
      offset: 1.75,
      period: 8.7,
      depth: 1,
      altitude: .61,
    );
    if (detailed) {
      _fly(
        canvas,
        corridor,
        time,
        offset: 1.43,
        period: 9.8,
        depth: .67,
        altitude: .23,
      );
    }
    canvas.restore();
  }

  void _fly(
    Canvas canvas,
    Rect bounds,
    double time, {
    required double offset,
    required double period,
    required double depth,
    required double altitude,
  }) {
    final flight = (time + offset) % period;
    const crossing = 3.55;
    if (flight >= crossing) return;
    final fraction = flight / crossing;
    final wingspan = (bounds.width * .118).clamp(18.0, 34.0) * depth;
    final x = bounds.left - wingspan + (bounds.width + wingspan * 2) * fraction;
    final y =
        bounds.top +
        bounds.height * altitude +
        math.sin(flight * 1.7 + depth) * bounds.height * .17;
    final fade =
        (fraction * 11).clamp(0.0, 1.0) * ((1 - fraction) * 11).clamp(0.0, 1.0);

    // A burst of wingbeats alternates with a long, gently banking glide.
    const flapFrames = [0, 1, 2, 3];
    final beatTime = (flight + .27 * depth) % 1.58;
    final beat = beatTime < .86
        ? flapFrames[(beatTime * 12).floor() % flapFrames.length]
        : 1;
    final tile = atlas.width / 2;
    final source = Rect.fromLTWH(
      (beat % 2) * tile,
      (beat ~/ 2) * tile,
      tile,
      tile,
    );
    final paint = Paint()
      ..filterQuality = FilterQuality.medium
      ..color = Colors.white.withValues(alpha: fade * .94);
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(math.cos(flight * 1.7 + depth) * .08);
    canvas.drawImageRect(
      atlas,
      source,
      Rect.fromCenter(center: Offset.zero, width: wingspan, height: wingspan),
      paint,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BirdPainter oldDelegate) =>
      atlas != oldDelegate.atlas ||
      detailed != oldDelegate.detailed ||
      epoch != oldDelegate.epoch ||
      safeArea != oldDelegate.safeArea;
}

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:ecosort_cosmetics/ecosort_cosmetics.dart';

class CatcherBinAdjustment {
  const CatcherBinAdjustment({
    this.zoom = 1,
    this.horizontal = 0,
    this.vertical = 0,
    this.padding = .04,
  });

  final double zoom;
  final double horizontal;
  final double vertical;
  final double padding;

  /// Placement in pixels of the Classic reference canvas. Preserve the
  /// measured visible shape and stop adjustments before it leaves the safe area.
  ui.Rect destination(ui.Rect visible) {
    const side = CatcherBinPlacement.classicCanvas;
    if (!zoom.isFinite ||
        zoom < .6 ||
        zoom > 1.3 ||
        !padding.isFinite ||
        padding < .02 ||
        padding > .14 ||
        !horizontal.isFinite ||
        horizontal.abs() > 1 ||
        !vertical.isFinite ||
        vertical.abs() > 1) {
      throw const FormatException(
        'Reset the bin adjustment and use the available slider ranges.',
      );
    }
    final edge = side * padding;
    final safe = ui.Rect.fromLTRB(edge, edge, side - edge, side - edge);
    final scale =
        math.min(
          math.min(safe.width / visible.width, safe.height / visible.height) *
              .94,
          2.5,
        ) *
        zoom;
    final width = visible.width * scale;
    final height = visible.height * scale;
    if (width < side * .22 || height < side * .45) {
      throw const FormatException(
        'The visible bin is too narrow, short, or small. Use a clearer sprite with more detail or increase zoom.',
      );
    }
    final widthRoom = safe.width - width;
    final heightRoom = safe.height - height;
    if (widthRoom < 0 || heightRoom < 0) {
      throw const FormatException(
        'This zoom would clip the bin. Reduce zoom or padding.',
      );
    }
    final left = safe.left + widthRoom * ((horizontal + 1) / 2);
    final rest = math.min(4.0, heightRoom / 2);
    final bottom = heightRoom - rest;
    final shift = vertical >= 0 ? rest * vertical : bottom * vertical;
    return ui.Rect.fromLTWH(left, safe.top + bottom + shift, width, height);
  }
}

/// Inspect actual alpha values and retain every nonzero edge pixel.
Future<ui.Rect> catcherBinVisibleBounds(
  ui.Image source, {
  String subject = 'bin',
}) async {
  final rgba = await source.toByteData(format: ui.ImageByteFormat.rawRgba);
  if (rgba == null) {
    throw FormatException('The $subject pixels could not be read.');
  }
  final width = source.width;
  final height = source.height;
  var left = width, right = -1, top = height, bottom = -1;
  var clear = 0, useful = 0;
  for (var y = 0; y < height; y++) {
    if (y != 0 && y % 128 == 0) await Future<void>.delayed(Duration.zero);
    for (var x = 0; x < width; x++) {
      final a = rgba.getUint8((y * width + x) * 4 + 3);
      if (a == 0) {
        clear++;
        continue;
      }
      if (a >= 64) useful++;
      if (x < left) left = x;
      if (x > right) right = x;
      if (y < top) top = y;
      bottom = y;
    }
  }
  if (clear == 0) {
    throw const FormatException(
      'Use a transparent PNG or WebP. Remove any opaque background in your image editor first.',
    );
  }
  if (useful < 600 || right - left + 1 < 48 || bottom - top + 1 < 64) {
    throw FormatException(
      'The image has too little visible $subject artwork. Choose a larger, clearly visible sprite.',
    );
  }
  return ui.Rect.fromLTRB(
    left.toDouble(),
    top.toDouble(),
    right + 1.0,
    bottom + 1.0,
  );
}

Future<ui.Image> drawCatcherBin(
  ui.Image source,
  ui.Rect visible,
  ui.Rect placement,
) async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawImageRect(
    source,
    visible,
    placement,
    ui.Paint()..filterQuality = ui.FilterQuality.medium,
  );
  final picture = recorder.endRecording();
  try {
    const side = CatcherBinPlacement.classicCanvas;
    return await picture.toImage(side, side);
  } finally {
    picture.dispose();
  }
}
